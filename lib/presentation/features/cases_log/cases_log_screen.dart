import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/finance.dart';
import '../../providers/providers.dart';
import '../../shell/app_page.dart';
import '../../widgets/case_widgets.dart';
import '../../widgets/ui.dart';

/// Cases log: search + filter (All / Active / Completed / Has balance), totals, case cards.
class CasesLogScreen extends ConsumerStatefulWidget {
  const CasesLogScreen({super.key});
  @override
  ConsumerState<CasesLogScreen> createState() => _CasesLogScreenState();
}

class _CasesLogScreenState extends ConsumerState<CasesLogScreen> {
  String _f = 'all', _q = '';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final q = _q.trim();
    final list = d.cases.where((x) {
      if (_f == 'active' && (x.isDone || x.isPlanned)) return false;
      if (_f == 'done' && !x.isDone) return false;
      if (_f == 'due' && remainingOf(x) <= 0) return false;
      if (q.isNotEmpty) {
        final p = d.patient(x.patientId);
        final hit = (p?.name.contains(q) ?? false) || x.type.contains(q) || l.typeLabel(x.type).toLowerCase().contains(q.toLowerCase());
        if (!hit) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final fa = a.isDone ? 1 : 0, fb = b.isDone ? 1 : 0;
        return fa != fb ? fa - fb : b.createdAt.compareTo(a.createdAt);
      });
    final rem = list.fold(0.0, (s, x) => s + remainingOf(x));
    final paid = list.fold(0.0, (s, x) => s + paidOf(x));
    final mins = list.fold(0, (s, x) => s + minutesOf(x));
    return AppPage(title: l.t('سجل الحالات'), children: [
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: appShadow(c)),
        child: TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
            hintText: l.t('ابحث باسم المريض أو نوع الإجراء'),
            prefixIcon: Icon(Icons.search, color: c.muted),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.line)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.accent, width: 2)),
          ),
        ),
      ),
      ChipWrap(scroll: true, children: [
        for (final f in [('all', 'الكل'), ('active', 'جارية'), ('done', 'منتهية'), ('due', 'عليها متبقي')])
          AppChip(l.t(f.$2), on: _f == f.$1, onTap: () => setState(() => _f = f.$1)),
      ]),
      Tiles([
        TileData(l.t('اتدفع'), l.money(paid), kind: TileKind.good),
        TileData(l.t('المتبقي'), l.money(rem), kind: TileKind.rem),
        TileData(l.t('الوقت'), l.mins(mins)),
      ]),
      if (list.isEmpty)
        EmptyBox(l.t('مفيش حالات بالفلتر ده.'))
      else
        Col(gap: 10, children: [for (final x in list) CaseCard(x, showPatient: true)]),
    ]);
  }
}
