import 'common.dart';

class ToothRecord {
  final String status; // key of kToothStatus
  final String dx;
  const ToothRecord({this.status = 'healthy', this.dx = ''});
  ToothRecord copyWith({String? status, String? dx}) => ToothRecord(status: status ?? this.status, dx: dx ?? this.dx);
  Map<String, dynamic> toJson() => {'status': status, 'dx': dx};
  factory ToothRecord.fromJson(Map<String, dynamic> j) =>
      ToothRecord(status: toStr(j['status']).isEmpty ? 'healthy' : toStr(j['status']), dx: toStr(j['dx']));
}

class MedicalCondition {
  final String key; // label from the editable 'cond' list
  final String note;
  final String month; // pregnancy month 1-9 (only for pregnancy)
  final String since; // yyyy-MM-dd
  const MedicalCondition({required this.key, this.note = '', this.month = '', this.since = ''});
  MedicalCondition copyWith({String? key, String? note, String? month, String? since}) => MedicalCondition(
      key: key ?? this.key, note: note ?? this.note, month: month ?? this.month, since: since ?? this.since);
  Map<String, dynamic> toJson() => {'key': key, 'note': note, 'month': month, 'since': since};
  factory MedicalCondition.fromJson(Map<String, dynamic> j) => MedicalCondition(
      key: toStr(j['key'] ?? j['k']), note: toStr(j['note']), month: toStr(j['month']), since: toStr(j['since']));
}

class Impression {
  final List<String> tags;
  final String note;
  const Impression({this.tags = const [], this.note = ''});
  bool get isEmpty => tags.isEmpty && note.isEmpty;
  Map<String, dynamic> toJson() => {'tags': tags, 'note': note};
  factory Impression.fromJson(Map<String, dynamic>? j) =>
      j == null ? const Impression() : Impression(tags: toStrList(j['tags']), note: toStr(j['note']));
}

class FirstDx {
  final String text;
  final String date; // yyyy-MM-dd
  const FirstDx({this.text = '', this.date = ''});
  Map<String, dynamic> toJson() => {'text': text, 'date': date};
  factory FirstDx.fromJson(Map<String, dynamic>? j) =>
      j == null ? const FirstDx() : FirstDx(text: toStr(j['text']), date: toStr(j['date']));
}

class Patient {
  final String id;
  final String name;
  final int age;
  final String gender; // Gender.male / Gender.female
  final String phone;
  final String nationalId;
  final String clinic;
  final String dentition; // adult | child
  final int createdAt;
  final FirstDx firstDx;
  final Impression impression;
  final List<MedicalCondition> conditions;
  final String otherMedicalNotes;
  final Map<String, ToothRecord> teeth;
  final List<PhotoRef> documents;

  const Patient({
    required this.id,
    required this.name,
    this.age = 0,
    this.gender = 'male',
    this.phone = '',
    this.nationalId = '',
    this.clinic = '',
    this.dentition = 'adult',
    required this.createdAt,
    this.firstDx = const FirstDx(),
    this.impression = const Impression(),
    this.conditions = const [],
    this.otherMedicalNotes = '',
    this.teeth = const {},
    this.documents = const [],
  });

  bool get isChild => dentition == 'child';
  ToothRecord tooth(String id) => teeth[id] ?? const ToothRecord();

  Patient copyWith({
    String? name,
    int? age,
    String? gender,
    String? phone,
    String? nationalId,
    String? clinic,
    String? dentition,
    FirstDx? firstDx,
    Impression? impression,
    List<MedicalCondition>? conditions,
    String? otherMedicalNotes,
    Map<String, ToothRecord>? teeth,
    List<PhotoRef>? documents,
  }) =>
      Patient(
        id: id,
        name: name ?? this.name,
        age: age ?? this.age,
        gender: gender ?? this.gender,
        phone: phone ?? this.phone,
        nationalId: nationalId ?? this.nationalId,
        clinic: clinic ?? this.clinic,
        dentition: dentition ?? this.dentition,
        createdAt: createdAt,
        firstDx: firstDx ?? this.firstDx,
        impression: impression ?? this.impression,
        conditions: conditions ?? this.conditions,
        otherMedicalNotes: otherMedicalNotes ?? this.otherMedicalNotes,
        teeth: teeth ?? this.teeth,
        documents: documents ?? this.documents,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'age': age,
        'gender': gender,
        'phone': phone,
        'nationalId': nationalId,
        'clinic': clinic,
        'dentition': dentition,
        'createdAt': createdAt,
        'firstDx': firstDx.toJson(),
        'impression': impression.toJson(),
        'conditions': conditions.map((e) => e.toJson()).toList(),
        'otherMedicalNotes': otherMedicalNotes,
        'teeth': teeth.map((k, v) => MapEntry(k, v.toJson())),
        'documents': documents.map((e) => e.toJson()).toList(),
      };

  factory Patient.fromJson(Map<String, dynamic> j) => Patient(
        id: toStr(j['id']),
        name: toStr(j['name']),
        age: toInt(j['age']),
        gender: toStr(j['gender']).isEmpty ? 'male' : toStr(j['gender']),
        phone: toStr(j['phone']),
        nationalId: toStr(j['nationalId']),
        clinic: toStr(j['clinic']),
        dentition: toStr(j['dentition']) == 'child' ? 'child' : 'adult',
        createdAt: toInt(j['createdAt']),
        firstDx: FirstDx.fromJson((j['firstDx'] as Map?)?.cast<String, dynamic>()),
        impression: Impression.fromJson((j['impression'] as Map?)?.cast<String, dynamic>()),
        conditions: toList(j['conditions'], MedicalCondition.fromJson),
        otherMedicalNotes: toStr(j['otherMedicalNotes']),
        teeth: ((j['teeth'] as Map?) ?? {}).map((k, v) =>
            MapEntry('$k', ToothRecord.fromJson(Map<String, dynamic>.from(v as Map)))),
        documents: toList(j['documents'], PhotoRef.fromJson),
      );
}
