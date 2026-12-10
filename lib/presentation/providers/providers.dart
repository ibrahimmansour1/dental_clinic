import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/clinical.dart';
import '../../core/l10n/l10n.dart';
import '../../data/seed/demo_seed.dart';
import '../../data/services/pdf_service.dart';
import '../../data/services/platform_services.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/clinic_data.dart';
import '../../domain/entities/clinic_extras.dart';
import '../../domain/entities/common.dart';
import '../../domain/entities/dental_case.dart';
import '../../domain/entities/patient.dart';
import '../../domain/logic/photo_holder.dart';
import '../../domain/repositories/clinic_repository.dart';
import '../../domain/usecases/clinic_rules.dart';

// ---------------- dependencies (overridden in main.dart) ----------------
final repositoryProvider = Provider<ClinicRepository>((ref) => throw UnimplementedError('override in main'));
final syncGatewayProvider = Provider<SyncGateway>((ref) => throw UnimplementedError('override in main'));
final imageServiceProvider = Provider<ImageService>((ref) => ImageService());
final contactServiceProvider = Provider<ContactService>((ref) => ContactService());
final pdfServiceProvider = Provider<PdfService>((ref) => PdfService(ref.watch(repositoryProvider)));

/// Whether to render placeholder images for the demo data (off in unit tests).
final demoImagesEnabledProvider = Provider<bool>((ref) => true);

const _uuid = Uuid();
String newId() => _uuid.v4();

// ---------------- main state ----------------
final clinicProvider = AsyncNotifierProvider<ClinicController, ClinicData>(ClinicController.new);

/// Convenience: current data (screens are only built once it is loaded).
final dataProvider = Provider<ClinicData>((ref) => ref.watch(clinicProvider).requireValue);
final settingsProvider = Provider<AppSettings>((ref) => ref.watch(dataProvider).settings);
final l10nProvider = Provider<L10n>((ref) => L10n(langFromString(ref.watch(settingsProvider.select((s) => s.lang)))));

/// Admin panel unlocked for this app session (never persisted).
final adminUnlockedProvider = NotifierProvider<AdminUnlocked, bool>(AdminUnlocked.new);

class AdminUnlocked extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

/// All mutations go through this controller. Business rules live in [ClinicRules];
/// the controller applies them, publishes the new snapshot and persists only what changed.
class ClinicController extends AsyncNotifier<ClinicData> {
  ClinicRepository get _repo => ref.read(repositoryProvider);

  @override
  Future<ClinicData> build() async {
    final stored = await _repo.load();
    if (stored != null) return stored;
    final seeded = DemoSeed.build();
    await _repo.replaceAll(seeded);
    await _writeDemoImages();
    return seeded;
  }

  ClinicData get data => state.requireValue;

  Future<void> _writeDemoImages() async {
    if (!ref.read(demoImagesEnabledProvider)) return;
    var ci = 0;
    for (final cid in ['c2', 'c6']) {
      for (var i = 0; i < 2; i++) {
        await _repo.saveMedia(await DemoImages.render(ci, i), id: 'demo-$cid-${i + 1}');
      }
      ci++;
    }
  }

  /// Publish [next] and persist every entity that is not identical to the previous snapshot.
  Future<void> commit(ClinicData next, {bool sync = true}) async {
    final prev = data;
    if (identical(prev, next)) return;
    state = AsyncData(next);
    final pb = {for (final p in prev.patients) p.id: p};
    final pn = {for (final p in next.patients) p.id: p};
    for (final p in next.patients) {
      if (!identical(pb[p.id], p)) await _repo.savePatient(p);
    }
    for (final id in pb.keys) {
      if (!pn.containsKey(id)) await _repo.deletePatient(id);
    }
    final cb = {for (final c in prev.cases) c.id: c};
    final cn = {for (final c in next.cases) c.id: c};
    for (final c in next.cases) {
      if (!identical(cb[c.id], c)) await _repo.saveCase(c);
    }
    for (final id in cb.keys) {
      if (!cn.containsKey(id)) await _repo.deleteCase(id);
    }
    final ab = {for (final a in prev.campaigns) a.id: a};
    final an = {for (final a in next.campaigns) a.id: a};
    for (final a in next.campaigns) {
      if (!identical(ab[a.id], a)) await _repo.saveCampaign(a);
    }
    for (final id in ab.keys) {
      if (!an.containsKey(id)) await _repo.deleteCampaign(id);
    }
    final bb = {for (final b in prev.bookings) b.id: b};
    final bn = {for (final b in next.bookings) b.id: b};
    for (final b in next.bookings) {
      if (!identical(bb[b.id], b)) await _repo.saveBooking(b);
    }
    for (final id in bb.keys) {
      if (!bn.containsKey(id)) await _repo.deleteBooking(id);
    }
    if (!identical(prev.portfolio, next.portfolio)) await _repo.savePortfolio(next.portfolio);
    if (!identical(prev.settings, next.settings)) await _repo.saveSettings(next.settings, sync: sync);
    ref.read(syncProvider.notifier).changed();
  }

