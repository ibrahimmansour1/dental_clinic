import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/clinical.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../domain/entities/clinic_extras.dart';
import '../../../domain/logic/stages.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../sheets/portfolio_sheets.dart';
import '../../widgets/photos.dart';
import '../../widgets/ui.dart';
import '../report/report_screen.dart';
import 'studio_screen.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final ctl = ref.read(clinicProvider.notifier);
    final pf = d.portfolio;
    final items = d.portfolioItems;
    final on = items.where((x) => x.on).length;
    final doneNot = d.cases.where((c) => c.isDone && !pf.has(c.id)).length;
    Portfolio cur() => ref.read(dataProvider).portfolio;

    return AppPage(title: l.t('البورتفوليو'), children: [
      AppCard(children: [
        Field(l.t('عنوان البورتفوليو'),
            child: AppInput(
              value: pf.title,
              syncValue: false,
              hint: l.t('مثال: أعمال د. أحمد في علاج الأسنان'),
              onChanged: (v) => ctl.savePortfolio(cur().copyWith(title: v)),
            )),
        Field(l.t('اسم الدكتور / العيادة (يظهر في الغلاف)'),
            child: AppInput(
              value: pf.doctor,
              syncValue: false,
              hint: l.t('الاسم'),
              onChanged: (v) => ctl.savePortfolio(cur().copyWith(doctor: v)),
            )),
        Field(l.t('اللوجو (يظهر على صور الاستوديو)'),
            child: Row(children: [
              Container(
                width: 56,
                height: 56,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    color: context.c.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: context.c.lineStrong)),
                child: pf.logo.isEmpty ? Icon(Icons.image_outlined, color: context.c.muted) : MediaImage(pf.logo, fit: BoxFit.contain),
              ),
              const SizedBox(width: 10),
              Btn(l.t(pf.logo.isEmpty ? 'اختار اللوجو' : 'غيّر اللوجو'), small: true, onTap: () async {
                final imgs = await pickImages(context, ref, multiple: false);
                if (imgs.isNotEmpty) await ctl.setPortfolioLogo(imgs.first);
              }),
              if (pf.logo.isNotEmpty) ...[
                const SizedBox(width: 8),
                Btn(l.t('شيل'), small: true, kind: BtnKind.link, onTap: () => ctl.setPortfolioLogo(null)),
              ],
            ])),
        ChipWrap(children: [
          AppChip(l.t('إخفاء اسم المريض'), on: pf.anon, onTap: () => ctl.savePortfolio(pf.copyWith(anon: !pf.anon))),
        ]),
        Tiles([TileData(l.t('الحالات المفعّلة'), '$on'), TileData(l.t('إجمالي المضاف'), '${items.length}')]),
        ActionsRow(children: [
          Btn(l.t('+ حالة من بره'), onTap: () => showOutsideWorkSheet(context)),
          Btn(l.t('استوديو الصور'), icon: const Icon(Icons.auto_awesome_mosaic_outlined), onTap: () => pushPage(context, const PortfolioStudioScreen())),
          Btn(l.addDoneCases(doneNot), onTap: () async {
            final n = await ctl.portfolioAddCompleted();
            if (context.mounted) toast(context, n > 0 ? l.pfAdded(n) : l.t('مفيش حالات منتهية جديدة تتضاف.'));
          }),
          Btn(l.t('استخراج PDF كامل'),
              kind: BtnKind.primary, onTap: on > 0 ? () => pushPage(context, const PortfolioPdfScreen()) : null),
        ]),
      ]),
      if (items.isEmpty)
        EmptyBox(l.t('البورتفوليو فاضي. اضغط «إضافة الحالات المنتهية» أو افتح أي حالة وفعّل «ضمن البورتفوليو».'))
      else ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Hint(l.t('اسحب المقبض لترتيب الحالات، واستخدم المفتاح لتعطيل أي حالة من غير ما تتشال.')),
        ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: items.length,
          proxyDecorator: (child, _, _) => Material(color: Colors.transparent, elevation: 6, child: child),
          onReorder: (a, b) {
            final list = [...items];
            if (b > a) b--;
            list.insert(b, list.removeAt(a));
            ctl.savePortfolio(cur().copyWith(items: list));
          },
          itemBuilder: (_, i) => Padding(
            key: ValueKey(items[i].caseId),
            padding: const EdgeInsets.only(bottom: 10),
            child: items[i].isCustom
                ? _CustomPfItem(index: i, count: items.length, item: items[i])
                : _PfItem(index: i, count: items.length, item: items[i]),
          ),
        ),
      ],
    ]);
  }
}

class _PfItem extends ConsumerWidget {
  const _PfItem({required this.index, required this.count, required this.item});
  final int index, count;
  final PortfolioItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final ctl = ref.read(clinicProvider.notifier);
    final x = d.caseById(item.caseId)!;
    final p = d.patient(x.patientId);
    final fin = x.finals.take(kMaxFinalPhotos).toList();
    final last = x.sessions.isEmpty ? null : parseLocal(sortedSessions(x).last.date);
    final date = last ?? DateTime.fromMillisecondsSinceEpoch(x.createdAt);
    Portfolio cur() => ref.read(dataProvider).portfolio;
    void setItem(PortfolioItem n) =>
        ctl.savePortfolio(cur().copyWith(items: [for (final y in cur().items) y.caseId == n.caseId ? n : y]));
    void move(int dlt) {
      final list = [...d.portfolioItems];
      final j = index + dlt;
      if (j < 0 || j >= list.length) return;
      final t = list[index];
      list[index] = list[j];
      list[j] = t;
      ctl.savePortfolio(cur().copyWith(items: list));
    }

