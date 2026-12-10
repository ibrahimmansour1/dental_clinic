import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/appointments.dart';
import '../../../domain/logic/schedule.dart';
import '../../providers/providers.dart';
import '../../shell/nav.dart';
import '../../sheets/booking_sheet.dart';

/// One day as an hour grid: appointments drawn at their time and length, overlaps side by side,
/// empty hours are the free slots (tap one to book it).
class DayTimeline extends ConsumerWidget {
  const DayTimeline({super.key, required this.day, required this.items, required this.states});
  final DateTime day;
  final List<ScheduleItem> items;
  final List<ApptState> states;

  static const rowH = 64.0;
  static const labelW = 56.0;

  /// Column of each item so that overlapping ones sit side by side (greedy, items sorted by time).
  static List<int> columns(List<ScheduleItem> list) {
    final ends = <DateTime>[];
    final out = <int>[];
    for (final it in list) {
      var i = ends.indexWhere((e) => !e.isAfter(it.at));
      if (i < 0) {
        ends.add(it.end);
        i = ends.length - 1;
      } else {
        ends[i] = it.end;
      }
      out.add(i);
    }
    return out;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final now = DateTime.now();
    var startH = 9, endH = 21;
    for (final it in items) {
      if (it.at.hour < startH) startH = it.at.hour;
      final e = it.end.day == it.at.day ? it.end.hour + (it.end.minute > 0 ? 1 : 0) : 24;
      if (e > endH) endH = e;
    }
    endH = endH.clamp(startH + 1, 24);
    final cols = columns(items);
    final nCols = cols.isEmpty ? 1 : (cols.reduce((a, b) => a > b ? a : b) + 1).clamp(1, 3);
    final height = (endH - startH) * rowH;
    final isToday = day.year == now.year && day.month == now.month && day.day == now.day;
    final nowTop = ((now.hour * 60 + now.minute) - startH * 60) / 60 * rowH;

    return LayoutBuilder(builder: (context, box) {
      final areaW = box.maxWidth - labelW;
      final colW = areaW / nCols;
      return SizedBox(
        height: height,
        child: Stack(clipBehavior: Clip.none, children: [
          for (var h = startH; h < endH; h++)
            PositionedDirectional(
              start: 0,
              end: 0,
              top: (h - startH) * rowH,
              height: rowH,
              child: InkWell(
                onTap: () => showBookingSheet(context, at: DateTime(day.year, day.month, day.day, h)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: labelW,
                    child: Text(l.time(DateTime(day.year, day.month, day.day, h)), style: TextStyle(fontSize: 11.5, color: c.muted)),
                  ),
                  Expanded(child: Container(decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))))),
                ]),
              ),
            ),
          for (var i = 0; i < items.length; i++) _block(context, ref, items[i], states[i], cols[i].clamp(0, 2), colW, startH),
          if (isToday && nowTop >= 0 && nowTop <= height)
            PositionedDirectional(
              start: labelW - 4,
              end: 0,
              top: nowTop,
              child: IgnorePointer(child: Container(height: 2, color: c.danger)),
            ),
        ]),
      );
    });
  }

  Widget _block(BuildContext context, WidgetRef ref, ScheduleItem it, ApptState st, int col, double colW, int startH) {
    final c = context.c;
    final l = ref.read(l10nProvider);
    final top = ((it.at.hour * 60 + it.at.minute) - startH * 60) / 60 * rowH;
    final h = (it.minutes / 60 * rowH).clamp(34.0, double.infinity);
    final dim = st == ApptState.cancelled || st == ApptState.noShow || st == ApptState.done;
    final border = st == ApptState.late ? c.danger : (it.booking != null ? c.accent : c.lineStrong);
    final name = it.patient?.name ?? '';
    final sub = it.booking != null ? l.t(it.booking!.reason.isEmpty ? 'كشف' : it.booking!.reason) : l.typeLabel(it.followUp!.c.type);
    return PositionedDirectional(
      start: labelW + col * colW,
      top: top,
      width: colW - 4,
      height: h - 2,
      child: Opacity(
        opacity: dim ? .5 : 1,
        child: Material(
          color: it.booking != null ? c.accentSoft : c.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => it.booking != null
                ? showBookingSheet(context, bookingId: it.booking!.id)
                : openCase(context, it.followUp!.c.id, patientId: it.followUp!.c.patientId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: border)),
              child: ClipRect(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  if (h >= 46)
                    Text('${l.time(it.at)} · $sub', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: c.muted)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
