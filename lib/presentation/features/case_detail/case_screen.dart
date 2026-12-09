import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/clinical.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../domain/entities/dental_case.dart';
import '../../../domain/logic/finance.dart';
import '../../../domain/logic/photo_holder.dart';
import '../../../domain/logic/stages.dart';
import '../../providers/providers.dart';
import '../../sheets/session_sheets.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../widgets/case_widgets.dart';
import '../../widgets/photos.dart';
import '../../widgets/ui.dart';
import '../report/report_screen.dart';

/// Runs [run] once, right after the first frame (used to open the visit sheet on arrival).
class _OnOpen extends StatefulWidget {
  const _OnOpen(this.run);
  final VoidCallback run;
  @override
  State<_OnOpen> createState() => _OnOpenState();
}

class _OnOpenState extends State<_OnOpen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.run();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class CaseScreen extends ConsumerWidget {
  const CaseScreen({super.key, required this.caseId, this.startVisit = false});
  final String caseId;

  /// Opened from "Start visit": the session sheet pops up straight away.
  final bool startVisit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final c = d.caseById(caseId);
    if (c == null) return AppPage(title: l.t('الحالات'), children: [EmptyBox(l.t('الحالة مش موجودة.'))]);
    final si = StageInfo.of(c);
    return AppPage(title: l.typeLabel(c.type), children: [
      if (startVisit) _OnOpen(() => showSessionSheet(context, c.id)),
      _Hero(c, si),
      if (si.n > 0)
        AppCard(title: l.t('مراحل الحالة'), children: [
          _Stepper(si),
          Hint(l.t('المراحل بتتحدد من الجلسات: في كل جلسة بتختار اللي اتعمل فيها.')),
        ]),
      _Payment(c),
      if (d.feature('canals') && c.type == CaseTypes.rct && c.teeth.isNotEmpty) _Canals(c),
      _Sessions(c),
      if (d.feature('xray')) _XRays(c),
      if (d.feature('photos')) _Photos(c),
      if (d.feature('events')) _Events(c),
      if (d.feature('portfolio')) _Finals(c),
      AppCard(title: l.t('ملاحظات الحالة'), children: [
        AppInput(
          key: ValueKey('notes-${c.id}'),
          value: c.notes,
          syncValue: false,
          maxLines: null,
          minLines: 3,
          hint: l.t('أي ملاحظات عن السن أو الحالة...'),
          onChanged: (v) => _update(ref, (x) => x.copyWith(notes: v)),
        ),
      ]),
      if (d.statsOn) _Costs(c),
      Btn(l.t('حذف الحالة'), kind: BtnKind.link, onTap: () async {
        if (await confirmSheet(context, ref, l.t('تحذف الحالة بكل جلساتها وصورها ووثائقها؟ مش هتقدر ترجّعها.'), l.t('احذف الحالة'))) {
          if (context.mounted) Navigator.of(context).pop();
          await ref.read(clinicProvider.notifier).deleteCase(c.id);
        }
      }),
    ]);
  }

  void _update(WidgetRef ref, DentalCase Function(DentalCase) f) {
    final c = ref.read(dataProvider).caseById(caseId);
    if (c != null) ref.read(clinicProvider.notifier).saveCase(f(c));
  }
}