  Future<void> _settings(AppSettings s, {bool sync = true}) => commit(data.copyWith(settings: s), sync: sync);

  // ---------- preferences (device only) ----------
  Future<void> setLang(String v) => _settings(data.settings.copyWith(lang: v), sync: false);
  Future<void> setSkin(String v) => _settings(data.settings.copyWith(skin: v), sync: false);
  Future<void> setMode(String v) => _settings(data.settings.copyWith(mode: v), sync: false);
  Future<void> setStatsEnabled(bool v) => _settings(data.settings.copyWith(statsEnabled: v), sync: false);
  Future<void> setOfflineSim(bool v) => _settings(data.settings.copyWith(offlineSim: v), sync: false);
  Future<void> setLastSync(int v) => _settings(data.settings.copyWith(lastSync: v), sync: false);

  // ---------- settings / admin ----------
  Future<void> setClinicShare(String clinic, double? v) {
    final m = {...data.settings.shares};
    if (v == null) {
      m.remove(clinic);
    } else {
      m[clinic] = v.clamp(0, 100).toDouble();
    }
    return _settings(data.settings.copyWith(shares: m));
  }

  Future<void> toggleFeature(String k) =>
      _settings(data.settings.copyWith(features: {...data.settings.features, k: !data.settings.feature(k)}));

  Future<void> toggleHiddenType(String t) {
    final h = [...data.settings.hiddenTypes];
    h.contains(t) ? h.remove(t) : h.add(t);
    return _settings(data.settings.copyWith(hiddenTypes: h));
  }

  /// Returns false if the value already exists.
  Future<bool> addListItem(String key, String v) async {
    final l = data.list(key);
    if (v.isEmpty || l.contains(v)) return false;
    await commit(ClinicRules.setList(data, key, [...l, v]));
    return true;
  }

  Future<void> removeListItem(String key, int i) {
    final l = [...data.list(key)]..removeAt(i);
    return commit(ClinicRules.setList(data, key, l));
  }

  /// Returns false if rejected (empty or duplicate).
  Future<bool> renameListItem(String key, int i, String v) async {
    final l = data.list(key);
    if (v.isEmpty || (l.contains(v) && l[i] != v)) return false;
    await commit(ClinicRules.renameListItem(data, key, i, v));
    return true;
  }

  Future<void> resetList(String key) => commit(ClinicRules.resetList(data, key));

  Future<void> addCustomType(String v) async {
    if (v.isEmpty || CaseTypes.labelsAr.containsValue(v) || data.settings.customTypes.contains(v)) return;
    await _settings(data.settings.copyWith(customTypes: [...data.settings.customTypes, v]));
  }

  Future<void> removeCustomType(int i) =>
      _settings(data.settings.copyWith(customTypes: [...data.settings.customTypes]..removeAt(i)));

  static String _hash(String salt, String pw) => sha256.convert(utf8.encode('$salt:$pw')).toString();

  bool checkAdminPassword(String pw) {
    final s = data.settings;
    if (s.adminHash.isEmpty) return pw == kDefaultAdminPassword;
    return _hash(s.adminSalt, pw) == s.adminHash;
  }

  Future<void> setAdminPassword(String pw) {
    final r = Random.secure();
    final salt = base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
    return _settings(data.settings.copyWith(adminSalt: salt, adminHash: _hash(salt, pw)));
  }

