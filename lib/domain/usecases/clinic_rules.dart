import '../../core/constants/clinical.dart';
import '../entities/booking.dart';
import '../entities/clinic_data.dart';
import '../entities/clinic_extras.dart';
import '../entities/dental_case.dart';
import '../entities/patient.dart';
import '../logic/stages.dart';
import '../logic/teeth.dart';

/// Pure business rules: ClinicData in, ClinicData out. No Flutter, no I/O.
abstract final class ClinicRules {
  static ClinicData putPatient(ClinicData d, Patient p) {
    final i = d.patients.indexWhere((x) => x.id == p.id);
    final l = [...d.patients];
    if (i < 0) {
      l.add(p);
    } else {
      l[i] = p;
    }
    return d.copyWith(patients: l);
  }

  static ClinicData putCase(ClinicData d, DentalCase c) {
    final i = d.cases.indexWhere((x) => x.id == c.id);
    final l = [...d.cases];
    if (i < 0) {
      l.add(c);
    } else {
      l[i] = c;
    }
    return d.copyWith(cases: l);
  }

  /// When a case completes, mark its teeth on the chart (RCT -> rct, filling -> filled ...).
  /// Returns the applied status key (or null).
  static (ClinicData, String?) applyDone(ClinicData d, DentalCase c) {
    final st = CaseTypes.doneStatus[c.type];
    final p = d.patient(c.patientId);
    if (st == null || p == null || c.teeth.isEmpty) return (d, null);
    final teeth = {...p.teeth};
    for (final t in c.teeth) {
      teeth[t] = (teeth[t] ?? const ToothRecord()).copyWith(status: st);
    }
    return (putPatient(d, p.copyWith(teeth: teeth)), st);
  }

  static (ClinicData, String?) setCaseStatus(ClinicData d, String caseId, String status) {
    final c = d.caseById(caseId);
    if (c == null || c.status == status) return (d, null);
    final nc = c.copyWith(status: status);
    var next = putCase(d, nc);
    if (status == CaseStatus.done) return applyDone(next, nc);
    return (next, null);
  }

  /// Insert or update a session; auto-completes the case when its last stage is recorded.
  static ({ClinicData data, bool autoCompleted, String? statusApplied}) saveSession(
      ClinicData d, String caseId, Session s) {
    final c = d.caseById(caseId)!;
    final i = c.sessions.indexWhere((x) => x.id == s.id);
    final sessions = [...c.sessions];
    if (i < 0) {
      sessions.add(s);
    } else {
      sessions[i] = s;
    }
    var nc = c.copyWith(sessions: sessions, status: c.isPlanned ? CaseStatus.active : c.status);
    var next = putCase(d, nc);
    final si = StageInfo.of(nc);
    if (si.n > 0 && !nc.isDone && si.done.containsKey(si.steps.last.id)) {
      nc = nc.copyWith(status: CaseStatus.done);
      next = putCase(next, nc);
      final (n2, st) = applyDone(next, nc);
      return (data: n2, autoCompleted: true, statusApplied: st);
    }
    return (data: next, autoCompleted: false, statusApplied: null);
  }