class _Hero extends ConsumerWidget {
  const _Hero(this.c, this.si);
  final DentalCase c;
  final StageInfo si;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final p = d.patient(c.patientId);
    final ncan = c.type == CaseTypes.rct ? c.teeth.fold(0, (s, t) => s + (c.canals[t]?.length ?? 0)) : 0;
    return AppCard(topColor: col.stage(si.color), children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Col(gap: 2, children: [
            Text(l.typeLabel(c.type), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Hint(l.teethText(c.teeth)),
          ]),
        ),
        Seg<String>(
          options: [
            if (c.isPlanned) (CaseStatus.planned, l.t('في الخطة')),
            (CaseStatus.active, l.t('جارية')),
            (CaseStatus.done, l.t('منتهية')),
          ],
          value: c.status,
          onChanged: (v) async {
            final st = await ref.read(clinicProvider.notifier).setCaseStatus(c.id, v);
            if (st != null && context.mounted) toast(context, l.chartUpdated(l.statusLabel(st)));
          },
        ),
      ]),
      Row(children: [
        Flexible(child: CaseStageBadge(si)),
        const Spacer(),
        if (si.n > 0) Hint(l.stagesOf(si.count, si.need)),
      ]),
      CaseRail(si),
      Tiles([
        TileData(l.t('الجلسات'), '${c.sessions.length}'),
        if (d.feature('mins')) TileData(l.t('الوقت'), l.mins(minutesOf(c))),
        c.type == CaseTypes.rct ? TileData(l.t('القنوات'), '$ncan') : TileData(l.t('الصور'), '${c.photos.length}'),
      ]),
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (p != null)
          GestureDetector(
            onTap: () => openPatientFromCase(context, p.id),
            child: Text(p.name, style: TextStyle(color: col.accent, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        if (c.clinic.isNotEmpty) Hint(' · ${c.clinic}'),
      ]),
      if (d.feature('report'))
        Btn(l.t('معاينة وتصدير PDF'),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onTap: () => pushPage(context, ReportScreen(caseId: c.id))),
    ]);
  }
}

class _Stepper extends ConsumerWidget {
  const _Stepper(this.si);
  final StageInfo si;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    return Column(children: [
      for (var i = 0; i < si.n; i++)
        Builder(builder: (_) {
          final x = si.steps[i];
          final did = si.done[x.id];
          final skip = did == null && x.optional && si.finished;
          final color = c.stepColor(i, si.n);
          final last = i == si.n - 1;
          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 24,
                child: Column(children: [
                  const SizedBox(height: 9),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: did != null ? color : c.surface,
                      border: Border.all(color: did != null ? color : c.lineStrong, width: 2),
                    ),
                    child: did != null ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                  ),
                  if (!last)
                    Expanded(child: Container(width: 2, color: did != null ? color : c.line)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(children: [
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(
                          text: l.stepLabel(x),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: did != null ? FontWeight.w600 : skip ? FontWeight.w400 : FontWeight.w500,
                            color: did != null ? c.ink : c.muted,
                            decoration: skip ? TextDecoration.lineThrough : null,
                            decorationColor: c.lineStrong,
                          ),
                        ),
                        if (x.optional)
                          TextSpan(text: '  ${l.t('اختياري')}', style: TextStyle(fontSize: 11.5, color: c.muted)),
                      ])),
                    ),
                    if (did != null) Text(l.sessionN(did), style: TextStyle(fontSize: 12, color: c.muted)),
                    if (skip) Text(l.t('تم التخطي'), style: TextStyle(fontSize: 12, color: c.muted)),
                  ]),
                ),
              ),
            ]),
          );
        }),
    ]);
  }
}

class _Payment extends ConsumerWidget {
  const _Payment(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    final paid = paidOf(c);
    final rem = c.total - paid;
    return AppCard(title: l.t('المبلغ'), children: [
      Field(l.t('الاتفاق الكلي (ج.م)'),
          child: AppInput(
            key: ValueKey('total-${c.id}'),
            value: numText(c.total),
            syncValue: false,
            number: true,
            decimal: true,
            hint: '0',
            onChanged: (v) => ref.read(clinicProvider.notifier).saveCase(
                ref.read(dataProvider).caseById(c.id)!.copyWith(total: parseNum(v) ?? 0)),
          )),
      MoneyBar(c.total > 0 ? paid / c.total : 0),
      _FinRow(l.t('المدفوع'), l.money(paid)),
      _FinRow(l.t(rem < 0 ? 'مدفوع زيادة' : 'المتبقي'), l.money(rem.abs()), color: rem > 0 ? col.warn : col.ok),
    ]);
  }
}

class _FinRow extends StatelessWidget {
  const _FinRow(this.label, this.value, {this.color});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
      ]);
}

class _Canals extends ConsumerWidget {
  const _Canals(this.c);
  final DentalCase c;