  // ---------- data reset ----------
  Future<void> clearAll() async {
    final next = data.copyWith(
        patients: const [],
        cases: const [],
        bookings: const [],
        portfolio: data.portfolio.copyWith(items: const [], logo: ''),
        settings: data.settings.copyWith(demo: false));
    await _repo.replaceAll(next);
    await _repo.deleteAllMedia();
    state = AsyncData(next);
    ref.read(syncProvider.notifier).changed();
  }

  Future<void> restoreSamples() async {
    final next = DemoSeed.build(keep: data.settings);
    await _repo.deleteAllMedia();
    await _repo.replaceAll(next);
    await _writeDemoImages();
    state = AsyncData(next);
    ref.read(syncProvider.notifier).changed();
  }

  // ---------- bookings ----------
  Future<void> saveBooking(Booking b) => commit(ClinicRules.putBooking(data, b));
  Future<void> deleteBooking(String id) => commit(ClinicRules.removeBooking(data, id));
  Future<void> setBookingStatus(String id, String status) async {
    final b = data.booking(id);
    if (b != null) await commit(ClinicRules.putBooking(data, b.copyWith(status: status)));
  }

  /// A patient created while booking: name + phone only, the rest can be filled in later.
  Future<String> addQuickPatient(String name, String phone) async {
    final clinics = data.settings.clinics;
    final p = Patient(
        id: newId(),
        name: name,
        phone: phone,
        clinic: clinics.isNotEmpty ? clinics.first : '',
        createdAt: DateTime.now().millisecondsSinceEpoch);
    await commit(ClinicRules.putPatient(data, p));
    return p.id;
  }

  // ---------- patients ----------
  Future<void> savePatient(Patient p) => commit(ClinicRules.putPatient(data, p));

  Future<void> deletePatient(String id) async {
    final (next, media) = ClinicRules.deletePatient(data, id);
    await commit(next);
    await _repo.deleteMedia(media);
  }

  Future<void> setTeeth(String patientId, Iterable<String> teeth, {String? status, String? dx}) {
    final p = data.patient(patientId)!;
    final m = {...p.teeth};
    for (final t in teeth) {
      final cur = m[t] ?? const ToothRecord();
      m[t] = cur.copyWith(status: status ?? cur.status, dx: dx ?? cur.dx);
    }
    return savePatient(p.copyWith(teeth: m));
  }

  // ---------- cases ----------
  Future<DentalCase> createCase({
    required String patientId,
    required String type,
    String otherName = '',
    required List<String> teeth,
    required double total,
    required String clinic,
    required String notes,
    bool planned = false,
  }) async {
    final (next, c) = ClinicRules.createCase(data,
        planned: planned,
        id: newId(),
        patientId: patientId,
        type: type,
        otherName: otherName,
        teeth: teeth,
        total: total,
        clinic: clinic,
        notes: notes,
        now: DateTime.now().millisecondsSinceEpoch);
    await commit(next);
    return c;
  }

  Future<void> saveCase(DentalCase c) => commit(ClinicRules.putCase(data, c));

  /// Returns the tooth status applied to the chart (if any).
  Future<String?> setCaseStatus(String caseId, String status) async {
    final (next, st) = ClinicRules.setCaseStatus(data, caseId, status);
    await commit(next);
    return st;
  }

  Future<({bool autoCompleted, String? statusApplied})> saveSession(String caseId, Session s) async {
    final r = ClinicRules.saveSession(data, caseId, s);
    await commit(r.data);
    return (autoCompleted: r.autoCompleted, statusApplied: r.statusApplied);
  }

  Future<void> deleteSession(String caseId, String sessionId) {
    final c = data.caseById(caseId)!;
    return saveCase(c.copyWith(sessions: c.sessions.where((x) => x.id != sessionId).toList()));
  }

  Future<void> setAppointment(String caseId, String sessionId, String next) {
    final c = data.caseById(caseId)!;
    return saveCase(c.copyWith(sessions: [for (final s in c.sessions) s.id == sessionId ? s.copyWith(next: next) : s]));
  }