  /// Creates a case. For root canals, canals are pre-filled from the tooth template and
  /// healthy/caries teeth are marked "needs RCT". "Other" + a name registers a custom type.
  static (ClinicData, DentalCase) createCase(
    ClinicData d, {
    required String id,
    required String patientId,
    required String type,
    String otherName = '',
    required List<String> teeth,
    required double total,
    required String clinic,
    required String notes,
    required int now,
    bool planned = false,
  }) {
    var t = type;
    var settings = d.settings;
    if (type == CaseTypes.other && otherName.trim().isNotEmpty) {
      t = otherName.trim();
      final baseLabel = CaseTypes.labelsAr.entries.where((e) => e.value == t).map((e) => e.key).firstOrNull;
      if (baseLabel != null && baseLabel != CaseTypes.other) {
        t = baseLabel;
      } else if (!settings.customTypes.contains(t)) {
        settings = settings.copyWith(customTypes: [...settings.customTypes, t]);
      }
    }
    final canals = <String, List<Canal>>{};
    var next = d.copyWith(settings: settings);
    if (t == CaseTypes.rct) {
      final p = d.patient(patientId);
      final tr = {...?p?.teeth};
      for (final tooth in teeth) {
        canals[tooth] = canalTemplate(tooth).map((n) => Canal(name: n)).toList();
        final s0 = tr[tooth]?.status ?? 'healthy';
        if (s0 == 'healthy' || s0 == 'caries') tr[tooth] = (tr[tooth] ?? const ToothRecord()).copyWith(status: 'rct_need');
      }
      if (p != null) next = putPatient(next, p.copyWith(teeth: tr));
    }
    final c = DentalCase(
      id: id,
      patientId: patientId,
      type: t,
      teeth: teeth,
      total: total,
      clinic: clinic,
      createdAt: now,
      notes: notes,
      canals: canals,
      status: planned ? CaseStatus.planned : CaseStatus.active,
    );
    return (putCase(next, c), c);
  }

  static ClinicData putBooking(ClinicData d, Booking b) {
    final i = d.bookings.indexWhere((x) => x.id == b.id);
    final list = [...d.bookings];
    if (i < 0) {
      list.add(b);
    } else {
      list[i] = b;
    }
    return d.copyWith(bookings: list);
  }

  static ClinicData removeBooking(ClinicData d, String id) =>
      d.copyWith(bookings: d.bookings.where((b) => b.id != id).toList());

  /// Delete a patient with all cases. Returns the media ids that must be removed from disk.
  static (ClinicData, List<String>) deletePatient(ClinicData d, String id) {
    final media = <String>[];
    final p = d.patient(id);
    if (p != null) media.addAll(p.documents.map((e) => e.id));
    final gone = d.cases.where((c) => c.patientId == id).toList();
    for (final c in gone) {
      media.addAll(c.mediaIds);
    }
    final goneIds = gone.map((c) => c.id).toSet();
    return (
      d.copyWith(
        patients: d.patients.where((x) => x.id != id).toList(),
        cases: d.cases.where((c) => c.patientId != id).toList(),
        bookings: d.bookings.where((b) => b.patientId != id).toList(),
        portfolio: d.portfolio
            .copyWith(items: d.portfolio.items.where((x) => !goneIds.contains(x.caseId)).toList()),
      ),
      media
    );
  }

  static (ClinicData, List<String>) deleteCase(ClinicData d, String id) {
    final c = d.caseById(id);
    return (
      d.copyWith(
        cases: d.cases.where((x) => x.id != id).toList(),
        portfolio: d.portfolio.copyWith(items: d.portfolio.items.where((x) => x.caseId != id).toList()),
      ),
      c?.mediaIds ?? const []
    );
  }

  static ClinicData deleteCampaign(ClinicData d, String id) => d.copyWith(
        campaigns: d.campaigns.where((x) => x.id != id).toList(),
        cases: [for (final c in d.cases) c.source == id ? c.copyWith(source: '') : c],
      );

