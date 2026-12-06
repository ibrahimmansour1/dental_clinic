import '../../core/constants/clinical.dart';
import '../entities/dental_case.dart';

/// Colour of a stage, as an abstract token resolved by the theme.
/// [palette] 0..7 = stage palette index; otherwise a neutral/accent token.
class StageColor {
  final int palette; // -1 = none
  final bool neutral; // "not started" (line-strong)
  final bool accent; // types without stages
  const StageColor.palette(this.palette) : neutral = false, accent = false;
  const StageColor.neutral() : palette = -1, neutral = true, accent = false;
  const StageColor.accent() : palette = -1, neutral = false, accent = true;
}

/// Palette index `round(i*7/(n-1))`, last stage = 7 (green).
int stepColorIndex(int i, int n) => n <= 1 ? 7 : (i * 7 / (n - 1)).round();

List<Session> sortedSessions(DentalCase c) {
  final l = [...c.sessions];
  l.sort((a, b) => a.date.compareTo(b.date));
  return l;
}

/// step id -> 1-based number of the (date-sorted) session that recorded it first.
Map<String, int> doneMap(DentalCase c, {String? exceptSessionId}) {
  final m = <String, int>{};
  final ss = sortedSessions(c);
  for (var i = 0; i < ss.length; i++) {
    if (ss[i].id == exceptSessionId) continue;
    for (final id in ss[i].steps) {
      m.putIfAbsent(id, () => i + 1);
    }
  }
  return m;
}

class StageInfo {
  final List<StepDef> steps;
  final Map<String, int> done;
  final int last; // index of last done step, -1 none
  final int count; // steps done
  final int need; // required + optional actually done
  final bool finished;
  final StageColor color;

  /// Label: either a fixed key ('مكتملة' / 'لم تبدأ' / 'جارية') or the last done step.
  final String? labelKey;
  final StepDef? lastStep;

  const StageInfo({
    required this.steps,
    required this.done,
    required this.last,
    required this.count,
    required this.need,
    required this.finished,
    required this.color,
    this.labelKey,
    this.lastStep,
  });

  int get n => steps.length;

  factory StageInfo.of(DentalCase c) {
    final st = stepsOf(c.type);
    final d = doneMap(c);
    var last = -1, cnt = 0, need = 0;
    for (var i = 0; i < st.length; i++) {
      final isDone = d.containsKey(st[i].id);
      if (isDone) {
        last = i;
        cnt++;
      }
      if (!st[i].optional || isDone) need++;
    }
    final finished = c.isDone || (st.isNotEmpty && d.containsKey(st.last.id));
    if (finished) {
      return StageInfo(steps: st, done: d, last: last, count: cnt, need: need, finished: true,
          color: const StageColor.palette(7), labelKey: 'مكتملة');
    }
    if (last >= 0) {
      return StageInfo(steps: st, done: d, last: last, count: cnt, need: need, finished: false,
          color: StageColor.palette(stepColorIndex(last, st.length)), lastStep: st[last]);
    }
    if (st.isNotEmpty) {
      return StageInfo(steps: st, done: d, last: last, count: cnt, need: need, finished: false,
          color: const StageColor.neutral(), labelKey: 'لم تبدأ');
    }
    return StageInfo(steps: st, done: d, last: last, count: cnt, need: need, finished: false,
        color: const StageColor.accent(), labelKey: 'جارية');
  }
}
