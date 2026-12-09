import '../../core/constants/clinical.dart';
import 'common.dart';

class Canal {
  final String name;
  final String length; // mm as typed
  final String note;
  const Canal({this.name = '', this.length = '', this.note = ''});
  Canal copyWith({String? name, String? length, String? note}) =>
      Canal(name: name ?? this.name, length: length ?? this.length, note: note ?? this.note);
  Map<String, dynamic> toJson() => {'name': name, 'length': length, 'note': note};
  factory Canal.fromJson(Map<String, dynamic> j) =>
      Canal(name: toStr(j['name']), length: toStr(j['length']), note: toStr(j['note']));
}

/// A material / supply used in a session (name + price).
class MaterialCost {
  final String id;
  final String name;
  final double amount;
  const MaterialCost({required this.id, required this.name, this.amount = 0});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'amount': amount};
  factory MaterialCost.fromJson(Map<String, dynamic> j) =>
      MaterialCost(id: toStr(j['id']), name: toStr(j['name']), amount: toDouble(j['amount']));
}

class Session {
  final String id;
  final String date; // yyyy-MM-dd
  final List<String> steps; // step ids
  final String notes;
  final int minutes;
  final double paid;
  final String assistant;
  final String next; // local datetime yyyy-MM-ddTHH:mm or ''
  final List<MaterialCost> materials;

  const Session({
    required this.id,
    required this.date,
    this.steps = const [],
    this.notes = '',
    this.minutes = 0,
    this.paid = 0,
    this.assistant = '',
    this.next = '',
    this.materials = const [],
  });

  double get materialsTotal => materials.fold(0.0, (s, m) => s + m.amount);

  Session copyWith({
    String? date,
    List<String>? steps,
    String? notes,
    int? minutes,
    double? paid,
    String? assistant,
    String? next,
    List<MaterialCost>? materials,
  }) =>
      Session(
        id: id,
        date: date ?? this.date,
        steps: steps ?? this.steps,
        notes: notes ?? this.notes,
        minutes: minutes ?? this.minutes,
        paid: paid ?? this.paid,
        assistant: assistant ?? this.assistant,
        next: next ?? this.next,
        materials: materials ?? this.materials,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'steps': steps,
        'notes': notes,
        'minutes': minutes,
        'paid': paid,
        'assistant': assistant,
        'next': next,
        'materials': materials.map((e) => e.toJson()).toList(),
      };

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        id: toStr(j['id']),
        date: toStr(j['date']),
        steps: toStrList(j['steps']),
        notes: toStr(j['notes']),
        minutes: toInt(j['minutes']),
        paid: toDouble(j['paid']),
        assistant: toStr(j['assistant']),
        next: toStr(j['next']),
        materials: toList(j['materials'], MaterialCost.fromJson),
      );
}

/// Complication / special note (broken file, ledge, bypass ...).
class CaseEvent {
  final String id;
  final String type;
  final String tooth;
  final String canal;
  final String detail;
  final String handling;
  final String outcome;
  final int ts;
  final List<PhotoRef> before;
  final List<PhotoRef> after;

  const CaseEvent({
    required this.id,
    required this.type,
    this.tooth = '',
    this.canal = '',
    this.detail = '',
    this.handling = '',
    this.outcome = '',
    required this.ts,
    this.before = const [],
    this.after = const [],
  });

  CaseEvent copyWith({
    String? type,
    String? tooth,
    String? canal,
    String? detail,
    String? handling,
    String? outcome,
    List<PhotoRef>? before,
    List<PhotoRef>? after,
  }) =>
      CaseEvent(
        id: id,
        type: type ?? this.type,
        tooth: tooth ?? this.tooth,
        canal: canal ?? this.canal,
        detail: detail ?? this.detail,
        handling: handling ?? this.handling,
        outcome: outcome ?? this.outcome,
        ts: ts,
        before: before ?? this.before,
        after: after ?? this.after,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'tooth': tooth,
        'canal': canal,
        'detail': detail,
        'handling': handling,
        'outcome': outcome,
        'ts': ts,
        'before': before.map((e) => e.toJson()).toList(),
        'after': after.map((e) => e.toJson()).toList(),
      };

  factory CaseEvent.fromJson(Map<String, dynamic> j) => CaseEvent(
        id: toStr(j['id']),
        type: toStr(j['type']),
        tooth: toStr(j['tooth']),
        canal: toStr(j['canal']),
        detail: toStr(j['detail']),
        handling: toStr(j['handling']),
        outcome: toStr(j['outcome']),
        ts: toInt(j['ts']),
        before: toList(j['before'], PhotoRef.fromJson),
        after: toList(j['after'], PhotoRef.fromJson),
      );
}

