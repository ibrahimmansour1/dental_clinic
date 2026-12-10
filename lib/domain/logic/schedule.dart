import '../../core/utils/dates.dart';
import '../entities/booking.dart';
import '../entities/clinic_data.dart';
import '../entities/patient.dart';
import 'appointments.dart';

/// Assumed length of a follow-up visit typed at the end of a session (it stores no length).
const kDefaultVisitMinutes = 30;

/// One entry of the schedule: either a follow-up visit (from a session) or a direct [Booking].
class ScheduleItem {
  final DateTime at;
  final int minutes;
  final Patient? patient;
  final Appointment? followUp;
  final Booking? booking;
  const ScheduleItem._(this.at, this.minutes, this.patient, this.followUp, this.booking);

  factory ScheduleItem.followUp(Appointment a) => ScheduleItem._(a.at, kDefaultVisitMinutes, a.patient, a, null);
  factory ScheduleItem.booking(Booking b, Patient? p) =>
      ScheduleItem._(parseLocal(b.at) ?? DateTime.fromMillisecondsSinceEpoch(0), b.minutes, p, null, b);

  DateTime get end => at.add(Duration(minutes: minutes));

  /// Occupies the chair (a cancelled / no-show / finished booking no longer blocks the slot).
  bool get blocks => booking == null || booking!.isScheduled;
}

/// Follow-up visits and bookings from the start of today onwards, in time order.
List<ScheduleItem> scheduleFrom(ClinicData d, {DateTime? now}) {
  final t0 = startOfDay(now ?? DateTime.now());
  final items = <ScheduleItem>[
    for (final a in upcomingAppointments(d, now: now)) ScheduleItem.followUp(a),
    for (final b in d.bookings)
      if (parseLocal(b.at) case final at? when !at.isBefore(t0)) ScheduleItem.booking(b, d.patient(b.patientId)),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return items;
}

/// Items on the same day that overlap `[at, at + minutes)`. Pass the id of the thing being edited to ignore it.
List<ScheduleItem> scheduleConflicts(ClinicData d, DateTime at, int minutes,
    {String? exceptBookingId, String? exceptSessionId, DateTime? now}) {
  final end = at.add(Duration(minutes: minutes));
  return [
    for (final it in scheduleFrom(d, now: now ?? startOfDay(at)))
      if (it.blocks &&
          !(exceptBookingId != null && it.booking?.id == exceptBookingId) &&
          !(exceptSessionId != null && it.followUp?.session.id == exceptSessionId) &&
          it.at.isBefore(end) &&
          at.isBefore(it.end))
        it,
  ];
}

/// Display state of each item (the list must be one day, in time order).
List<ApptState> scheduleStates(List<ScheduleItem> list, {DateTime? now}) {
  final t = now ?? DateTime.now();
  return markNext([
    for (final it in list)
      switch (it.booking?.status) {
        null => followUpState(it.followUp!, t),
        BookingStatus.done => ApptState.done,
        BookingStatus.cancelled => ApptState.cancelled,
        BookingStatus.noShow => ApptState.noShow,
        _ => it.at.isBefore(t) ? ApptState.late : ApptState.upcoming,
      },
  ]);
}

/// How many times this patient did not turn up.
int noShowCount(ClinicData d, String patientId) =>
    d.bookings.where((b) => b.patientId == patientId && b.status == BookingStatus.noShow).length;