  void _set(WidgetRef ref, String tooth, List<Canal> Function(List<Canal>) f) {
    final cur = ref.read(dataProvider).caseById(c.id)!;
    ref.read(clinicProvider.notifier).saveCase(cur.copyWith(canals: {...cur.canals, tooth: f([...?cur.canals[tooth]])}));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final names = d.list(ListKeys.canalNames);
    final notes = d.list(ListKeys.canalNotes);
    final total = c.teeth.fold(0, (s, t) => s + (c.canals[t]?.length ?? 0));
    return AppCard(title: '${l.t('القنوات وأطوالها')} · ${l.canalsTotal(total)}', children: [
      for (final t in c.teeth)
        Col(gap: 10, children: [
          Text('${l.toothName(t)} · ${l.canalsN(c.canals[t]?.length ?? 0)}',
              style: TextStyle(fontSize: 14, color: col.accent, fontWeight: FontWeight.w700)),
          for (var i = 0; i < (c.canals[t]?.length ?? 0); i++)
            _CanalRow(
              key: ValueKey('canal-${c.id}-$t-$i-${c.canals[t]!.length}'),
              canal: c.canals[t]![i],
              notes: notes,
              onChanged: (x) => _set(ref, t, (a) => a..[i] = x),
              onDelete: () => _set(ref, t, (a) => a..removeAt(i)),
            ),
          ChipWrap(children: [
            for (final n in names) AppChip('+ ${l.med(n)}', add: true, onTap: () => _set(ref, t, (a) => a..add(Canal(name: n)))),
          ]),
        ]),
    ]);
  }
}

class _Sessions extends ConsumerWidget {
  const _Sessions(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final list = sortedSessions(c);
    final st = stepsOf(c.type);
    return AppCard(
      title: l.t('الجلسات'),
      action: Btn(l.t('+ جلسة'), small: true, kind: BtnKind.primary, onTap: () => showSessionSheet(context, c.id)),
      children: [
        if (list.isEmpty) EmptyBox(l.t('لسه مفيش جلسات. سجّل الجلسة الأولى.')),
        for (var i = 0; i < list.length; i++)
          Builder(builder: (_) {
            final s = list[i];
            final n = parseLocal(s.next);
            final dt = parseLocal(s.date);
            return Material(
              color: col.surface2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: col.line)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => showSessionSheet(context, c.id, sessionId: s.id),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Col(gap: 8, children: [
                    Row(children: [
                      Expanded(
                        child: Text('${l.sessionN(i + 1)} · ${dt == null ? '' : l.dShort(dt)}',
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      ),
                      s.paid > 0 ? Pill(l.paidX(l.money(s.paid)), kind: PillKind.ok) : Pill(l.t('لم يدفع')),
                    ]),
                    if (s.steps.isNotEmpty)
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final id in s.steps)
                          if (st.indexWhere((x) => x.id == id) >= 0)
                            StageBadge(
                                color: col.stepColor(st.indexWhere((x) => x.id == id), st.length),
                                label: l.stepLabel(st.firstWhere((x) => x.id == id))),
                      ]),
                    if (s.notes.isNotEmpty) Text(s.notes, style: const TextStyle(fontSize: 14)),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      if (d.statsOn && s.materialsTotal > 0) Pill(l.materialsX(l.mny(s.materialsTotal))),
                      if (s.minutes > 0) Pill(l.timeX(l.mins(s.minutes))),
                      if (s.assistant.isNotEmpty) Pill(l.assistantX(s.assistant)),
                      if (n != null) Pill(l.nextApptX(dLabelShort(l, n)), kind: PillKind.acc),
                    ]),
                  ]),
                ),
              ),
            );
          }),
      ],
    );
  }
}

