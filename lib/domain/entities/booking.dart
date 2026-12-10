import 'common.dart';

abstract final class BookingStatus {
  static const scheduled = 'scheduled';
  static const done = 'done';
  static const cancelled = 'cancelled';
  static const noShow = 'noshow';
  static const all = [scheduled, done, cancelled, noShow];
}

/// An appointment booked directly (consultation, check-up, new patient...), not tied to a case's session.
/// Follow-up visits typed at the end of a session stay on the session (`Session.next`).
class Booking {
  final String id;
  final String patientId;
  final String at; // local datetime yyyy-MM-ddTHH:mm
  final int minutes;
  final String reason; // label key, e.g. 'كشف'
  final String note;
  final String status; // BookingStatus
  final int createdAt;

  const Booking({
    required this.id,
    required this.patientId,
    required this.at,
    this.minutes = 30,
    this.reason = '',
    this.note = '',
    this.status = BookingStatus.scheduled,
    required this.createdAt,
  });

  bool get isScheduled => status == BookingStatus.scheduled;

  Booking copyWith({String? patientId, String? at, int? minutes, String? reason, String? note, String? status}) => Booking(
        id: id,
        patientId: patientId ?? this.patientId,
        at: at ?? this.at,
        minutes: minutes ?? this.minutes,
        reason: reason ?? this.reason,
        note: note ?? this.note,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'at': at,
        'minutes': minutes,
        'reason': reason,
        'note': note,
        'status': status,
        'createdAt': createdAt,
      };

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: toStr(j['id']),
        patientId: toStr(j['patientId']),
        at: toStr(j['at']),
        minutes: toInt(j['minutes']) > 0 ? toInt(j['minutes']) : 30,
        reason: toStr(j['reason']),
        note: toStr(j['note']),
        status: BookingStatus.all.contains(toStr(j['status'])) ? toStr(j['status']) : BookingStatus.scheduled,
        createdAt: toInt(j['createdAt']),
      );
}
