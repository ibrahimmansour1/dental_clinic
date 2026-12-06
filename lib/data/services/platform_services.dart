import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/logic/appointments.dart';

/// Camera / gallery. Images are resized to max 1280 px and JPEG ~82 % (same as the prototype).
class ImageService {
  final _picker = ImagePicker();

  Future<List<Uint8List>> pick({required bool camera, bool multiple = true}) async {
    final List<XFile> files;
    if (camera) {
      final f = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1280, maxHeight: 1280, imageQuality: 82);
      files = f == null ? [] : [f];
    } else if (multiple) {
      files = await _picker.pickMultiImage(maxWidth: 1280, maxHeight: 1280, imageQuality: 82);
    } else {
      final f = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1280, maxHeight: 1280, imageQuality: 82);
      files = f == null ? [] : [f];
    }
    final out = <Uint8List>[];
    for (final f in files) {
      out.add(await f.readAsBytes());
    }
    return out;
  }
}

/// Phone call and WhatsApp reminder.
class ContactService {
  Future<bool> call(String phone) =>
      launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'\s'), '')));

  Future<bool> whatsapp(String phone, String text) => launchUrl(
        Uri.parse('https://wa.me/${waNumber(phone)}?text=${Uri.encodeComponent(text)}'),
        mode: LaunchMode.externalApplication,
      );
}

/// Placeholder "final result" pictures for the demo data (like the prototype's canvas images).
class DemoImages {
  static Future<Uint8List> render(int caseIndex, int i) async {
    const w = 640.0, h = 480.0;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final hue = (caseIndex * 57 + i * 30 + 170) % 360.0;
    final paint = Paint()
      ..shader = ui.Gradient.linear(Offset.zero, const Offset(w, h), [
        HSLColor.fromAHSL(1, hue, .55, .86).toColor(),
        HSLColor.fromAHSL(1, (hue + 40) % 360, .60, .70).toColor(),
      ]);
    c.drawRect(const Rect.fromLTWH(0, 0, w, h), paint);
    final tooth = Path()
      ..moveTo(220, 150)
      ..cubicTo(250, 100, 390, 100, 420, 150)
      ..cubicTo(450, 200, 430, 260, 410, 320)
      ..cubicTo(395, 380, 360, 400, 345, 330)
      ..cubicTo(335, 300, 305, 300, 295, 330)
      ..cubicTo(280, 400, 245, 380, 230, 320)
      ..cubicTo(210, 260, 190, 200, 220, 150);
    c.drawPath(tooth, Paint()..color = const Color(0xEBFFFFFF));
    final tp = TextPainter(
      text: TextSpan(
          text: 'Final result ${i + 1} (demo)',
          style: const TextStyle(color: Color(0x73000000), fontSize: 26, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset((w - tp.width) / 2, 415));
    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}
