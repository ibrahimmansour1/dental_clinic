import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../domain/logic/finance.dart';
import '../../providers/providers.dart';
import '../../sheets/session_sheets.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../widgets/case_widgets.dart';
import '../../widgets/ui.dart';

/// Breakdown rows: collected, my share, materials, lab, (ads), net.
List<Widget> sumRows(L10n l, FinanceSummary r, double ads) {
  final net = r.net - ads;
  return [
    QRow(l.t('المحصّل من المرضى'), l.mny(r.gross)),
    QRow(l.t('نصيبي من المحصّل'), l.mny(r.mine)),
    QRow(l.t('الخامات والمستلزمات'), l.neg(r.materials), negative: true),
    QRow(l.t('حساب المعمل'), l.neg(r.lab), negative: true),
    QRow(l.t('تكلفة الإعلانات'), l.neg(ads), negative: true),
    QRow(l.t('صافي الربح'), l.mny(net), total: true, negative: net < 0),
  ];
}

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});
  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  bool _all = false;
  String _ym = ym(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final s = d.settings;
    final period = _all ? 'all' : _ym;
    final r = calcFinance(d.cases, period, s);
    final ads = adSpend(d.campaigns, period);
    final net = r.net - ads;

    final months = [
      for (var i = 5; i >= 0; i--)
        () {
          final m = shiftYm(ym(DateTime.now()), -i);
          return (m, calcFinance(d.cases, m, s).net - adSpend(d.campaigns, m));
        }()
    ];
    final mx = months.fold(1.0, (a, x) => x.$2.abs() > a ? x.$2.abs() : a);

    return AppPage(title: l.t('الإحصائيات'), children: [
      AppCard(children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Seg<bool>(
            options: [(false, l.t('شهري')), (true, l.t('الإجمالي'))],
            value: _all,
            onChanged: (v) => setState(() => _all = v),
          ),
        ),
        if (!_all)
          Row(children: [
            RoundIconButton(
                icon: Icons.chevron_left,
                tooltip: l.t('الشهر السابق'),
                onTap: () => setState(() => _ym = shiftYm(_ym, -1))),
            Expanded(
                child: Text(l.monthYear(ymToDate(_ym)),
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            RoundIconButton(
                icon: Icons.chevron_right,
                tooltip: l.t('الشهر التالي'),
                onTap: () => setState(() => _ym = shiftYm(_ym, 1))),
          ]),
        Tiles([
          TileData(l.t('المحصّل'), l.mny(r.gross)),
          TileData(l.t('نصيبي'), l.mny(r.mine)),
          TileData(l.t('صافي الربح'), l.mny(net), kind: net < 0 ? TileKind.neg : TileKind.good, big: true),
        ]),
      ]),
      AppCard(title: l.t('تفاصيل الحساب'), gap: 0, children: sumRows(l, r, ads)),
      AppCard(title: l.t('إحصائيات كل عيادة'), children: [
        for (final name in s.clinics)
          Builder(builder: (_) {
            final cs = d.cases.where((x) => x.clinic == name).toList();
            final x = calcFinance(cs, period, s);
            final tc = typeCounts(cs, period);
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: c.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
              child: Col(gap: 6, children: [
                Row(children: [
                  Expanded(child: Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                  Pill(l.mny(x.net), kind: x.net < 0 ? PillKind.warn : PillKind.ok),
                ]),
                if (tc.isEmpty)
                  Hint(l.t('مفيش شغل في الفترة دي.'))
                else
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final e in tc.entries) Pill('${l.typeLabel(e.key)} × ${e.value}', kind: PillKind.acc),
                  ]),
                QRow(l.t('المحصّل'), l.mny(x.gross)),
                QRow(l.t('نصيبي'), l.mny(x.mine)),
                QRow(l.t('خامات ومعمل'), l.neg(x.materials + x.lab), negative: true),
              ]),
            );
          }),
        Hint(l.t('صافي العيادات قبل خصم تكلفة الإعلانات.')),
      ]),
      AppCard(title: l.t('صافي الربح الشهري (آخر 6 شهور)'), children: [
        for (final m in months)
          Row(children: [
            SizedBox(width: 70, child: Text(l.monthShort(ymToDate(m.$1)), style: const TextStyle(fontSize: 13))),
            Expanded(
              child: Container(
                height: 10,
                decoration: BoxDecoration(color: c.surface2, borderRadius: BorderRadius.circular(99)),
                clipBehavior: Clip.antiAlias,
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: (m.$2.abs() / mx).clamp(.02, 1),
                  child: DecoratedBox(
                      decoration:
                          BoxDecoration(color: m.$2 < 0 ? c.danger : c.accent, borderRadius: BorderRadius.circular(99))),
                ),
              ),
            ),
            SizedBox(
              width: 96,
              child: Text(l.mny(m.$2),
                  textAlign: TextAlign.end, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ]),
      ]),
      AppCard(title: l.t('الإعلانات'), children: [
        if (d.campaigns.isEmpty) Hint(l.t('مفيش إعلانات لسه. سجّل إعلان وبعدين اربط كل حالة بالإعلان اللي جابها.')),
        for (final a in d.campaigns)
          Builder(builder: (_) {
            final cs = d.cases.where((x) => x.source == a.id).toList();
            final n = calcFinance(cs, 'all', s).net - a.spend;
            return Material(
              color: c.surface2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.line)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => pushPage(context, CampaignScreen(campaignId: a.id)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Col(gap: 6, children: [
                    Row(children: [
                      Expanded(child: Text(a.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                      Pill(l.mny(n), kind: n < 0 ? PillKind.warn : PillKind.ok),
                    ]),
                    Hint(l.casesAdCost(cs.length, l.mny(a.spend))),
                  ]),
                ),
              ),
            );
          }),
        Hint(l.casesWithoutAd(d.cases.where((x) => x.source.isEmpty).length)),
        Btn(l.t('+ إعلان جديد'), onTap: () => showCampaignSheet(context)),
      ]),
    ]);
  }
}

