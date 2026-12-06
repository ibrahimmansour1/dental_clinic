import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/clinical.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/skins.dart';
import '../../../domain/logic/finance.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../widgets/ui.dart';
import '../admin/admin_screen.dart';
import 'list_editors.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final s = d.settings;
    final ctl = ref.read(clinicProvider.notifier);

    return AppPage(title: l.t('الإعدادات'), children: [
      if (d.feature('lang')) const _LangCard(),
      if (d.feature('themes')) const _AppearanceCard(),
      if (d.feature('stats')) const _StatsCard(),
      if (d.feature('sync')) const _SyncCard(),
      AppCard(title: l.t('لوحة الأدمن'), children: [
        Hint(l.t('إخفاء الخصائص وتعديل كل الاختيارات. محمية بباسورد.')),
        Btn(l.t('دخول الأدمن'), onTap: () => openAdmin(context, ref)),
      ]),
      AppCard(title: l.t('العيادات'), children: [
        SimpleListEditor(
          items: s.clinics,
          onDelete: (i) => ctl.removeListItem(ListKeys.clinics, i),
          addHint: l.t('اسم عيادة جديدة'),
          onAdd: (v) => ctl.addListItem(ListKeys.clinics, v),
        ),
      ]),
      AppCard(title: l.t('المساعدين'), children: [
        SimpleListEditor(
          items: s.assistants,
          onDelete: (i) => ctl.removeListItem(ListKeys.assistants, i),
          addHint: l.t('اسم مساعد جديد'),
          onAdd: (v) => ctl.addListItem(ListKeys.assistants, v),
        ),
      ]),
      AppCard(title: l.t('أنواع الإجراءات الإضافية'), children: [
        if (s.customTypes.isEmpty)
          Hint(l.t('مفيش أنواع إضافية. لما تختار «أخرى» وتكتب اسم إجراء جديد، بيتحفظ هنا وبيظهر كاختيار.')),
        SimpleListEditor(
          items: s.customTypes,
          onDelete: ctl.removeCustomType,
          addHint: l.t('اسم إجراء جديد'),
          onAdd: (v) async {
            final before = ref.read(dataProvider).settings.customTypes.length;
            await ctl.addCustomType(v);
            return ref.read(dataProvider).settings.customTypes.length > before;
          },
        ),
      ]),
      AppCard(title: '${l.t('حسابات كل عيادة')} (${l.currency})', children: [_ClinicTable(l: l)]),
      AppCard(title: l.t('البيانات'), children: [
        ActionsRow(children: [
          Btn(l.t('رجّع الأمثلة'), onTap: () async {
            if (await confirmSheet(context, ref, l.t('ترجّع البيانات التجريبية؟ ده هيمسح اللي عندك دلوقتي.'), l.t('رجّع'))) {
              await ctl.restoreSamples();
            }
          }),
          Btn(l.t('امسح كل شيء'), kind: BtnKind.danger, onTap: () async {
            if (await confirmSheet(context, ref, l.t('تمسح كل المرضى والحالات والصور؟'), l.t('امسح كل شيء'))) {
              await ctl.clearAll();
            }
          }),
        ]),
      ]),
    ]);
  }
}

/// Admin login sheet (or straight in if already unlocked this session).
Future<void> openAdmin(BuildContext context, WidgetRef ref) async {
  if (ref.read(adminUnlockedProvider)) {
    pushPage(context, const AdminScreen());
    return;
  }
  final l = ref.read(l10nProvider);
  final ok = await showAppSheet<bool>(context, (ctx) => _AdminLogin(l: l));
  if (ok == true && context.mounted) {
    ref.read(adminUnlockedProvider.notifier).set(true);
    pushPage(context, const AdminScreen());
  }
}

