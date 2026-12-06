import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/clinical.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../widgets/ui.dart';
import '../settings/list_editors.dart';

/// Admin panel: feature switches, visible procedure types, every option list, password.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final unlocked = ref.watch(adminUnlockedProvider);
    final ctl = ref.read(clinicProvider.notifier);
    if (!unlocked) return AppPage(title: l.t('لوحة الأدمن'), children: [EmptyBox(l.t('الصفحة دي للأدمن بس.'))]);

    return AppPage(title: l.t('لوحة الأدمن'), children: [
      AppCard(children: [
        Hint(l.t('من هنا تتحكم في التطبيق: تخفي أي خاصية، وتعدّل أي اختيار. أي تغيير بيتطبق فورًا.')),
        Btn(l.t('قفل لوحة الأدمن'), icon: const Icon(Icons.lock_outline), onTap: () {
          ref.read(adminUnlockedProvider.notifier).set(false);
          Navigator.of(context).popUntil((r) => r.isFirst);
        }),
      ]),
      AppCard(title: l.t('إظهار وإخفاء الخصائص'), gap: 2, children: [
        for (final f in kFeatures) SwitchRow(l.t(f.$2), value: d.feature(f.$1), onChanged: (_) => ctl.toggleFeature(f.$1)),
        const SizedBox(height: 6),
        Hint(l.t('الخاصية المخفية بتختفي من الشاشات، لكن بياناتها بتفضل محفوظة ولو رجّعتها بتظهر تاني.')),
      ]),
      AppCard(title: l.t('أنواع الإجراءات الظاهرة'), children: [
        ChipWrap(children: [
          for (final t in CaseTypes.base)
            AppChip(l.typeLabel(t), on: !d.settings.hiddenTypes.contains(t), onTap: () => ctl.toggleHiddenType(t)),
        ]),
        Hint(l.t('الأنواع المطفية مش بتظهر في «إجراء جديد». الأنواع الإضافية بتتحكم فيها من الإعدادات.')),
      ]),
      for (final x in kListTitles) AdminListCard(listKey: x.$1, title: x.$2),
      const _PasswordCard(),
    ]);
  }
}

class _PasswordCard extends ConsumerStatefulWidget {
  const _PasswordCard();
  @override
  ConsumerState<_PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends ConsumerState<_PasswordCard> {
  final _ctl = TextEditingController();
  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    return AppCard(title: l.t('تغيير باسورد الأدمن'), children: [
      Field(l.t('الباسورد الجديد'), child: AppInput(controller: _ctl, obscure: true, ltr: true)),
      Btn(l.t('حفظ الباسورد'), onTap: () async {
        final v = _ctl.text.trim();
        if (v.length < 4) {
          toast(context, l.t('الباسورد لازم يكون 4 حروف أو أرقام على الأقل.'));
          return;
        }
        await ref.read(clinicProvider.notifier).setAdminPassword(v);
        _ctl.clear();
        if (context.mounted) toast(context, l.t('اتغير الباسورد.'));
      }),
    ]);
  }
}
