import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/clinical.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/clinic_data.dart';
import '../../domain/entities/patient.dart';
import '../../domain/logic/stages.dart';
import '../../domain/logic/teeth.dart';
import '../providers/providers.dart';

/// Stage colour of the most recent in-progress case on a tooth (ring colour), or null.
StageColor? toothStageColor(ClinicData d, String patientId, String toothId) {
  StageColor? col;
  var ts = 0;
  for (final c in d.cases) {
    if (c.patientId != patientId || c.isDone || !c.teeth.contains(toothId)) continue;
    final si = StageInfo.of(c);
    if (si.n > 0 && si.last >= 0 && !si.finished && c.createdAt >= ts) {
      col = si.color;
      ts = c.createdAt;
    }
  }
  return col;
}

/// Adult 16/16 or child 10/10 chart. [selected] enables selection mode; [plain] hides case colours/dots.
class ToothChart extends ConsumerWidget {
  const ToothChart({super.key, required this.patient, required this.onTap, this.selected, this.plain = false});
  final Patient patient;
  final ValueChanged<String> onTap;
  final Set<String>? selected;
  final bool plain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final d = ref.watch(dataProvider);
    final l = ref.watch(l10nProvider);
    final child = patient.isChild;

    Widget row(String arch) {
      final seq = archSequence(child: child, arch: arch);
      final half = seq.length ~/ 2;
      return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < seq.length; i++) ...[
          if (i == half)
            Container(width: 2, margin: const EdgeInsets.symmetric(horizontal: 2), color: c.lineStrong),
          Expanded(child: _cell(context, d, seq[i], arch == 'U', child)),
        ]
      ]);
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        decoration: BoxDecoration(
            color: c.surface2, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(l.t('يمين المريض'), style: TextStyle(fontSize: 11, color: c.muted)),
              Text(l.t('يسار المريض'), style: TextStyle(fontSize: 11, color: c.muted)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.lineStrong, width: 2))),
            child: IntrinsicHeight(child: row('U')),
          ),
          IntrinsicHeight(child: row('L')),
        ]),
      ),
    );
  }

  Widget _cell(BuildContext context, ClinicData d, String id, bool upper, bool child) {
    final c = context.c;
    final t = patient.tooth(id);
    final sel = selected?.contains(id) ?? false;
    final hasCase = !plain && d.cases.any((x) => x.patientId == patient.id && !x.isDone && x.teeth.contains(id));
    final sc = plain ? null : toothStageColor(d, patient.id, id);
    final Color? col = sc != null ? c.stage(sc) : c.toothStatus(t.status);
    final n = ToothId.parse(id).n;
    final num = Text('$n',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.muted, height: 1.2));
    final shape = SizedBox(
      width: child ? 34 : 28,
      child: AspectRatio(
        aspectRatio: 24 / 30,
        child: CustomPaint(
          painter: _ToothPainter(
            fill: col != null ? mix(col, c.surface, 48) : c.surface,
            stroke: col ?? c.lineStrong,
            missing: t.status == 'missing',
            flip: upper,
          ),
        ),
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(id),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: .5),
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: sel ? c.accentSoft : col?.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: sel ? c.accent : col ?? Colors.transparent, width: sel ? 2.5 : 1.5),
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          Column(mainAxisSize: MainAxisSize.min, children: [
            if (upper) num,
            const SizedBox(height: 2),
            Flexible(child: shape),
            const SizedBox(height: 2),
            if (!upper) num,
          ]),
          if (hasCase) Positioned(top: 1, right: 1, child: _dot(c.accent)),
          if (t.dx.isNotEmpty && !plain) Positioned(top: 1, left: 1, child: _dot(c.warn)),
        ]),
      ),
    );
  }

  Widget _dot(Color col) => Container(width: 6, height: 6, decoration: BoxDecoration(color: col, shape: BoxShape.circle));
}

Path toothPath() => Path()
  ..moveTo(5, 3)
  ..cubicTo(8, 1, 16, 1, 19, 3)
  ..cubicTo(22, 5, 21, 11, 20, 15)
  ..cubicTo(19, 20, 19, 27, 16, 27)
  ..cubicTo(14, 27, 14, 20, 12, 20)
  ..cubicTo(10, 20, 10, 27, 8, 27)
  ..cubicTo(5, 27, 5, 20, 4, 15)
  ..cubicTo(3, 11, 2, 5, 5, 3)
  ..close();

class _ToothPainter extends CustomPainter {
  _ToothPainter({required this.fill, required this.stroke, required this.missing, required this.flip});
  final Color fill, stroke;
  final bool missing, flip;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (flip) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    canvas.scale(size.width / 24, size.height / 30);
    final path = toothPath();
    if (!missing) canvas.drawPath(path, Paint()..color = fill);
    final sp = Paint()
      ..color = missing ? stroke.withValues(alpha: .7) : stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;
    if (missing) {
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, d + 3), sp);
          d += 5;
        }
      }
    } else {
      canvas.drawPath(path, sp);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ToothPainter o) => o.fill != fill || o.stroke != stroke || o.missing != missing || o.flip != flip;
}

/// Colour legend under the chart.
class ChartLegend extends ConsumerWidget {
  const ChartLegend({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    Widget item(Widget sw, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
          sw,
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
        ]);
    return Wrap(spacing: 12, runSpacing: 6, children: [
      for (final e in kToothStatus.entries)
        if (c.toothStatus(e.key) != null)
          item(
              Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: c.toothStatus(e.key), borderRadius: BorderRadius.circular(3))),
              l.t(e.value)),
      item(Container(width: 7, height: 7, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)),
          l.t('إجراء جاري')),
      item(Container(width: 7, height: 7, decoration: BoxDecoration(color: c.warn, shape: BoxShape.circle)),
          l.t('تشخيص مكتوب')),
    ]);
  }
}
