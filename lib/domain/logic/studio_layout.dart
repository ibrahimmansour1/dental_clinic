import 'dart:math' as math;

/// Rectangle in canvas units: every value is a fraction (0..1) of the canvas width/height.
class NRect {
  final double l, t, w, h;
  const NRect(this.l, this.t, this.w, this.h);
  double get r => l + w;
  double get b => t + h;
}

enum StudioLayout { single, side, stack, bigPlus, grid }

enum StudioAspect {
  square(1, 1),
  portrait(4, 5),
  story(9, 16);

  const StudioAspect(this.w, this.h);
  final int w, h;
  double get ratio => w / h; // width / height
}

/// Layouts that make sense for [n] photos.
List<StudioLayout> layoutsFor(int n) => switch (n) {
      <= 1 => const [StudioLayout.single],
      2 => const [StudioLayout.side, StudioLayout.stack, StudioLayout.bigPlus],
      _ => const [StudioLayout.grid, StudioLayout.bigPlus, StudioLayout.stack, StudioLayout.side],
    };

/// A good first choice for [n] photos on this canvas.
StudioLayout defaultLayout(int n, StudioAspect a) {
  if (n <= 1) return StudioLayout.single;
  if (n == 2) return a == StudioAspect.story ? StudioLayout.stack : StudioLayout.side;
  return StudioLayout.grid;
}

/// Photo rectangles for [n] photos. [gap] is the margin and spacing as a fraction of the canvas width;
/// it is applied equally in pixels on both axes (so it is scaled by the aspect ratio vertically).
List<NRect> studioRects(StudioLayout layout, int n, StudioAspect aspect, {double gap = .012}) {
  if (n <= 0) return const [];
  final gx = gap, gy = gap * aspect.ratio;
  // inner area after the outer margin
  final x0 = gx, y0 = gy, iw = 1 - 2 * gx, ih = 1 - 2 * gy;

  List<NRect> row(double l, double t, double w, double h, int k) {
    final cw = (w - gx * (k - 1)) / k;
    return [for (var i = 0; i < k; i++) NRect(l + i * (cw + gx), t, cw, h)];
  }

  List<NRect> column(double l, double t, double w, double h, int k) {
    final ch = (h - gy * (k - 1)) / k;
    return [for (var i = 0; i < k; i++) NRect(l, t + i * (ch + gy), w, ch)];
  }

  if (n == 1) return [NRect(x0, y0, iw, ih)];
  switch (layout) {
    case StudioLayout.side:
      return row(x0, y0, iw, ih, n);
    case StudioLayout.stack:
      return column(x0, y0, iw, ih, n);
    case StudioLayout.bigPlus:
      final rest = n - 1;
      if (aspect.ratio >= 1) {
        final bw = (iw - gx) * .6;
        return [NRect(x0, y0, bw, ih), ...column(x0 + bw + gx, y0, iw - bw - gx, ih, rest)];
      }
      final bh = (ih - gy) * .6;
      return [NRect(x0, y0, iw, bh), ...row(x0, y0 + bh + gy, iw, ih - bh - gy, rest)];
    case StudioLayout.grid:
    case StudioLayout.single:
      final cols = math.sqrt(n).ceil();
      final rows = (n / cols).ceil();
      final rh = (ih - gy * (rows - 1)) / rows;
      final out = <NRect>[];
      var left = n;
      for (var r = 0; r < rows; r++) {
        final k = math.min(cols, left); // the last row shares the full width
        out.addAll(row(x0, y0 + r * (rh + gy), iw, rh, k));
        left -= k;
      }
      return out;
  }
}
