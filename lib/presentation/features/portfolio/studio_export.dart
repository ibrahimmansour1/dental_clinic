import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../core/theme/app_theme.dart' show kFont;
import '../../../domain/logic/studio_layout.dart';

/// Draws the finished studio picture straight onto a canvas (no widgets, so it does not matter
/// whether the preview is on screen). Uses the same layout maths as the preview.
Future<Uint8List?> renderStudioPng({
  required List<Uint8List> photos,
  required StudioLayout layout,
  required StudioAspect aspect,
  required Color background,
  required bool labels,
  required String beforeLabel,
  required String afterLabel,
  Uint8List? logo,
  int logoCorner = 3,
  double logoScale = .2,
  double width = 1080,
}) async {
  final height = width / aspect.ratio;
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec, Rect.fromLTWH(0, 0, width, height));
  canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = background);

  Future<ui.Image> decode(Uint8List b) async => (await (await ui.instantiateImageCodec(b)).getNextFrame()).image;

  final rects = studioRects(layout, photos.length, aspect);
  for (var i = 0; i < photos.length && i < rects.length; i++) {
    final img = await decode(photos[i]);
    final r = rects[i];
    final dst = Rect.fromLTWH(r.l * width, r.t * height, r.w * width, r.h * height);
    // cover: crop the photo to the cell's proportions, centred
    final cell = dst.width / dst.height, pic = img.width / img.height;
    final src = pic > cell
        ? Rect.fromLTWH((img.width - img.height * cell) / 2, 0, img.height * cell, img.height.toDouble())
        : Rect.fromLTWH(0, (img.height - img.width / cell) / 2, img.width.toDouble(), img.width / cell);
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(dst, Radius.circular(width * .008)))
      ..drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.high)
      ..restore();
    if (labels && photos.length == 2) {
      final tp = TextPainter(
        text: TextSpan(
            text: i == 0 ? beforeLabel : afterLabel,
            style: TextStyle(color: const Color(0xFFFFFFFF), fontSize: width * .035, fontWeight: FontWeight.w700, fontFamily: kFont)),
        textDirection: TextDirection.ltr,
      )..layout();
      final padX = width * .02, padY = width * .008;
      final pill = Rect.fromLTWH(dst.left + width * .015, dst.top + width * .015, tp.width + padX * 2, tp.height + padY * 2);
      canvas.drawRRect(RRect.fromRectAndRadius(pill, Radius.circular(width)), Paint()..color = const Color(0x8C000000));
      tp.paint(canvas, Offset(pill.left + padX, pill.top + padY));
    }
  }

  if (logo != null) {
    final img = await decode(logo);
    final margin = width * .03;
    final lw = width * logoScale;
    final lh = lw * img.height / img.width;
    final x = logoCorner.isEven ? margin : width - margin - lw;
    final y = logoCorner < 2 ? margin : height - margin - math.min(lh, height);
    canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Rect.fromLTWH(x, y, lw, lh),
        Paint()..filterQuality = FilterQuality.high);
  }

  final out = await rec.endRecording().toImage(width.round(), height.round());
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  return data?.buffer.asUint8List();
}