Widget _stageGroup(BuildContext context, WidgetRef ref, L10n l, PhotoHolder h, String stage, String addLabel) {
  final list = h.read(ref.read(dataProvider)).where((x) => x.stage == stage).toList();
  return Col(gap: 8, children: [
    Row(children: [
      Expanded(child: Text(l.stageLabel(stage), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
      if (list.isNotEmpty) Text(l.photosN(list.length), style: TextStyle(fontSize: 14, color: context.c.muted)),
    ]),
    PhotoGrid(
      photos: list,
      addLabel: addLabel,
      onAdd: () => addPhotosFlow(context, ref, h, stage),
      onOpen: (x) => PhotoViewer.openHolder(context, ref, h, x, l.stageLabel(stage)),
    ),
  ]);
}

class _XRays extends ConsumerWidget {
  const _XRays(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final h = CasePhotos(c.id);
    return AppCard(title: l.t('الأشعة'), children: [
      Hint(l.t('تقدر تضيف أكتر من أشعة في كل مرحلة (فايل أول، تاني، تالت...). اضغط على الصورة وهتلاقي مكان لملاحظة عليها.')),
      for (final st in Stages.xraysFor(c.type)) _stageGroup(context, ref, l, h, st, l.t('إضافة أشعة')),
    ]);
  }
}

class _Photos extends ConsumerWidget {
  const _Photos(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final h = CasePhotos(c.id);
    final b = c.photos.where((x) => x.stage == Stages.before).firstOrNull;
    final a = c.photos.where((x) => x.stage == Stages.after).firstOrNull;
    final known = {...Stages.xrRct, ...Stages.xrOther, ...Stages.photos};
    final extra = c.photos.map((x) => x.stage).where((s) => !known.contains(s)).toSet();
    Widget fig(String id, String cap) => Col(gap: 4, children: [
          AspectRatio(aspectRatio: 1, child: ClipRRect(borderRadius: BorderRadius.circular(12), child: MediaImage(id))),
          Text(cap, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ]);
    return AppCard(title: l.t('صور الحالة (قبل وبعد)'), children: [
      if (b != null && a != null)
        Row(children: [Expanded(child: fig(b.id, l.t('قبل'))), const SizedBox(width: 8), Expanded(child: fig(a.id, l.t('بعد')))]),
      for (final st in Stages.photos) _stageGroup(context, ref, l, h, st, l.t('إضافة صورة')),
      for (final st in extra) _stageGroup(context, ref, l, h, st, l.t('إضافة')),
    ]);
  }
}

class _Events extends ConsumerWidget {
  const _Events(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    return AppCard(
      title: l.t('مضاعفات وملاحظات خاصة'),
      action: Btn(l.t('+ إضافة'), small: true, onTap: () => showEventSheet(context, c.id)),
      children: [
        Hint(l.t('فايل مكسور، ليدج، باي باس، وول بيلد أب أو أي مشكلة ظهرت. سجّل التفاصيل وصورة قبل وبعد.')),
        for (final e in c.events)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: col.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: col.line)),
            child: Col(gap: 8, children: [
              Row(children: [
                Tag(l.med(e.type), kind: TagKind.neg),
                if (e.outcome.isNotEmpty) ...[const SizedBox(width: 8), Pill(l.med(e.outcome), kind: PillKind.acc)],
                const Spacer(),
                GestureDetector(
                  onTap: () => showEventSheet(context, c.id, eventId: e.id),
                  child: Text(l.t('تعديل'), style: TextStyle(color: col.accent, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ]),
              if (e.tooth.isNotEmpty || e.canal.isNotEmpty)
                Hint([if (e.tooth.isNotEmpty) l.toothShort(e.tooth), if (e.canal.isNotEmpty) l.canalX(l.med(e.canal))].join(' · ')),
              if (e.detail.isNotEmpty)
                Text.rich(TextSpan(children: [
                  TextSpan(text: '${l.t('التفاصيل:')} ', style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: e.detail),
                ]), style: const TextStyle(fontSize: 14)),
              if (e.handling.isNotEmpty)
                Text.rich(TextSpan(children: [
                  TextSpan(text: '${l.t('إزاي اتعاملنا معاها:')} ', style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: e.handling),
                ]), style: const TextStyle(fontSize: 14)),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final after in [false, true]) ...[
                  if (after) const SizedBox(width: 10),
                  Expanded(
                    child: Field(
                      l.t(after ? 'بعد' : 'قبل'),
                      child: Builder(builder: (_) {
                        final h = EventPhotos(c.id, e.id, after: after);
                        return PhotoGrid(
                          photos: after ? e.after : e.before,
                          columns: 2,
                          addLabel: l.t(after ? 'صورة بعد' : 'صورة قبل'),
                          onAdd: () => addPhotosFlow(context, ref, h, after ? Stages.evAfter : Stages.evBefore),
                          onOpen: (x) => PhotoViewer.openHolder(context, ref, h, x, l.t(after ? 'بعد' : 'قبل')),
                        );
                      }),
                    ),
                  ),
                ],
              ]),
            ]),
          ),
      ],
    );
  }
}

