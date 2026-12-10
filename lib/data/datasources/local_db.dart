import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite entity store. Each aggregate (patient with its documents, case with its sessions/photos...)
/// is one JSON row. `dirty = 1` marks rows not yet uploaded; deletes are tombstones (`deleted = 1`).
/// Together they *are* the sync outbox.
class LocalDb {
  LocalDb(this.db);
  final Database db;

  static const kPatient = 'patient', kCase = 'case', kCampaign = 'campaign', kBooking = 'booking', kPortfolio = 'portfolio', kSettings = 'settings';

  static Future<LocalDb> open({String name = 'clinic.db', DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final path = name == inMemoryDatabasePath ? name : p.join(await f.getDatabasesPath(), name);
    final db = await f.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''CREATE TABLE entities(
              kind TEXT NOT NULL, id TEXT NOT NULL, json TEXT NOT NULL,
              updated_at INTEGER NOT NULL, dirty INTEGER NOT NULL DEFAULT 1, deleted INTEGER NOT NULL DEFAULT 0,
              PRIMARY KEY(kind, id))''');
            await db.execute('''CREATE TABLE media(
              id TEXT PRIMARY KEY, uploaded INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER NOT NULL)''');
          },
        ));
    return LocalDb(db);
  }

  int get _now => DateTime.now().millisecondsSinceEpoch;

  Future<List<Map<String, dynamic>>> all(String kind) async {
    final rows = await db.query('entities', columns: ['json'], where: 'kind = ? AND deleted = 0', whereArgs: [kind]);
    return rows.map((r) => Map<String, dynamic>.from(jsonDecode(r['json'] as String) as Map)).toList();
  }

  Future<Map<String, dynamic>?> one(String kind, String id) async {
    final rows = await db.query('entities',
        columns: ['json'], where: 'kind = ? AND id = ? AND deleted = 0', whereArgs: [kind, id]);
    return rows.isEmpty ? null : Map<String, dynamic>.from(jsonDecode(rows.first['json'] as String) as Map);
  }

  Future<void> put(String kind, String id, Map<String, dynamic> json, {bool dirty = true}) => db.insert(
        'entities',
        {'kind': kind, 'id': id, 'json': jsonEncode(json), 'updated_at': _now, 'dirty': dirty ? 1 : 0, 'deleted': 0},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  /// Writes without marking the row dirty, keeping an existing dirty flag (device-only changes).
  Future<void> putLocal(String kind, String id, Map<String, dynamic> json) async {
    final n = await db.update('entities', {'json': jsonEncode(json), 'updated_at': _now, 'deleted': 0},
        where: 'kind = ? AND id = ?', whereArgs: [kind, id]);
    if (n == 0) await put(kind, id, json, dirty: false);
  }

  Future<void> remove(String kind, String id) => db.update('entities', {'deleted': 1, 'dirty': 1, 'updated_at': _now},
      where: 'kind = ? AND id = ?', whereArgs: [kind, id]);

  /// Tombstone every row of the given kinds.
  Future<void> removeAll(List<String> kinds) => db.update('entities', {'deleted': 1, 'dirty': 1, 'updated_at': _now},
      where: 'kind IN (${List.filled(kinds.length, '?').join(',')}) AND deleted = 0', whereArgs: kinds);

  Future<void> mediaAdded(String id) => db.insert('media', {'id': id, 'uploaded': 0, 'deleted': 0, 'updated_at': _now},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> mediaRemoved(String id) =>
      db.update('media', {'deleted': 1, 'uploaded': 0, 'updated_at': _now}, where: 'id = ?', whereArgs: [id]);

  Future<int> pendingData() async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM entities WHERE dirty = 1')) ?? 0;

  Future<int> pendingMedia() async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM media WHERE uploaded = 0 AND deleted = 0')) ?? 0;

  /// After a successful upload: clear dirty flags, purge synced tombstones.
  Future<void> markSynced() => db.transaction((tx) async {
        await tx.delete('entities', where: 'deleted = 1');
        await tx.update('entities', {'dirty': 0});
        await tx.delete('media', where: 'deleted = 1');
        await tx.update('media', {'uploaded': 1});
      });
}