class _AdminLogin extends ConsumerStatefulWidget {
  const _AdminLogin({required this.l});
  final L10n l;
  @override
  ConsumerState<_AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends ConsumerState<_AdminLogin> {
  final _ctl = TextEditingController();
  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _go() {
    if (ref.read(clinicProvider.notifier).checkAdminPassword(_ctl.text)) {
      Navigator.pop(context, true);
    } else {
      toast(context, widget.l.t('الباسورد غلط.'));
      _ctl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    return Col(gap: 14, children: [
      SheetTitle(l.t('دخول الأدمن')),
      Field(l.t('الباسورد'),
          child: AppInput(controller: _ctl, obscure: true, autofocus: true, number: true, ltr: true, onSubmitted: (_) => _go())),
      ActionsRow(children: [
        Btn(l.t('دخول'), kind: BtnKind.primary, onTap: _go),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context, false)),
      ]),
    ]);
  }
}

class _LangCard extends ConsumerWidget {
  const _LangCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final lg = ref.watch(settingsProvider).lang;
    return AppCard(title: l.t('اللغة'), children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Seg<String>(
          options: const [('ar', 'العربية'), ('en', 'English'), ('mix', 'Mix')],
          value: lg,
          onChanged: (v) async {
            await ref.read(clinicProvider.notifier).setLang(v);
            if (context.mounted) toast(context, ref.read(l10nProvider).langToast());
          },
        ),
      ),
      Hint(lg == 'mix'
          ? 'مختلط: واجهة التطبيق والأسماء بالعربي، والمصطلحات الطبية (الإجراءات، الأسنان، المراحل، الأشعة...) بالإنجليزي.'
          : lg == 'en'
              ? 'English: the whole interface in English. Patient names stay as typed.'
              : 'عربي: كل التطبيق بالعربي.'),
    ]);
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final s = ref.watch(settingsProvider);
    final ctl = ref.read(clinicProvider.notifier);
    final cur = kSkins.firstWhere((k) => k.key == s.skin, orElse: () => kSkins.first);
    Widget group(SkinGroup g, String title) => Col(gap: 8, children: [
          Text(l.t(title), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.c.muted)),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in kSkins.where((k) => k.group == g))
              _SkinButton(skin: k, on: k.key == s.skin, label: l.isEn ? k.nameEn : k.nameAr, onTap: () => ctl.setSkin(k.key)),
          ]),
        ]);
    return AppCard(title: l.t('المظهر'), children: [
      Text(l.t('اللون'), style: const TextStyle(fontWeight: FontWeight.w600)),
      group(SkinGroup.classic, 'ثيمات كلاسيك'),
      group(SkinGroup.pastel, 'ثيمات فاتحة وباستيل'),
      group(SkinGroup.luxe, 'ثيمات فاخرة (داكنة)'),
      if (cur.darkOnly)
        Hint(l.t('الثيمات الفاخرة بتشتغل في الوضع الداكن دايمًا.'))
      else
        Field(l.t('الوضع'),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Seg<String>(
                options: [('auto', l.t('تلقائي')), ('light', l.t('فاتح')), ('dark', l.t('داكن'))],
                value: s.mode,
                onChanged: ctl.setMode,
              ),
            )),
    ]);
  }
}

class _SkinButton extends StatelessWidget {
  const _SkinButton({required this.skin, required this.on, required this.label, required this.onTap});
  final Skin skin;
  final bool on;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final sw = skin.darkOnly ? skin.accentDark : skin.accent;
    final sw2 = skin.darkOnly ? skin.bgDark : skin.bg;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? c.accentSoft : c.surface,
        shape: StadiumBorder(side: BorderSide(color: on ? c.accent : c.line, width: on ? 2 : 1)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 12, 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [sw, sw, sw2, sw2], stops: const [0, .5, .5, 1]),
                  border: Border.all(color: c.lineStrong),
                ),
              ),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends ConsumerWidget {
  const _StatsCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final ctl = ref.read(clinicProvider.notifier);
    return AppCard(title: l.t('الإحصائيات والتكاليف (اختياري)'), children: [
      SwitchRow(l.t('تفعيل الإحصائيات وحساب الربح'), value: d.statsOn, onChanged: ctl.setStatsEnabled),
      if (d.statsOn) ...[
        Hint(l.t('نسبتك من كل عيادة (%) بتتحسب تلقائيًا على كل حالة، وتقدر تغيّرها لحالة بعينها.')),
        for (final cl in d.settings.clinics)
          Field(cl,
              child: AppInput(
                key: ValueKey('share-$cl'),
                value: numText(d.settings.shares[cl]),
                syncValue: false,
                number: true,
                decimal: true,
                hint: '100',
                onChanged: (v) => ctl.setClinicShare(cl, v.trim().isEmpty ? null : parseNum(v)),
              )),
      ] else
        Hint(l.t('لو قفلتها، بتختفي تاب الإحصائيات وكارت التكاليف من الحالات.')),
    ]);
  }
}

