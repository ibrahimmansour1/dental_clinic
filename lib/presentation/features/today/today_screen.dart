import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../domain/logic/appointments.dart';
import '../../../domain/logic/finance.dart';
import '../../../domain/logic/schedule.dart';
import '../../sheets/booking_sheet.dart';
import 'day_timeline.dart';
import '../../../domain/logic/stages.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../widgets/case_widgets.dart';
import '../../widgets/pickers.dart';
import '../../widgets/ui.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});
  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  String? _day;
  String _view = 'list'; // list | time

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final now = DateTime.now();
    final todayKey = ymd(now);
    final sel = _day ?? todayKey;
    final items = scheduleFrom(d);
    final cnt = <String, int>{};
    for (final it in items.where((x) => x.blocks)) {
      cnt.update(ymd(it.at), (v) => v + 1, ifAbsent: () => 1);
    }
    final greet = l.t(now.hour < 12 ? 'صباح الخير يا دكتور' : now.hour < 18 ? 'يوم سعيد يا دكتور' : 'مساء الخير يا دكتور');
    final tcount = cnt[todayKey] ?? 0;
    final totalRem = d.cases.fold(0.0, (s, x) => s + remainingOf(x));
    final ymNow = ym(now);
    var monthPaid = 0.0;
    for (final x in d.cases) {
      for (final s in x.sessions) {
        if (s.date.startsWith(ymNow)) monthPaid += s.paid;
      }
    }
    final active = d.cases.where((x) => !x.isDone && !x.isPlanned).length;
    final sd = parseLocal(sel)!;
    final dl = l.dayLabel(sd, dayDiff(sd));
    final dayItems = items.where((it) => ymd(it.at) == sel).toList();
    final debtors = d.patients.map((p) => (p, patientRemaining(d, p.id))).where((x) => x.$2 > 0).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));

    return AppPage(title: l.t('اليوم'), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.accent, mix(c.accent, Colors.black, 52)]),
          boxShadow: [BoxShadow(color: c.accent.withValues(alpha: .5), blurRadius: 30, spreadRadius: -16, offset: const Offset(0, 14))],
        ),
        child: DefaultTextStyle(
          style: TextStyle(color: c.accentInk, fontFamily: kFont),
          child: Col(gap: 4, children: [
            Text(greet, style: TextStyle(fontSize: 13, color: c.accentInk.withValues(alpha: .85))),
            Text(tcount > 0 ? l.todayCount(tcount) : l.t('مفيش مواعيد النهارده'),
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: c.accentInk, height: 1.35)),
            Text(l.dLong(now), style: TextStyle(fontSize: 13, color: c.accentInk.withValues(alpha: .85))),
          ]),
        ),
      ),
      Tiles([
        TileData(l.t('المتبقي عند المرضى'), l.money(totalRem), kind: TileKind.rem),
        TileData(l.t('اتحصّل الشهر ده'), l.money(monthPaid), kind: TileKind.good),
        TileData(l.t('حالات جارية'), '$active'),
      ]),
      SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          itemCount: 14,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final day = DateTime(now.year, now.month, now.day + i);
            final k = ymd(day);
            final on = k == sel;
            final n = cnt[k] ?? 0;
            return GestureDetector(
              onTap: () => setState(() => _day = k),
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: on ? c.accent : c.surface,
                    border: Border.all(color: on ? c.accent : c.line),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(i == 0 ? l.t('اليوم') : i == 1 ? l.t('بكرة') : l.dWeek(day),
                        maxLines: 1,
                        style: TextStyle(fontSize: 11.5, color: on ? c.accentInk.withValues(alpha: .85) : c.muted)),
                    Text('${day.day}',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.ink)),
                  ]),
                ),
                if (n > 0)
                  PositionedDirectional(
                    top: -7,
                    end: -5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 19),
                      height: 19,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? c.surface : c.accent,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: c.bg, width: 2),
                      ),
                      child: Text('$n',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: on ? c.accent : c.accentInk)),
                    ),
                  ),
              ]),
            );
          },
        ),
      ),
      Text('$dl${dl != l.dLong(sd) ? ' · ${l.dShort(sd)}' : ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Seg<String>(options: [('list', l.t('قائمة')), ('time', l.t('جدول'))], value: _view, onChanged: (v) => setState(() => _view = v)),
        Btn(l.t('+ حجز ميعاد'), small: true, kind: BtnKind.primary, onTap: () => showBookingSheet(context, day: sd)),
      ]),
      if (_view == 'time')
        DayTimeline(day: sd, items: dayItems, states: scheduleStates(dayItems))
      else if (dayItems.isEmpty)
        EmptyBox(l.t('مفيش مواعيد في اليوم ده. اضغط «+ حجز ميعاد» أو حط ميعاد في آخر جلسة.'))
      else
        Builder(builder: (_) {
          final states = scheduleStates(dayItems);
          return Col(gap: 10, children: [
            for (var i = 0; i < dayItems.length; i++)
              dayItems[i].booking != null ? _BookingCard(dayItems[i], states[i]) : _ApptCard(dayItems[i].followUp!, states[i]),
          ]);
        }),
      if (debtors.isNotEmpty)
        AppCard(title: l.t('المتبقي عند المرضى'), children: [
          Col(gap: 10, children: [
            for (final x in debtors.take(5))
              Material(
                color: c.surface2,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => openPatient(context, x.$1.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(children: [
                      Avatar(x.$1.name, size: 36),
                      const SizedBox(width: 10),
                      Expanded(child: Text(x.$1.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                      Pill(l.money(x.$2), kind: PillKind.warn),
                    ]),
                  ),
                ),
              ),
          ]),
        ]),
    ]);
  }
}