  Future<void> saveEvent(String caseId, CaseEvent e) {
    final c = data.caseById(caseId)!;
    final i = c.events.indexWhere((x) => x.id == e.id);
    final l = [...c.events];
    i < 0 ? l.add(e) : l[i] = e;
    return saveCase(c.copyWith(events: l));
  }

  Future<void> deleteEvent(String caseId, String eventId) async {
    final c = data.caseById(caseId)!;
    final e = c.events.where((x) => x.id == eventId).firstOrNull;
    await saveCase(c.copyWith(events: c.events.where((x) => x.id != eventId).toList()));
    if (e != null) await _repo.deleteMedia([...e.before, ...e.after].map((x) => x.id));
  }

  Future<void> deleteCase(String id) async {
    final (next, media) = ClinicRules.deleteCase(data, id);
    await commit(next);
    await _repo.deleteMedia(media);
  }

  // ---------- photos ----------
  /// Stores images on disk (offline-safe) and returns new refs without attaching them.
  Future<List<PhotoRef>> storePhotos(List<Uint8List> images, String stage) async {
    final out = <PhotoRef>[];
    for (final b in images) {
      final id = await _repo.saveMedia(b);
      out.add(PhotoRef(id: id, stage: stage, ts: DateTime.now().millisecondsSinceEpoch));
    }
    return out;
  }

  Future<int> addPhotos(PhotoHolder h, String stage, List<Uint8List> images, {int? max}) async {
    var imgs = images;
    if (max != null) imgs = imgs.take((max - h.read(data).length).clamp(0, max)).toList();
    if (imgs.isEmpty) return 0;
    final refs = await storePhotos(imgs, stage);
    await commit(h.write(data, [...h.read(data), ...refs]));
    return refs.length;
  }

  Future<void> setPhotoNote(PhotoHolder h, String id, String note) =>
      commit(h.write(data, [for (final x in h.read(data)) x.id == id ? x.copyWith(note: note) : x]));

  Future<void> deletePhoto(PhotoHolder h, String id) async {
    await commit(h.write(data, h.read(data).where((x) => x.id != id).toList()));
    await _repo.deleteMedia([id]);
  }

  Future<void> discardMedia(Iterable<String> ids) => _repo.deleteMedia(ids);

  // ---------- campaigns ----------
  Future<Campaign> saveCampaign(Campaign a, {String? linkCaseId}) async {
    final i = data.campaigns.indexWhere((x) => x.id == a.id);
    final l = [...data.campaigns];
    i < 0 ? l.add(a) : l[i] = a;
    var next = data.copyWith(campaigns: l);
    if (linkCaseId != null) {
      final c = next.caseById(linkCaseId);
      if (c != null) next = ClinicRules.putCase(next, c.copyWith(source: a.id));
    }
    await commit(next);
    return a;
  }

  Future<void> deleteCampaign(String id) => commit(ClinicRules.deleteCampaign(data, id));

  // ---------- portfolio ----------
  Future<void> savePortfolio(Portfolio p) => commit(data.copyWith(portfolio: p));

  Future<void> togglePortfolioCase(String caseId) {
    final pf = data.portfolio;
    return savePortfolio(pf.has(caseId)
        ? pf.copyWith(items: pf.items.where((x) => x.caseId != caseId).toList())
        : pf.copyWith(items: [...pf.items, PortfolioItem(caseId: caseId)]));
  }

  /// Outside work: its own photos, no patient or case. Returns the new item's key.
  Future<String> addOutsideWork({required String title, String caption = '', required List<Uint8List> photos}) async {
    final ids = <String>[for (final b in photos) await _repo.saveMedia(b)];
    final it = PortfolioItem.custom(id: newId(), title: title, caption: caption, images: ids);
    await savePortfolio(data.portfolio.copyWith(items: [...data.portfolio.items, it]));
    return it.caseId;
  }

  /// Removes an item; outside work also deletes its photos.
  Future<void> removePortfolioItem(String key) async {
    final pf = data.portfolio;
    final it = pf.items.where((x) => x.caseId == key).firstOrNull;
    await savePortfolio(pf.copyWith(items: pf.items.where((x) => x.caseId != key).toList()));
    if (it != null && it.isCustom) await _repo.deleteMedia(it.images);
  }

