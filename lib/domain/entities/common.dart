/// Small JSON helpers shared by the entities.
double toDouble(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
int toInt(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
String toStr(Object? v) => v == null ? '' : '$v';
List<String> toStrList(Object? v) => v is List ? v.map((e) => '$e').toList() : <String>[];
List<T> toList<T>(Object? v, T Function(Map<String, dynamic>) f) =>
    v is List ? v.whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList() : <T>[];

/// Reference to an image stored on disk by the MediaStore (never a blob in the DB).
class PhotoRef {
  final String id;
  final String stage; // stage id (see Stages) or a patient-document type label
  final int ts; // epoch ms
  final String note;
  const PhotoRef({required this.id, required this.stage, required this.ts, this.note = ''});

  PhotoRef copyWith({String? stage, String? note}) =>
      PhotoRef(id: id, stage: stage ?? this.stage, ts: ts, note: note ?? this.note);

  Map<String, dynamic> toJson() => {'id': id, 'stage': stage, 'ts': ts, 'note': note};
  factory PhotoRef.fromJson(Map<String, dynamic> j) =>
      PhotoRef(id: toStr(j['id']), stage: toStr(j['stage']), ts: toInt(j['ts']), note: toStr(j['note']));
}
