import 'dart:io';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../domain/entities/booking.dart';
import '../../domain/entities/clinic_data.dart';
import '../../domain/entities/clinic_extras.dart';
import '../../domain/entities/dental_case.dart';
import '../../domain/entities/patient.dart';
import '../../domain/repositories/clinic_repository.dart';
import '../datasources/local_db.dart';
import '../datasources/media_store.dart';

class ClinicRepositoryImpl implements ClinicRepository {
  ClinicRepositoryImpl(this._db, this._media);
  final LocalDb _db;
  final MediaStore _media;
  static const _uuid = Uuid();

  @override
  Future<ClinicData?> load() async {
    final settingsJson = await _db.one(LocalDb.kSettings, 'app');
    if (settingsJson == null) return null;
    final pf = await _db.one(LocalDb.kPortfolio, 'main');
    return ClinicData(
      patients: (await _db.all(LocalDb.kPatient)).map(Patient.fromJson).toList(),
      cases: (await _db.all(LocalDb.kCase)).map(DentalCase.fromJson).toList(),
      campaigns: (await _db.all(LocalDb.kCampaign)).map(Campaign.fromJson).toList(),
      bookings: (await _db.all(LocalDb.kBooking)).map(Booking.fromJson).toList(),
      portfolio: Portfolio.fromJson(pf),
      settings: AppSettings.fromJson(settingsJson),
    );
  }

  @override
  Future<void> savePatient(Patient p) => _db.put(LocalDb.kPatient, p.id, p.toJson());
  @override
  Future<void> deletePatient(String id) => _db.remove(LocalDb.kPatient, id);
  @override
  Future<void> saveCase(DentalCase c) => _db.put(LocalDb.kCase, c.id, c.toJson());
  @override
  Future<void> deleteCase(String id) => _db.remove(LocalDb.kCase, id);
  @override
  Future<void> saveBooking(Booking b) => _db.put(LocalDb.kBooking, b.id, b.toJson());
  @override
  Future<void> deleteBooking(String id) => _db.remove(LocalDb.kBooking, id);
  @override
  Future<void> saveCampaign(Campaign a) => _db.put(LocalDb.kCampaign, a.id, a.toJson());
  @override
  Future<void> deleteCampaign(String id) => _db.remove(LocalDb.kCampaign, id);
  @override
  Future<void> savePortfolio(Portfolio p) => _db.put(LocalDb.kPortfolio, 'main', p.toJson());
  @override
  Future<void> saveSettings(AppSettings s, {bool sync = true}) =>
      sync ? _db.put(LocalDb.kSettings, 'app', s.toJson()) : _db.putLocal(LocalDb.kSettings, 'app', s.toJson());

  @override
  Future<void> replaceAll(ClinicData d) async {
    await _db.removeAll([LocalDb.kPatient, LocalDb.kCase, LocalDb.kCampaign, LocalDb.kBooking]);
    for (final p in d.patients) {
      await savePatient(p);
    }
    for (final c in d.cases) {
      await saveCase(c);
    }
    for (final a in d.campaigns) {
      await saveCampaign(a);
    }
    for (final b in d.bookings) {
      await saveBooking(b);
    }
    await savePortfolio(d.portfolio);
    await saveSettings(d.settings);
  }

  @override
  Future<String> saveMedia(Uint8List bytes, {String? id}) async {
    final mid = id ?? _uuid.v4();
    await _media.write(mid, bytes);
    await _db.mediaAdded(mid);
    return mid;
  }

  @override
  Future<void> deleteMedia(Iterable<String> ids) async {
    for (final id in ids) {
      await _media.delete(id);
      await _db.mediaRemoved(id);
    }
  }

  @override
  Future<void> deleteAllMedia() async {
    await _media.clear();
    await _db.db.update('media', {'deleted': 1, 'uploaded': 0});
  }

  @override
  File mediaFile(String id) => _media.file(id);

  @override
  Future<PendingCounts> pending() async => PendingCounts(await _db.pendingData(), await _db.pendingMedia());

  @override
  Future<void> markSynced() => _db.markSynced();
}

/// Stand-in for a real backend (Supabase/Firebase/REST — developer's choice, SPEC §3).
/// It simulates an upload so the outbox, counters and offline flow behave like the prototype.
class FakeSyncGateway implements SyncGateway {
  @override
  Future<bool> push(PendingCounts pending) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return true;
  }
}