class _Finals extends ConsumerWidget {
  const _Finals(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final h = CaseFinals(c.id);
    return AppCard(title: l.t('الصور الختامية (للبورتفوليو)'), children: [
      Hint(l.t('صورة أو اتنين للنتيجة النهائية بعد ما الإجراء يخلص. هي اللي بتظهر في البورتفوليو.')),
      PhotoGrid(
        photos: c.finals,
        columns: 2,
        addLabel: l.t('إضافة صورة ختامية'),
        onAdd: c.finals.length < kMaxFinalPhotos
            ? () => addPhotosFlow(context, ref, h, Stages.finalPhoto, max: kMaxFinalPhotos)
            : null,
        onOpen: (x) => PhotoViewer.openHolder(context, ref, h, x, l.stageLabel(Stages.finalPhoto)),
      ),
      SwitchRow(l.t('ضمن البورتفوليو'),
          value: d.portfolio.has(c.id), onChanged: (_) => ref.read(clinicProvider.notifier).togglePortfolioCase(c.id)),
    ]);
  }
}

class _Costs extends ConsumerWidget {
  const _Costs(this.c);
  final DentalCase c;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final ctl = ref.read(clinicProvider.notifier);
    DentalCase cur() => ref.read(dataProvider).caseById(c.id)!;
    final ss = sortedSessions(c);
    final dsh = d.settings.shares[c.clinic] ?? 100;
    final pr = caseProfit(c, d.settings);
    return AppCard(title: l.t('التكاليف والربح (ليك بس)'), children: [
      Field(l.t('الخامات حسب الجلسة'),
          child: Col(gap: 8, children: [
            if (!ss.any((x) => x.materials.isNotEmpty))
              Hint(l.t('مفيش خامات مسجلة لسه. افتح أي جلسة وضيف الخامات اللي استخدمتها.')),
            for (var k = 0; k < ss.length; k++)
              if (ss[k].materials.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                      color: col.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: col.line)),
                  child: Row(children: [
                    Expanded(
                        child: Text('${l.sessionN(k + 1)} · ${ss[k].materials.map((z) => z.name).join(l.isAr ? '، ' : ', ')}',
                            style: const TextStyle(fontSize: 14))),
                    Text(l.mny(ss[k].materialsTotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
            Hint(l.t('الخامات بتتسجل في كل جلسة من شاشة الجلسة.')),
          ])),
      if (CaseTypes.isProsthesis(c.type))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Field(l.t('اسم المعمل'),
                child: AppInput(
                  key: ValueKey('labn-${c.id}'),
                  value: c.lab?.name ?? '',
                  syncValue: false,
                  hint: l.t('اسم المعمل'),
                  onChanged: (v) {
                    final x = cur();
                    final lab = x.lab;
                    ctl.saveCase(x.copyWith(lab: () => LabFee(name: v, amount: lab?.amount ?? 0, date: lab?.date ?? '')));
                  },
                )),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Field(l.t('حساب المعمل (ج.م)'),
                child: AppInput(
                  key: ValueKey('laba-${c.id}'),
                  value: numText(c.lab?.amount),
                  syncValue: false,
                  number: true,
                  decimal: true,
                  hint: '0',
                  onChanged: (v) {
                    final x = cur();
                    final lab = x.lab;
                    ctl.saveCase(x.copyWith(
                        lab: () => LabFee(
                            name: lab?.name ?? '',
                            amount: parseNum(v) ?? 0,
                            date: (lab?.date ?? '').isEmpty ? ymd(DateTime.now()) : lab!.date)));
                  },
                )),
          ),
        ]),
      Field(l.t('المريض ده جه من إعلان؟'),
          child: ChipWrap(children: [
            AppChip(l.t('من غير إعلان'), on: c.source.isEmpty, onTap: () => ctl.saveCase(cur().copyWith(source: ''))),
            for (final a in d.campaigns) AppChip(a.name, on: c.source == a.id, onTap: () => ctl.saveCase(cur().copyWith(source: a.id))),
            AppChip(l.t('+ إعلان جديد'), add: true, onTap: () => showCampaignSheet(context, linkCaseId: c.id)),
          ])),
      Field(l.t('نسبتي من الحالة (%)'),
          child: AppInput(
            key: ValueKey('share-${c.id}'),
            value: numText(c.share),
            syncValue: false,
            number: true,
            decimal: true,
            hint: numText(dsh),
            onChanged: (v) {
              final n = parseNum(v);
              ctl.saveCase(cur().copyWith(share: () => n?.clamp(0, 100).toDouble()));
            },
          )),
      Hint(l.shareHint('${numText(dsh).isEmpty ? '0' : numText(dsh)}%')),
      Col(gap: 0, children: [
        QRow(l.t('المحصّل من المريض'), l.mny(pr.gross)),
        QRow(l.myShareX('${numText(pr.share).isEmpty ? '0' : numText(pr.share)}%'), l.mny(pr.mine)),
        QRow(l.t('الخامات'), l.neg(pr.materials), negative: true),
        if (pr.lab > 0) QRow(l.t('المعمل'), l.neg(pr.lab), negative: true),
        QRow(l.t('صافي ربح الحالة'), l.mny(pr.net), total: true, negative: pr.net < 0),
      ]),
      Hint(l.t('تكلفة الإعلان بتتحسب على مستوى الإعلان في شاشة الإحصائيات، مش على الحالة.')),
    ]);
  }
}