  /// Rename an option-list value and propagate it to stored records (prototype `propagate`).
  static ClinicData renameListItem(ClinicData d, String key, int index, String value) {
    final list = [...d.list(key)];
    if (index < 0 || index >= list.length) return d;
    final old = list[index];
    if (old == value) return d;
    list[index] = value;
    var next = setList(d, key, list);
    String r(String x) => x == old ? value : x;

    switch (key) {
      case ListKeys.cond:
        next = next.copyWith(patients: [
          for (final p in next.patients)
            p.conditions.any((c) => c.key == old)
                ? p.copyWith(conditions: [for (final c in p.conditions) c.key == old ? c.copyWith(key: value) : c])
                : p
        ]);
      case ListKeys.imp:
        next = next.copyWith(patients: [
          for (final p in next.patients)
            p.impression.tags.contains(old)
                ? p.copyWith(impression: Impression(tags: p.impression.tags.map(r).toList(), note: p.impression.note))
                : p
        ]);
      case ListKeys.canalNames:
        next = next.copyWith(cases: [
          for (final c in next.cases)
            c.copyWith(
              canals: c.canals.map((k, v) => MapEntry(k, [for (final x in v) x.name == old ? x.copyWith(name: value) : x])),
              events: [for (final e in c.events) e.canal == old ? e.copyWith(canal: value) : e],
            )
        ]);
      case ListKeys.evtRct:
      case ListKeys.evtExt:
        final ty = key == ListKeys.evtRct ? CaseTypes.rct : CaseTypes.extraction;
        next = next.copyWith(cases: [
          for (final c in next.cases)
            c.type == ty ? c.copyWith(events: [for (final e in c.events) e.type == old ? e.copyWith(type: value) : e]) : c
        ]);
      case ListKeys.evtOut:
        next = next.copyWith(cases: [
          for (final c in next.cases)
            c.copyWith(events: [for (final e in c.events) e.outcome == old ? e.copyWith(outcome: value) : e])
        ]);
      case ListKeys.pdoc:
        next = next.copyWith(patients: [
          for (final p in next.patients)
            p.documents.any((x) => x.stage == old)
                ? p.copyWith(documents: [for (final x in p.documents) x.stage == old ? x.copyWith(stage: value) : x])
                : p
        ]);
      case ListKeys.clinics:
        final shares = {...next.settings.shares};
        if (shares.containsKey(old)) shares[value] = shares.remove(old)!;
        next = next.copyWith(
          settings: next.settings.copyWith(shares: shares),
          patients: [for (final p in next.patients) p.clinic == old ? p.copyWith(clinic: value) : p],
          cases: [for (final c in next.cases) c.clinic == old ? c.copyWith(clinic: value) : c],
        );
      case ListKeys.assistants:
        next = next.copyWith(cases: [
          for (final c in next.cases)
            c.sessions.any((s) => s.assistant == old)
                ? c.copyWith(sessions: [for (final s in c.sessions) s.assistant == old ? s.copyWith(assistant: value) : s])
                : c
        ]);
    }
    return _keepIdentity(d, next);
  }

  static ClinicData setList(ClinicData d, String key, List<String> list) {
    if (key == ListKeys.clinics) return d.copyWith(settings: d.settings.copyWith(clinics: list));
    if (key == ListKeys.assistants) return d.copyWith(settings: d.settings.copyWith(assistants: list));
    return d.copyWith(settings: d.settings.copyWith(lists: {...d.settings.lists, key: list}));
  }

  static ClinicData resetList(ClinicData d, String key) =>
      d.copyWith(settings: d.settings.copyWith(lists: {...d.settings.lists}..remove(key)));

  /// Rebuilt-but-unchanged entities are swapped back for the originals so only real
  /// changes are persisted (the controller diffs by identity).
  static ClinicData _keepIdentity(ClinicData before, ClinicData after) {
    final pb = {for (final p in before.patients) p.id: p};
    final cb = {for (final c in before.cases) c.id: c};
    bool same(Object a, Object b) => _json(a) == _json(b);
    return after.copyWith(
      patients: [for (final p in after.patients) pb[p.id] != null && same(pb[p.id]!, p) ? pb[p.id]! : p],
      cases: [for (final c in after.cases) cb[c.id] != null && same(cb[c.id]!, c) ? cb[c.id]! : c],
    );
  }

  static String _json(Object o) => o is Patient ? o.toJson().toString() : (o as DentalCase).toJson().toString();

  /// Adds every completed case that is not yet in the portfolio. Returns how many were added.
  static (ClinicData, int) portfolioAddCompleted(ClinicData d) {
    final add = d.cases.where((c) => c.isDone && !d.portfolio.has(c.id)).map((c) => PortfolioItem(caseId: c.id)).toList();
    if (add.isEmpty) return (d, 0);
    return (d.copyWith(portfolio: d.portfolio.copyWith(items: [...d.portfolio.items, ...add])), add.length);
  }
}