class _ApptCard extends ConsumerWidget {
  const _ApptCard(this.it, this.state);
  final Appointment it;
  final ApptState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final si = StageInfo.of(it.c);
    final rem = remainingOf(it.c);
    final p = it.patient;
    final phone = p?.phone ?? '';
    return Container(
      decoration: cardDecoration(c),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          onTap: () => openCase(context, it.c.id, patientId: it.c.patientId),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 60),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12)),
                  child: Text(l.time(it.at),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 14)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Col(gap: 5, children: [
                    Text(p?.name ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    Text(
                      [
                        l.typeLabel(it.c.type),
                        if (it.c.teeth.isNotEmpty) l.teethText(it.c.teeth),
                        if (it.c.clinic.isNotEmpty) it.c.clinic
                      ].join(' · '),
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                    Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      if (state == ApptState.next) Pill(l.t('التالي'), kind: PillKind.ok),
                      if (state == ApptState.late) Pill(l.t('فات ميعاده'), kind: PillKind.warn),
                      if (state == ApptState.done) Pill(l.t('تمت الزيارة'), kind: PillKind.ok),
                      CaseStageBadge(si),
                      if (rem > 0) Pill(l.owesX(l.money(rem)), kind: PillKind.warn),
                      if (p != null && p.impression.tags.isNotEmpty) impressionTags(p, l, max: 1),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        if (state != ApptState.done)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Btn(l.t('ابدأ الزيارة'),
              kind: BtnKind.primary,
              icon: const Icon(Icons.play_arrow_rounded),
              onTap: () => openCase(context, it.c.id, patientId: it.c.patientId, startVisit: true)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            Expanded(
              child: Btn(l.t('تغيير الميعاد'),
                  small: true,
                  icon: const Icon(Icons.calendar_month_outlined),
                  onTap: () => showRescheduleSheet(context, ref, it.c.id, it.session.id)),
            ),
            if (phone.isNotEmpty) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Btn(l.t('اتصال'),
                    small: true,
                    icon: const Icon(Icons.call_outlined),
                    onTap: () => ref.read(contactServiceProvider).call(phone)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Btn(l.t('واتساب'),
                    small: true,
                    color: const Color(0xFF1F9D55),
                    icon: const Icon(Icons.chat_outlined),
                    onTap: () => ref.read(contactServiceProvider).whatsapp(
                        phone,
                        l.isEn
                            ? 'Hello ${p!.name}, a reminder of your dental appointment on ${l.dLong(it.at)} at ${l.time(it.at)}.'
                            : 'أهلًا ${p!.name}، تذكير بميعادك في العيادة يوم ${l.dLong(it.at)} الساعة ${l.time(it.at)}.')),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Reschedule: new date-time, quick +1 day / +2 days / +1 week, or cancel the appointment.
Future<void> showRescheduleSheet(BuildContext context, WidgetRef ref, String caseId, String sessionId) {
  return showAppSheet(context, (ctx) => _RescheduleSheet(caseId: caseId, sessionId: sessionId));
}

class _RescheduleSheet extends ConsumerStatefulWidget {
  const _RescheduleSheet({required this.caseId, required this.sessionId});
  final String caseId, sessionId;
  @override
  ConsumerState<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<_RescheduleSheet> {
  late String _v;

  @override
  void initState() {
    super.initState();
    _v = ref.read(dataProvider).caseById(widget.caseId)!.sessions.firstWhere((s) => s.id == widget.sessionId).next;
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final c = d.caseById(widget.caseId);
    if (c == null) return const SizedBox();
    final s = c.sessions.firstWhere((x) => x.id == widget.sessionId);
    final p = d.patient(c.patientId);
    final cur = parseLocal(s.next);
    void quick(int days) {
      final base = parseLocal(_v);
      if (base != null) setState(() => _v = isoLocal(addDays(base, days)));
    }

    return Col(gap: 14, children: [
      SheetTitle(l.t('تغيير الميعاد')),
      Hint('${p?.name ?? ''} · ${l.typeLabel(c.type)}\n${l.t('الميعاد الحالي')}: ${cur == null ? '—' : dLabelShort(l, cur)}'),
      Field(l.t('ميعاد جديد'), child: DateTimeField(value: _v, clearable: false, onChanged: (v) => setState(() => _v = v))),
      ChipWrap(children: [
        AppChip(l.t('+ يوم'), mini: true, onTap: () => quick(1)),
        AppChip(l.t('+ يومين'), mini: true, onTap: () => quick(2)),
        AppChip(l.t('+ أسبوع'), mini: true, onTap: () => quick(7)),
      ]),
      ActionsRow(children: [
        Btn(l.t('حفظ الميعاد'), kind: BtnKind.primary, onTap: () async {
          if (_v.isEmpty) {
            toast(context, l.t('اختار ميعاد جديد.'));
            return;
          }
          await ref.read(clinicProvider.notifier).setAppointment(widget.caseId, widget.sessionId, _v);
          if (!context.mounted) return;
          Navigator.pop(context);
          toast(context, l.t('اتغيّر الميعاد.'));
        }),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
      Btn(l.t('إلغاء الميعاد'), kind: BtnKind.link, onTap: () async {
        if (await confirmSheet(context, ref, l.t('تلغي الميعاد ده؟'), l.t('الغي الميعاد'))) {
          await ref.read(clinicProvider.notifier).setAppointment(widget.caseId, widget.sessionId, '');
          if (context.mounted) Navigator.pop(context);
        }
      }),
    ]);
  }
}

/// A directly booked appointment (consultation, check-up, new patient...).
class _BookingCard extends ConsumerWidget {
  const _BookingCard(this.it, this.state);
  final ScheduleItem it;
  final ApptState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final b = it.booking!;
    final p = it.patient;
    final phone = p?.phone ?? '';
    final dim = state == ApptState.cancelled || state == ApptState.noShow;
    final pill = switch (state) {
      ApptState.next => Pill(l.t('التالي'), kind: PillKind.ok),
      ApptState.late => Pill(l.t('فات ميعاده'), kind: PillKind.warn),
      ApptState.done => Pill(l.t('تمت الزيارة'), kind: PillKind.ok),
      ApptState.noShow => Pill(l.t('ما حضرش'), kind: PillKind.warn),
      ApptState.cancelled => Pill(l.t('اتلغى'), kind: PillKind.neutral),
      _ => null,
    };
    return Opacity(
      opacity: dim ? .6 : 1,
      child: Container(
        decoration: cardDecoration(c),
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            onTap: () => showBookingSheet(context, bookingId: b.id),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    constraints: const BoxConstraints(minWidth: 60),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(l.time(it.at),
                        textAlign: TextAlign.center, style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 14)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Col(gap: 5, children: [
                      Text(p?.name ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Text([l.t(b.reason.isEmpty ? 'كشف' : b.reason), l.minsChip('${b.minutes}'), if (b.note.isNotEmpty) b.note].join(' · '),
                          style: TextStyle(fontSize: 13, color: c.muted)),
                      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        ?pill,
                        if (p != null && noShowCount(ref.watch(dataProvider), p.id) > 0)
                          Pill(l.t('غياب سابق'), kind: PillKind.warn),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              if (p != null)
                Expanded(
                  child: Btn(l.t('فتح المريض'),
                      small: true,
                      kind: b.isScheduled ? BtnKind.primary : BtnKind.normal,
                      icon: const Icon(Icons.person_outline),
                      onTap: () => openPatient(context, p.id)),
                ),
              if (phone.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Btn(l.t('اتصال'),
                      small: true, icon: const Icon(Icons.call_outlined), onTap: () => ref.read(contactServiceProvider).call(phone)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Btn(l.t('واتساب'),
                      small: true,
                      color: const Color(0xFF1F9D55),
                      icon: const Icon(Icons.chat_outlined),
                      onTap: () => ref.read(contactServiceProvider).whatsapp(
                          phone,
                          l.isEn
                              ? 'Hello ${p!.name}, a reminder of your dental appointment on ${l.dLong(it.at)} at ${l.time(it.at)}.'
                              : 'أهلًا ${p!.name}، تذكير بميعادك في العيادة يوم ${l.dLong(it.at)} الساعة ${l.time(it.at)}.')),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
