import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/logic/appointments.dart';
import '../../../domain/logic/finance.dart';
import '../../providers/providers.dart';
import '../../sheets/patient_sheets.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../widgets/case_widgets.dart';
import '../../widgets/ui.dart';

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});
  @override
  ConsumerState<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends ConsumerState<PatientsScreen> {
  String _q = '';
  String _clinic = 'all';

  Future<void> _newPatient() async {
    final l = ref.read(l10nProvider);
    final id = await showPatientForm(context, defaultClinic: _clinic == 'all' ? null : _clinic);
    if (id == null || id == 'deleted' || !mounted) return;
    openPatient(context, id, initialTab: 'file');
    toast(context, l.t('اتسجل المريض. كمّل التاريخ المرضي والانطباع.'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final q = _q.trim();
    final list = d.patients
        .where((p) => (_clinic == 'all' || p.clinic == _clinic) && (q.isEmpty || p.name.contains(q) || p.phone.contains(q)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    return AppPage(
      title: l.t('المرضى'),
      fab: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: c.accent,
        foregroundColor: c.accentInk,
        onPressed: _newPatient,
        label: Text(l.t('+ مريض جديد'), style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      children: [
        if (d.settings.demo)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(14)),
            child: Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(l.t('دي بيانات تجريبية عشان تجرّب التطبيق.'), style: const TextStyle(fontSize: 13)),
              GestureDetector(
                onTap: () async {
                  if (await confirmSheet(context, ref, l.t('تمسح البيانات التجريبية كلها؟'), l.t('امسح'))) {
                    await ref.read(clinicProvider.notifier).clearAll();
                  }
                },
                child: Text(l.t('امسحها وابدأ فاضي'),
                    style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ]),
          ),
        Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: appShadow(c)),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
              hintText: l.t('ابحث بالاسم أو رقم التليفون'),
              prefixIcon: Icon(Icons.search, color: c.muted),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.line)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c.accent, width: 2)),
            ),
          ),
        ),
        ChipWrap(scroll: true, children: [
          AppChip(l.t('كل العيادات'), on: _clinic == 'all', onTap: () => setState(() => _clinic = 'all')),
          for (final cl in d.settings.clinics) AppChip(cl, on: _clinic == cl, onTap: () => setState(() => _clinic = cl)),
        ]),
        if (list.isEmpty)
          EmptyBox(l.t(d.patients.isNotEmpty ? 'مفيش نتيجة للبحث ده.' : 'لسه مفيش مرضى. اضغط «+ مريض جديد» وسجّل أول مريض.'))
        else
          Col(gap: 10, children: [
            for (final p in list)
              Builder(builder: (context) {
                final rem = patientRemaining(d, p.id);
                final na = patientNext(d, p.id);
                final cn = p.conditions.length;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => openPatient(context, p.id),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: cardDecoration(c),
                      child: Row(children: [
                        Avatar(p.name),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Col(gap: 2, children: [
                            Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                            Text(
                                [l.years(p.age), l.genderLabel(p.gender), if (p.clinic.isNotEmpty) p.clinic].join(' · '),
                                style: TextStyle(fontSize: 13, color: c.muted)),
                            if (p.impression.tags.isNotEmpty || cn > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Wrap(spacing: 5, runSpacing: 5, children: [
                                  impressionTags(p, l, max: 2),
                                  if (cn > 0) Tag(l.medAlerts(cn), kind: TagKind.neg),
                                ]),
                              ),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          if (rem > 0) Pill(l.dueX(l.money(rem)), kind: PillKind.warn),
                          if (na != null) ...[
                            const SizedBox(height: 4),
                            Text(dLabelShort(l, na), style: TextStyle(fontSize: 13, color: c.muted)),
                          ],
                        ]),
                      ]),
                    ),
                  ),
                );
              }),
          ]),
      ],
    );
  }
}
