import '../../core/utils/dates.dart';
import '../entities/clinic_data.dart';
import '../entities/dental_case.dart';
import '../entities/patient.dart';

class Appointment {
  final DateTime at;
  final DentalCase c;
  final Patient? patient;
  final Session session;
  const Appointment(this.at, this.c, this.patient, this.session);
}

/// Appointments (session.next) from the start of today onwards, sorted.
List<Appointment> upcomingAppointments(ClinicData d, {DateTime? now}) {
  final t0 = startOfDay(now ?? DateTime.now());
  final items = <Appointment>[];
  for (final c in d.cases) {
    for (final s in c.sessions) {
      final at = parseLocal(s.next);
      if (at != null && !at.isBefore(t0)) items.add(Appointment(at, c, d.patient(c.patientId), s));
    }
  }
  items.sort((a, b) => a.at.compareTo(b.at));
  return items;
}

/// Next appointment of a case (from one hour ago).
DateTime? caseNext(DentalCase c, {DateTime? now}) {
  final t = (now ?? DateTime.now()).subtract(const Duration(hours: 1));
  DateTime? best;
  for (final s in c.sessions) {
    final d = parseLocal(s.next);
    if (d != null && !d.isBefore(t) && (best == null || d.isBefore(best))) best = d;
  }
  return best;
}

DateTime? patientNext(ClinicData d, String patientId, {DateTime? now}) {
  DateTime? best;
  for (final c in d.cases.where((c) => c.patientId == patientId)) {
    final n = caseNext(c, now: now);
    if (n != null && (best == null || n.isBefore(best))) best = n;
  }
  return best;
}

/// WhatsApp number: digits only, `00` prefix dropped, Egyptian leading 0 -> 20.
String waNumber(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) {
    d = d.substring(2);
  } else if (d.startsWith('0')) {
    d = '20${d.substring(1)}';
  }
  return d;
}

enum ApptState { upcoming, next, late, done, cancelled, noShow }

ApptState followUpState(Appointment a, DateTime now) {
  final day = ymd(a.at);
  final i = a.c.sessions.indexWhere((x) => x.id == a.session.id);
  final visited = i >= 0 && a.c.sessions.skip(i + 1).any((x) => x.date.compareTo(day) >= 0);
  if (visited) return ApptState.done;
  return a.at.isBefore(now) ? ApptState.late : ApptState.upcoming;
}

/// The first `upcoming` becomes `next`.
List<ApptState> markNext(List<ApptState> raw) {
  var given = false;
  return [
    for (final st in raw)
      if (st == ApptState.upcoming && !given)
        () {
          given = true;
          return ApptState.next;
        }()
      else
        st,
  ];
}

/// State of an appointment on the day list: `done` when a later session on/after that day exists,
/// `late` when its time has passed without a visit, `next` for the first one still to come.
/// [list] must be the day's appointments in time order.
List<ApptState> appointmentStates(List<Appointment> list, {DateTime? now}) {
  final t = now ?? DateTime.now();
  return markNext([for (final a in list) followUpState(a, t)]);
}