class _SyncCard extends ConsumerWidget {
  const _SyncCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final sync = ref.watch(syncProvider);
    final last = ref.watch(settingsProvider).lastSync;
    return AppCard(title: l.t('المزامنة والأوفلاين'), children: [
      SwitchRow(l.t('تجربة وضع الأوفلاين (قطع النت)'), value: sync.offlineSim, onChanged: (_) => toggleOffline(context, ref)),
      Col(gap: 0, children: [
        QRow(l.t('الحالة'),
            l.t(!sync.online ? 'أوفلاين' : sync.pending > 0 || sync.syncing ? 'جاري الرفع' : 'متزامن')),
        QRow(l.t('تغييرات بيانات مستنية'), '${sync.pendingData}'),
        QRow(l.t('صور مستنية الرفع'), '${sync.pendingMedia}'),
        QRow(l.t('آخر مزامنة'),
            last > 0 ? '${l.dShort(DateTime.fromMillisecondsSinceEpoch(last))} ${l.time(DateTime.fromMillisecondsSinceEpoch(last))}' : '—'),
      ]),
      if (sync.online && sync.pending > 0)
        Btn(l.t('مزامنة الآن'), onTap: () {
          ref.read(syncProvider.notifier).syncNow();
          toast(context, l.t('بنرفع التغييرات...'));
        }),
      Hint(l.s(
          'كل شغلك بيتحفظ على الموبايل الأول. لما تقطع النت تقدر تكمل عادي، ولما النت يرجع التغييرات بتترفع لوحدها.',
          'Everything is saved on the phone first. Work offline as usual; changes upload by themselves when you are back online.')),
    ]);
  }
}

class _ClinicTable extends ConsumerWidget {
  const _ClinicTable({required this.l});
  final L10n l;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final d = ref.watch(dataProvider);
    if (d.settings.clinics.isEmpty) return Hint(l.t('أضف عيادة أولًا'));
    TextStyle h = TextStyle(fontSize: 12.5, color: c.muted, fontWeight: FontWeight.w600);
    Widget cell(String t, {TextStyle? st, bool start = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text(t, textAlign: start ? TextAlign.start : TextAlign.end, style: st ?? const TextStyle(fontSize: 13.5)),
        );
    return Table(
      columnWidths: const {0: FlexColumnWidth(1.6)},
      border: TableBorder(horizontalInside: BorderSide(color: c.line)),
      children: [
        TableRow(children: [
          cell(l.t('العيادة'), st: h, start: true),
          cell(l.t('الاتفاق'), st: h),
          cell(l.t('المحصّل'), st: h),
          cell(l.t('المتبقي'), st: h),
        ]),
        for (final cl in d.settings.clinics)
          () {
            final cs = d.cases.where((x) => x.clinic == cl);
            final tot = cs.fold(0.0, (a, x) => a + x.total);
            final paid = cs.fold(0.0, (a, x) => a + paidOf(x));
            return TableRow(children: [
              cell(cl, start: true, st: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              cell(l.num0(tot)),
              cell(l.num0(paid)),
              cell(l.num0((tot - paid).clamp(0, double.infinity))),
            ]);
          }(),
      ],
    );
  }
}