class LabFee {
  final String name;
  final double amount;
  final String date;
  const LabFee({this.name = '', this.amount = 0, this.date = ''});
  Map<String, dynamic> toJson() => {'name': name, 'amount': amount, 'date': date};
  factory LabFee.fromJson(Map<String, dynamic> j) =>
      LabFee(name: toStr(j['name']), amount: toDouble(j['amount']), date: toStr(j['date']));
}

/// A procedure ("case") on a patient.
class DentalCase {
  final String id;
  final String patientId;
  final String type; // CaseTypes id or custom type name
  final List<String> teeth;
  final double total;
  final String clinic;
  final String status; // CaseStatus
  final int createdAt;
  final String notes;
  final Map<String, List<Canal>> canals;
  final List<Session> sessions;
  final List<CaseEvent> events;
  final List<PhotoRef> photos; // x-rays + before/after/other
  final List<PhotoRef> finals; // 1-2 final photos (portfolio)
  final double? share; // % override, null = clinic default
  final String source; // campaign id or ''
  final LabFee? lab;

  const DentalCase({
    required this.id,
    required this.patientId,
    required this.type,
    this.teeth = const [],
    this.total = 0,
    this.clinic = '',
    this.status = CaseStatus.active,
    required this.createdAt,
    this.notes = '',
    this.canals = const {},
    this.sessions = const [],
    this.events = const [],
    this.photos = const [],
    this.finals = const [],
    this.share,
    this.source = '',
    this.lab,
  });

  bool get isDone => status == CaseStatus.done;
  bool get isPlanned => status == CaseStatus.planned;

  DentalCase copyWith({
    String? type,
    List<String>? teeth,
    double? total,
    String? clinic,
    String? status,
    String? notes,
    Map<String, List<Canal>>? canals,
    List<Session>? sessions,
    List<CaseEvent>? events,
    List<PhotoRef>? photos,
    List<PhotoRef>? finals,
    double? Function()? share,
    String? source,
    LabFee? Function()? lab,
  }) =>
      DentalCase(
        id: id,
        patientId: patientId,
        type: type ?? this.type,
        teeth: teeth ?? this.teeth,
        total: total ?? this.total,
        clinic: clinic ?? this.clinic,
        status: status ?? this.status,
        createdAt: createdAt,
        notes: notes ?? this.notes,
        canals: canals ?? this.canals,
        sessions: sessions ?? this.sessions,
        events: events ?? this.events,
        photos: photos ?? this.photos,
        finals: finals ?? this.finals,
        share: share != null ? share() : this.share,
        source: source ?? this.source,
        lab: lab != null ? lab() : this.lab,
      );

  /// Every media id owned by this case (used when deleting).
  List<String> get mediaIds => [
        ...photos.map((e) => e.id),
        ...finals.map((e) => e.id),
        for (final e in events) ...[...e.before.map((x) => x.id), ...e.after.map((x) => x.id)],
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'type': type,
        'teeth': teeth,
        'total': total,
        'clinic': clinic,
        'status': status,
        'createdAt': createdAt,
        'notes': notes,
        'canals': canals.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
        'sessions': sessions.map((e) => e.toJson()).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'photos': photos.map((e) => e.toJson()).toList(),
        'finals': finals.map((e) => e.toJson()).toList(),
        'share': share,
        'source': source,
        'lab': lab?.toJson(),
      };

  factory DentalCase.fromJson(Map<String, dynamic> j) => DentalCase(
        id: toStr(j['id']),
        patientId: toStr(j['patientId']),
        type: toStr(j['type']),
        teeth: toStrList(j['teeth']),
        total: toDouble(j['total']),
        clinic: toStr(j['clinic']),
        status: switch (toStr(j['status'])) {
          CaseStatus.done => CaseStatus.done,
          CaseStatus.planned => CaseStatus.planned,
          _ => CaseStatus.active,
        },
        createdAt: toInt(j['createdAt']),
        notes: toStr(j['notes']),
        canals: ((j['canals'] as Map?) ?? {}).map((k, v) => MapEntry('$k', toList(v, Canal.fromJson))),
        sessions: toList(j['sessions'], Session.fromJson),
        events: toList(j['events'], CaseEvent.fromJson),
        photos: toList(j['photos'], PhotoRef.fromJson),
        finals: toList(j['finals'], PhotoRef.fromJson),
        share: j['share'] == null ? null : toDouble(j['share']),
        source: toStr(j['source']),
        lab: j['lab'] is Map ? LabFee.fromJson(Map<String, dynamic>.from(j['lab'] as Map)) : null,
      );
}
