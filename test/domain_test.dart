import 'package:dental_clinic/core/constants/clinical.dart';
import 'package:dental_clinic/core/l10n/l10n.dart';
import 'package:dental_clinic/core/utils/dates.dart';
import 'package:dental_clinic/data/seed/demo_seed.dart';
import 'package:dental_clinic/domain/entities/booking.dart';
import 'package:dental_clinic/domain/entities/clinic_data.dart';
import 'package:dental_clinic/domain/entities/clinic_extras.dart';
import 'package:dental_clinic/domain/entities/dental_case.dart';
import 'package:dental_clinic/domain/logic/appointments.dart';
import 'package:dental_clinic/domain/entities/patient.dart';
import 'package:dental_clinic/domain/logic/finance.dart';
import 'package:dental_clinic/domain/logic/medical_alerts.dart';
import 'package:dental_clinic/domain/logic/schedule.dart';
import 'package:dental_clinic/domain/logic/studio_layout.dart';
import 'package:dental_clinic/presentation/features/today/day_timeline.dart';
import 'package:dental_clinic/domain/logic/stages.dart';
import 'package:dental_clinic/domain/usecases/clinic_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  final seed = DemoSeed.build(now: DateTime(2026, 6, 15, 10));

  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en_GB');
    await initializeDateFormatting('en_US');
  });

  group('finance', () {
    test('overall totals equal the sum of session payments and shares', () {
      final r = calcFinance(seed.cases, 'all', seed.settings);
      final gross = seed.cases.fold(0.0, (s, c) => s + paidOf(c));
      final mine = seed.cases.fold(0.0, (s, c) => s + paidOf(c) * shareOf(c, seed.settings) / 100);
      expect(r.gross, closeTo(gross, .001));
      expect(r.mine, closeTo(mine, .001));
      expect(r.net, closeTo(r.mine - r.materials - r.lab, .001));
      expect(r.gross, greaterThan(0));
    });

    test('case share overrides the clinic share', () {
      final c6 = seed.caseById('c6')!;
      expect(shareOf(c6, seed.settings), 70);
      final c1 = seed.caseById('c1')!;
      expect(shareOf(c1, seed.settings), seed.settings.shares[DemoSeed.clinicA]);
    });

    test('monthly periods add up to the overall total', () {
      final months = <String>{
        for (final c in seed.cases)
          for (final s in c.sessions) s.date.substring(0, 7)
      };
      final sum = months.fold(0.0, (a, m) => a + calcFinance(seed.cases, m, seed.settings).gross);
      expect(sum, closeTo(calcFinance(seed.cases, 'all', seed.settings).gross, .001));
    });
  });

  group('rules', () {
    test('a session that finishes the last step auto-completes the case', () {
      final c1 = seed.caseById('c1')!;
      expect(c1.isDone, isFalse);
      final all = stepsOf(c1.type).map((s) => s.id).toList();
      final r = ClinicRules.saveSession(
          seed, 'c1', Session(id: 'sx', date: ymd(DateTime(2026, 6, 15)), steps: all, paid: 100));
      expect(r.autoCompleted, isTrue);
      expect(r.data.caseById('c1')!.isDone, isTrue);
      expect(StageInfo.of(r.data.caseById('c1')!).finished, isTrue);
    });

    test('a session without the last step keeps the case active', () {
      final first = stepsOf(CaseTypes.rct).first.id;
      final r = ClinicRules.saveSession(
          seed, 'c1', Session(id: 'sy', date: ymd(DateTime(2026, 6, 15)), steps: [first]));
      expect(r.autoCompleted, isFalse);
      expect(r.data.caseById('c1')!.isDone, isFalse);
    });

    test('a planned case owes nothing until its first visit, which starts it', () {
      final pid = seed.patients.first.id;
      final (d1, c) = ClinicRules.createCase(seed,
          id: 'plan1', patientId: pid, type: CaseTypes.scaling, teeth: const [], total: 800, clinic: '', notes: '', now: 1, planned: true);
      expect(c.isPlanned, isTrue);
      expect(remainingOf(c), 0);
      final first = stepsOf(CaseTypes.scaling).first.id;
      final r = ClinicRules.saveSession(d1, 'plan1', Session(id: 'p1s', date: ymd(DateTime(2026, 6, 15)), steps: [first], paid: 300));
      final started = r.data.caseById('plan1')!;
      expect(started.isPlanned, isFalse);
      expect(started.status, CaseStatus.active);
      expect(remainingOf(started), 500);
    });

    test('appointment states: late, next, upcoming, and done once a later session exists', () {
      final base = DateTime(2026, 6, 15, 12);
      Appointment ap(String id, DateTime at, {List<Session> extra = const []}) {
        final s = Session(id: id, date: ymd(DateTime(2026, 6, 1)), next: '${ymd(at)}T${at.hour.toString().padLeft(2, '0')}:00');
        final c = DentalCase(id: 'cx$id', patientId: 'p', type: CaseTypes.scaling, createdAt: 0, sessions: [s, ...extra]);
        return Appointment(at, c, null, s);
      }
      final list = [
        ap('a', DateTime(2026, 6, 15, 9)), // passed, no visit -> late
        ap('b', DateTime(2026, 6, 15, 10), extra: [Session(id: 'v', date: '2026-06-15')]), // visited -> done
        ap('c', DateTime(2026, 6, 15, 14)), // first still to come -> next
        ap('d', DateTime(2026, 6, 15, 16)), // -> upcoming
      ];
      expect(appointmentStates(list, now: base), [ApptState.late, ApptState.done, ApptState.next, ApptState.upcoming]);
    });

    test('medical alerts: allergy always, blood thinners only before surgery', () {
      final p = seed.patients.first.copyWith(conditions: const [
        MedicalCondition(key: 'حساسية أدوية', note: 'بنسلين'),
        MedicalCondition(key: 'سيولة الدم'),
        MedicalCondition(key: 'سكر'),
      ]);
      expect(medicalAlerts(p).map((a) => a.condition), ['حساسية أدوية']);
      expect(medicalAlerts(p, caseType: CaseTypes.filling).map((a) => a.condition), ['حساسية أدوية']);
      expect(medicalAlerts(p, caseType: CaseTypes.extraction).map((a) => a.condition), ['حساسية أدوية', 'سيولة الدم', 'سكر']);
      expect(medicalAlerts(p, caseType: CaseTypes.filling, steps: ['anes']).map((a) => a.condition), ['حساسية أدوية', 'سكر']);
      expect(medicalAlerts(p).first.note, 'بنسلين');
    });

    test('age comes from the birth date and respects the birthday; details survive JSON', () {
      final now = DateTime(2026, 12, 10);
      expect(ageFromBirth('1990-12-10', now), 36); // birthday today
      expect(ageFromBirth('1990-12-11', now), 35); // birthday tomorrow
      expect(ageFromBirth('', now), isNull);
      expect(ageFromBirth('2030-01-01', now), isNull); // future
      final p = seed.patients.first.copyWith(birth: '2018-03-05', guardian: 'أم أحمد', guardianPhone: '0100', address: 'المعادي', referral: 'فيسبوك');
      final back = Patient.fromJson(p.toJson());
      expect(back.birth, '2018-03-05');
      expect(back.guardian, 'أم أحمد');
      expect(back.referral, 'فيسبوك');
      expect(back.age, ageFromBirth('2018-03-05', DateTime.now()));
    });

    group('bookings and schedule', () {
      final now = DateTime(2026, 6, 15, 8);
      final pid = seed.patients.first.id;
      Booking bk(String id, String at, {int minutes = 30, String status = BookingStatus.scheduled}) =>
          Booking(id: id, patientId: pid, at: at, minutes: minutes, status: status, createdAt: 0);
      // an empty clinic so only the bookings under test are on the schedule
      ClinicData withBookings(List<Booking> list) => ClinicData(patients: seed.patients, bookings: list);

      test('overlap is detected, back-to-back is not, and the booking being edited is ignored', () {
        final d = withBookings([bk('a', '2026-06-15T10:00', minutes: 60)]);
        expect(scheduleConflicts(d, DateTime(2026, 6, 15, 10, 30), 30, now: now), hasLength(1));
        expect(scheduleConflicts(d, DateTime(2026, 6, 15, 9, 45), 30, now: now), hasLength(1)); // ends 10:15
        expect(scheduleConflicts(d, DateTime(2026, 6, 15, 11, 0), 30, now: now), isEmpty); // starts when 'a' ends
        expect(scheduleConflicts(d, DateTime(2026, 6, 15, 9, 0), 60, now: now), isEmpty); // ends when 'a' starts
        expect(scheduleConflicts(d, DateTime(2026, 6, 15, 10, 30), 30, exceptBookingId: 'a', now: now), isEmpty);
      });

      test('cancelled, no-show and finished bookings free the slot', () {
        for (final st in [BookingStatus.cancelled, BookingStatus.noShow, BookingStatus.done]) {
          final d = withBookings([bk('a', '2026-06-15T10:00', status: st)]);
          expect(scheduleConflicts(d, DateTime(2026, 6, 15, 10, 0), 30, now: now), isEmpty, reason: st);
        }
      });

      test('states: first scheduled booking still to come is next; statuses map through', () {
        final d = withBookings([
          bk('late', '2026-06-15T07:00'),
          bk('x', '2026-06-15T09:00', status: BookingStatus.noShow),
          bk('n', '2026-06-15T10:00'),
          bk('u', '2026-06-15T11:00'),
          bk('c', '2026-06-15T12:00', status: BookingStatus.cancelled),
          bk('d', '2026-06-15T13:00', status: BookingStatus.done),
        ]);
        final day = scheduleFrom(d, now: now);
        expect(scheduleStates(day, now: now),
            [ApptState.late, ApptState.noShow, ApptState.next, ApptState.upcoming, ApptState.cancelled, ApptState.done]);
      });

      test('timeline columns: overlapping items sit side by side, later ones reuse a free column', () {
        final d = withBookings([
          bk('a', '2026-06-15T10:00', minutes: 60),
          bk('b', '2026-06-15T10:30'), // overlaps a -> second column
          bk('c', '2026-06-15T11:00'), // a has ended -> column 0 again
        ]);
        expect(DayTimeline.columns(scheduleFrom(d, now: now)), [0, 1, 0]);
      });

      test('no-show count and JSON round trip; deleting the patient removes their bookings', () {
        final d = withBookings([bk('x', '2026-06-15T09:00', status: BookingStatus.noShow), bk('y', '2026-06-16T09:00')]);
        expect(noShowCount(d, pid), 1);
        final back = Booking.fromJson(d.bookings.first.toJson());
        expect(back.status, BookingStatus.noShow);
        expect(back.minutes, 30);
        expect(Booking.fromJson({'id': 'z', 'patientId': pid, 'at': '2026-06-15T09:00', 'status': 'weird'}).status, BookingStatus.scheduled);
        final (after, _) = ClinicRules.deletePatient(d, pid);
        expect(after.bookings, isEmpty);
      });
    });

    test('outside portfolio work: keys, JSON, survives case/patient deletion, logo kept', () {
      final it = PortfolioItem.custom(id: 'u1', title: 'ابتسامة', images: const ['m1', 'm2']);
      expect(it.isCustom, isTrue);
      expect(it.caseId, 'x:u1');
      final back = PortfolioItem.fromJson(it.toJson());
      expect(back.images, ['m1', 'm2']);
      expect(back.title, 'ابتسامة');
      var d = seed.copyWith(portfolio: seed.portfolio.copyWith(logo: 'logo1', items: [...seed.portfolio.items, it]));
      expect(d.portfolioItems.any((x) => x.caseId == 'x:u1'), isTrue, reason: 'listed although there is no case behind it');
      expect(Portfolio.fromJson(d.portfolio.toJson()).logo, 'logo1');
      final (after, _) = ClinicRules.deletePatient(d, seed.patients.first.id);
      expect(after.portfolio.items.any((x) => x.caseId == 'x:u1'), isTrue, reason: 'outside work is not tied to a patient');
      // an old portfolio saved before this feature still loads
      expect(PortfolioItem.fromJson({'caseId': 'c2', 'on': true}).images, isEmpty);
    });

    test('studio layouts: every layout/count/size fits the canvas without overlaps', () {
      for (final a in StudioAspect.values) {
        for (var n = 1; n <= 4; n++) {
          for (final lay in StudioLayout.values) {
            final r = studioRects(lay, n, a);
            final why = '${lay.name} n=$n ${a.name}';
            expect(r, hasLength(n), reason: why);
            for (final x in r) {
              expect(x.l, greaterThanOrEqualTo(0), reason: why);
              expect(x.t, greaterThanOrEqualTo(0), reason: why);
              expect(x.r, lessThanOrEqualTo(1.0000001), reason: why);
              expect(x.b, lessThanOrEqualTo(1.0000001), reason: why);
              expect(x.w, greaterThan(.05), reason: why);
              expect(x.h, greaterThan(.05), reason: why);
            }
            for (var i = 0; i < r.length; i++) {
              for (var j = i + 1; j < r.length; j++) {
                final o = r[i].l < r[j].r - 1e-9 && r[j].l < r[i].r - 1e-9 && r[i].t < r[j].b - 1e-9 && r[j].t < r[i].b - 1e-9;
                expect(o, isFalse, reason: 'photos $i and $j overlap: $why');
              }
            }
          }
        }
      }
      expect(layoutsFor(1), [StudioLayout.single]);
      expect(defaultLayout(2, StudioAspect.square), StudioLayout.side);
      expect(defaultLayout(2, StudioAspect.story), StudioLayout.stack);
    });

    test('renaming a clinic renames it on cases, patients and shares', () {
      final i = seed.settings.clinics.indexOf(DemoSeed.clinicA);
      final share = seed.settings.shares[DemoSeed.clinicA];
      final d = ClinicRules.renameListItem(seed, ListKeys.clinics, i, 'عيادة جديدة');
      expect(d.settings.clinics, contains('عيادة جديدة'));
      expect(d.settings.clinics, isNot(contains(DemoSeed.clinicA)));
      expect(d.cases.where((c) => c.clinic == DemoSeed.clinicA), isEmpty);
      expect(d.cases.where((c) => c.clinic == 'عيادة جديدة'), isNotEmpty);
      expect(d.settings.shares['عيادة جديدة'], share);
      // untouched entities keep their identity (only real changes are persisted)
      final untouched = seed.cases.firstWhere((c) => c.clinic == DemoSeed.clinicB);
      expect(identical(d.caseById(untouched.id), untouched), isTrue);
    });

    test('renaming an assistant renames it in sessions', () {
      final old = seed.settings.assistants.first;
      final d = ClinicRules.renameListItem(seed, ListKeys.assistants, 0, 'أ. منى');
      final all = [for (final c in d.cases) ...c.sessions];
      expect(all.where((s) => s.assistant == old), isEmpty);
    });

    test('deleting a patient removes their cases and returns their media', () {
      final (d, media) = ClinicRules.deletePatient(seed, 'p1');
      expect(d.patient('p1'), isNull);
      expect(d.cases.where((c) => c.patientId == 'p1'), isEmpty);
      expect(media, isNotEmpty); // c2 has final photos
    });

    test('portfolio add-completed adds every done case once', () {
      final (d, n) = ClinicRules.portfolioAddCompleted(seed);
      final done = seed.cases.where((c) => c.isDone).length;
      expect(d.portfolio.items.length, done);
      expect(n, done - seed.portfolio.items.length);
      final (_, again) = ClinicRules.portfolioAddCompleted(d);
      expect(again, 0);
    });
  });

  group('l10n', () {
    test('modes', () {
      final ar = L10n(LangMode.ar), en = L10n(LangMode.en), mix = L10n(LangMode.mix);
      expect(ar.t('الإعدادات'), 'الإعدادات');
      expect(en.t('الإعدادات'), isNot('الإعدادات'));
      expect(mix.t('الإعدادات'), 'الإعدادات'); // UI stays Arabic in mix
      expect(mix.typeLabel(CaseTypes.rct), en.typeLabel(CaseTypes.rct)); // medical terms English in mix
      expect(ar.typeLabel(CaseTypes.rct), 'حشو عصب');
    });

    test('every feature and list title has an English label', () {
      final en = L10n(LangMode.en);
      final arabic = RegExp('[؀-ۿ]');
      for (final f in kFeatures) {
        expect(arabic.hasMatch(en.t(f.$2)), isFalse, reason: f.$2);
      }
      for (final f in kListTitles) {
        expect(arabic.hasMatch(en.t(f.$2)), isFalse, reason: f.$2);
      }
      for (final s in kSteps.values.expand((x) => x)) {
        expect(arabic.hasMatch(en.stepLabel(s)), isFalse, reason: s.id);
      }
    });
  });
}