    return Opacity(
      opacity: item.on ? 1 : .55,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ReorderableDragStartListener(
            index: index,
            child: Tooltip(
              message: l.t('اسحب للترتيب'),
              child: SizedBox(width: 30, height: 120, child: Icon(Icons.drag_indicator, color: c.muted)),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Col(gap: 8, children: [
              Row(children: [
                if (fin.isEmpty)
                  Container(
                    width: 62,
                    height: 62,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        color: c.surface2, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.lineStrong)),
                    child: Text(l.t('مفيش صورة ختامية'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: c.muted)),
                  ),
                for (final f in fin)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(10), child: SizedBox(width: 62, height: 62, child: MediaImage(f.id))),
                  ),
              ]),
              Text('${l.typeLabel(x.type)}${x.teeth.isNotEmpty ? ' · ${l.teethText(x.teeth)}' : ''}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              Hint([
                if (x.clinic.isNotEmpty) x.clinic,
                l.dShort(date),
                if (!d.portfolio.anon && p != null) p.name,
                if (!item.on) l.t('معطّل'),
              ].join(' · ')),
              AppInput(
                key: ValueKey('cap-${item.caseId}'),
                value: item.caption,
                syncValue: false,
                dense: true,
                hint: l.t('وصف قصير (اختياري)'),
                onChanged: (v) {
                  final it = cur().items.where((y) => y.caseId == item.caseId).firstOrNull;
                  if (it != null) setItem(it.copyWith(caption: v));
                },
              ),
              Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Hint(l.t(item.on ? 'مفعّل' : 'معطّل')),
                  Switch(value: item.on, onChanged: (v) => setItem(item.copyWith(on: v))),
                ]),
                Btn('▲', small: true, onTap: index > 0 ? () => move(-1) : null),
                Btn('▼', small: true, onTap: index < count - 1 ? () => move(1) : null),
                Btn(l.t('فتح'), small: true, onTap: () => openCase(context, x.id, patientId: x.patientId)),
                IconButton(
                  tooltip: l.t('شيل من البورتفوليو'),
                  onPressed: () => ctl.removePortfolioItem(item.caseId),
                  icon: Icon(Icons.close, color: c.danger),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Outside work: own photos and title, no case behind it.
class _CustomPfItem extends ConsumerWidget {
  const _CustomPfItem({required this.index, required this.count, required this.item});
  final int index, count;
  final PortfolioItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final ctl = ref.read(clinicProvider.notifier);
    Portfolio cur() => ref.read(dataProvider).portfolio;
    void setItem(PortfolioItem n) =>
        ctl.savePortfolio(cur().copyWith(items: [for (final y in cur().items) y.caseId == n.caseId ? n : y]));
    void move(int dlt) {
      final list = [...d.portfolioItems];
      final j = index + dlt;
      if (j < 0 || j >= list.length) return;
      final t = list[index];
      list[index] = list[j];
      list[j] = t;
      ctl.savePortfolio(cur().copyWith(items: list));
    }

    return Opacity(
      opacity: item.on ? 1 : .55,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ReorderableDragStartListener(
            index: index,
            child: SizedBox(width: 30, height: 120, child: Icon(Icons.drag_indicator, color: c.muted)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Col(gap: 8, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final id in item.images)
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 62, height: 62, child: MediaImage(id))),
              ]),
              AppInput(
                key: ValueKey('title-${item.caseId}'),
                value: item.title,
                syncValue: false,
                dense: true,
                hint: l.t('العنوان'),
                onChanged: (v) {
                  final it = cur().items.where((y) => y.caseId == item.caseId).firstOrNull;
                  if (it != null) setItem(it.copyWith(title: v));
                },
              ),
              AppInput(
                key: ValueKey('cap-${item.caseId}'),
                value: item.caption,
                syncValue: false,
                dense: true,
                hint: l.t('وصف قصير (اختياري)'),
                onChanged: (v) {
                  final it = cur().items.where((y) => y.caseId == item.caseId).firstOrNull;
                  if (it != null) setItem(it.copyWith(caption: v));
                },
              ),
              Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Pill(l.t('من بره التطبيق')),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Hint(l.t(item.on ? 'مفعّل' : 'معطّل')),
                  Switch(value: item.on, onChanged: (v) => setItem(item.copyWith(on: v))),
                ]),
                Btn('▲', small: true, onTap: index > 0 ? () => move(-1) : null),
                Btn('▼', small: true, onTap: index < count - 1 ? () => move(1) : null),
                IconButton(
                  tooltip: l.t('شيل من البورتفوليو'),
                  onPressed: () => ctl.removePortfolioItem(item.caseId),
                  icon: Icon(Icons.close, color: c.danger),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Full portfolio PDF: cover page + one block per enabled item, in list order.
class PortfolioPdfScreen extends ConsumerWidget {
  const PortfolioPdfScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    return AppPage(
      title: l.t('معاينة PDF'),
      body: PdfPreviewBody(
        key: ValueKey(Object.hash(l.mode, identityHashCode(d.portfolio))),
        makePdf: () => ref.read(pdfServiceProvider).portfolio(d, l),
        fileName: 'portfolio.pdf',
        saveLabel: l.t('حفظ كملف PDF كامل'),
      ),
    );
  }
}