class CampaignScreen extends ConsumerWidget {
  const CampaignScreen({super.key, required this.campaignId});
  final String campaignId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final a = d.campaign(campaignId);
    if (a == null) return AppPage(title: l.t('الإعلانات'), children: [EmptyBox(l.s('الإعلان مش موجود.', 'Ad not found.'))]);
    final cs = d.cases.where((x) => x.source == a.id).toList();
    final r = calcFinance(cs, 'all', d.settings);
    final net = r.net - a.spend;
    final pc = cs.map((x) => x.patientId).toSet().length;
    final dt = parseLocal(a.date);
    return AppPage(title: a.name, children: [
      AppCard(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Col(gap: 2, children: [
              Text(a.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              Hint([if (dt != null) '${l.dShort(dt)} ${dt.year}', if (a.note.isNotEmpty) a.note].join(' · ')),
            ]),
          ),
          Btn(l.t('تعديل'), small: true, onTap: () async {
            final r = await showCampaignSheet(context, campaignId: a.id);
            if (r == 'deleted' && context.mounted) Navigator.of(context).pop();
          }),
        ]),
        Tiles([
          TileData(l.t('تكلفة الإعلان'), l.mny(a.spend)),
          TileData(l.t('الحالات'), '${cs.length}'),
          TileData(l.t('صافي بعد الإعلان'), l.mny(net), kind: net < 0 ? TileKind.neg : TileKind.good, big: true),
        ]),
        Hint(l.adPatients(pc, cs.isEmpty ? null : l.mny(a.spend / cs.length))),
      ]),
      AppCard(title: l.t('حساب الإعلان'), gap: 0, children: sumRows(l, r, a.spend)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SecHeader(title: l.t('الحالات اللي جت من الإعلان')),
      ),
      if (cs.isEmpty)
        EmptyBox(l.t('مفيش حالات مربوطة بالإعلان ده. افتح أي حالة واختار الإعلان من آخر الصفحة.'))
      else
        Col(gap: 10, children: [for (final x in cs) CaseCard(x, showPatient: true)]),
    ]);
  }
}
