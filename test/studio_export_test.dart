import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dental_clinic/domain/logic/studio_layout.dart';
import 'package:dental_clinic/presentation/features/portfolio/studio_export.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;

Uint8List _png(int w, int h, int r, int g, int b) {
  final im = img.Image(width: w, height: h);
  img.fill(im, color: img.ColorRgb8(r, g, b));
  return Uint8List.fromList(img.encodePng(im));
}

void main() {
  testWidgets('studio export: right size, photos and logo land where they should', (tt) async {
    await tt.runAsync(() async {
      final red = _png(300, 200, 255, 0, 0), blue = _png(200, 300, 0, 0, 255), logo = _png(100, 100, 0, 255, 0);
      final png = await renderStudioPng(
        photos: [red, blue],
        layout: StudioLayout.side,
        aspect: StudioAspect.portrait,
        background: const Color(0xFFFFFFFF),
        labels: false,
        beforeLabel: 'Before',
        afterLabel: 'After',
        logo: logo,
        logoCorner: 3,
        logoScale: .2,
      );
      expect(png, isNotNull);
      final codec = await ui.instantiateImageCodec(png!);
      final out = (await codec.getNextFrame()).image;
      expect((out.width, out.height), (1080, 1350), reason: '4:5 at 1080 wide');

      final px = (await out.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      Color at(int x, int y) {
        final i = (y * out.width + x) * 4;
        return Color.fromARGB(px.getUint8(i + 3), px.getUint8(i), px.getUint8(i + 1), px.getUint8(i + 2));
      }

      expect(at(270, 600), const Color(0xFFFF0000), reason: 'first photo on the left half');
      expect(at(810, 600), const Color(0xFF0000FF), reason: 'second photo on the right half');
      expect(at(1080 - 32 - 50, 1350 - 32 - 50), const Color(0xFF00FF00), reason: 'logo in the bottom-right corner');
      expect(at(10, 10), const Color(0xFFFFFFFF), reason: 'margin shows the background');
    });
  });
}
