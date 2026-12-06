import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Photos live as JPEG/PNG files in app storage (never blobs in the DB).
class MediaStore {
  MediaStore(this.dir);
  final Directory dir;

  File file(String id) => File(p.join(dir.path, '$id.img'));

  Future<void> write(String id, Uint8List bytes) async {
    if (!await dir.exists()) await dir.create(recursive: true);
    await file(id).writeAsBytes(bytes, flush: true);
  }

  Future<void> delete(String id) async {
    final f = file(id);
    if (await f.exists()) await f.delete();
  }

  Future<void> clear() async {
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
  }
}