  Future<void> setPortfolioLogo(Uint8List? bytes) async {
    final old = data.portfolio.logo;
    final id = bytes == null ? '' : await _repo.saveMedia(bytes);
    await savePortfolio(data.portfolio.copyWith(logo: id));
    if (old.isNotEmpty) await _repo.deleteMedia([old]);
  }

  Future<int> portfolioAddCompleted() async {
    final (next, n) = ClinicRules.portfolioAddCompleted(data);
    await commit(next);
    return n;
  }

  Future<void> clearDemoFlag() => _settings(data.settings.copyWith(demo: false));
}

// ---------------- sync ----------------
class SyncState {
  final bool network; // device connectivity
  final bool offlineSim; // "try offline mode" switch
  final int pendingData, pendingMedia;
  final bool syncing;
  const SyncState({this.network = true, this.offlineSim = false, this.pendingData = 0, this.pendingMedia = 0, this.syncing = false});
  bool get online => network && !offlineSim;
  int get pending => pendingData + pendingMedia;
  SyncState copyWith({bool? network, bool? offlineSim, int? pendingData, int? pendingMedia, bool? syncing}) => SyncState(
        network: network ?? this.network,
        offlineSim: offlineSim ?? this.offlineSim,
        pendingData: pendingData ?? this.pendingData,
        pendingMedia: pendingMedia ?? this.pendingMedia,
        syncing: syncing ?? this.syncing,
      );
}

final syncProvider = NotifierProvider<SyncController, SyncState>(SyncController.new);

/// Offline-first sync: counts the outbox, uploads when online (connectivity regained,
/// app start, manual "Sync now", after each change).
class SyncController extends Notifier<SyncState> {
  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  @override
  SyncState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _recheck?.cancel();
      _sub?.cancel();
    });
    final sim = ref.read(clinicProvider).value?.settings.offlineSim ?? false;
    _sub = Connectivity().onConnectivityChanged.listen(_onNet, onError: (_) {});
    Connectivity().checkConnectivity().then(_onNet, onError: (_) {});
    Future.microtask(changed);
    return SyncState(offlineSim: sim);
  }

  Timer? _recheck;

  void _onNet(List<ConnectivityResult> r) {
    final has = r.any((x) => x != ConnectivityResult.none);
    if (!has) {
      // The platform sometimes reports "none" transiently (interface switch, app resume): confirm before going offline.
      _recheck?.cancel();
      _recheck = Timer(const Duration(milliseconds: 1500), () async {
        try {
          _apply((await Connectivity().checkConnectivity()).any((x) => x != ConnectivityResult.none));
        } catch (_) {}
      });
      return;
    }
    _recheck?.cancel();
    _apply(true);
  }

  void _apply(bool has) {
    if (has == state.network) return;
    state = state.copyWith(network: has);
    if (has) changed();
  }

  /// Re-read the outbox and schedule an upload.
  Future<void> changed({Duration delay = const Duration(milliseconds: 1600)}) async {
    final p = await ref.read(repositoryProvider).pending();
    state = state.copyWith(pendingData: p.data, pendingMedia: p.media);
    _timer?.cancel();
    if (state.online && p.total > 0) _timer = Timer(delay, _push);
  }

  Future<void> _push() async {
    if (!state.online) return;
    state = state.copyWith(syncing: true);
    final repo = ref.read(repositoryProvider);
    try {
      final ok = await ref.read(syncGatewayProvider).push(await repo.pending());
      if (ok && state.online) {
        await repo.markSynced();
        await ref.read(clinicProvider.notifier).setLastSync(DateTime.now().millisecondsSinceEpoch);
      }
    } catch (_) {
      // keep the outbox; next trigger retries
    } finally {
      final p = await repo.pending();
      // the screen may be gone by now (app closing): do not touch a disposed provider
      if (ref.mounted) state = state.copyWith(syncing: false, pendingData: p.data, pendingMedia: p.media);
    }
  }

  Future<void> setOfflineSim(bool v) async {
    state = state.copyWith(offlineSim: v);
    await ref.read(clinicProvider.notifier).setOfflineSim(v);
  }

  void syncNow() => changed(delay: const Duration(milliseconds: 300));
}