class _CanalRow extends ConsumerStatefulWidget {
  const _CanalRow({super.key, required this.canal, required this.notes, required this.onChanged, required this.onDelete});
  final Canal canal;
  final List<String> notes;
  final ValueChanged<Canal> onChanged;
  final VoidCallback onDelete;
  @override
  ConsumerState<_CanalRow> createState() => _CanalRowState();
}

class _CanalRowState extends ConsumerState<_CanalRow> {
  late final L10n _l = ref.read(l10nProvider);
  late final _name = TextEditingController(text: _l.med(widget.canal.name));
  late final _len = TextEditingController(text: widget.canal.length);
  late final _note = TextEditingController(text: _l.med(widget.canal.note));
  late String _rawName = widget.canal.name;
  late String _rawNote = widget.canal.note;

  void _emit() => widget.onChanged(Canal(name: _rawName, length: _len.text.trim(), note: _rawNote));

  @override
  void dispose() {
    _name.dispose();
    _len.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = context.c;
    final l = ref.watch(l10nProvider);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: col.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: col.line)),
      child: Col(gap: 8, children: [
        Row(children: [
          Expanded(
            child: AppInput(
              controller: _name,
              hint: l.t('اسم القناة'),
              onChanged: (v) {
                _rawName = v;
                _emit();
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 76,
            child: AppInput(
              controller: _len,
              number: true,
              decimal: true,
              textAlign: TextAlign.center,
              hint: l.t('الطول'),
              onChanged: (_) => _emit(),
            ),
          ),
          const SizedBox(width: 4),
          Text(l.t('مم'), style: TextStyle(fontSize: 12, color: col.muted)),
          IconButton(tooltip: l.t('حذف القناة'), onPressed: widget.onDelete, icon: Icon(Icons.close, color: col.danger)),
        ]),
        AppInput(
          controller: _note,
          hint: l.t('ملاحظة على القناة (ضيقة، متكلسة...)'),
          onChanged: (v) {
            _rawNote = v;
            _emit();
          },
        ),
        ChipWrap(children: [
          for (final n in widget.notes)
            AppChip(l.med(n), mini: true, onTap: () {
              _rawNote = _rawNote.trim().isEmpty ? n : '${_rawNote.trim()}، $n';
              _note.text = l.med(_rawNote);
              _emit();
            }),
        ]),
      ]),
    );
  }
}
