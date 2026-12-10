import 'package:flutter/material.dart';
import '../../domain/logic/medical_alerts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/clinical.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/patient.dart';
import '../../domain/logic/stages.dart';
import '../../domain/logic/teeth.dart';
import '../providers/providers.dart';
import '../widgets/case_widgets.dart';
import '../widgets/tooth_chart.dart';
import '../widgets/ui.dart';
import 'patient_sheets.dart';

/// What the tooth sheet asks its page to do after closing.
sealed class ToothAction {}

class OpenCaseAction extends ToothAction {
  OpenCaseAction(this.caseId);
  final String caseId;
}

class NewCaseAction extends ToothAction {
  NewCaseAction(this.toothId);
  final String toothId;
}

Future<ToothAction?> showToothSheet(BuildContext context, String patientId, String toothId) =>
    showAppSheet<ToothAction>(context, (_) => _ToothSheet(patientId: patientId, toothId: toothId));

class _ToothSheet extends ConsumerStatefulWidget {
  const _ToothSheet({required this.patientId, required this.toothId});
  final String patientId, toothId;
  @override
  ConsumerState<_ToothSheet> createState() => _ToothSheetState();
}

class _ToothSheetState extends ConsumerState<_ToothSheet> {
  late String _tooth = widget.toothId;
  final _dx = TextEditingController();

  @override
  void initState() {
    super.initState();
    _dx.text = _patient.tooth(_tooth).dx;
  }

  Patient get _patient => ref.read(dataProvider).patient(widget.patientId)!;

  Future<void> _saveDx() async {
    final p = ref.read(dataProvider).patient(widget.patientId);
    if (p == null) return;
    final v = _dx.text.trim();
    if (p.tooth(_tooth).dx != v) await ref.read(clinicProvider.notifier).setTeeth(p.id, [_tooth], dx: v);
  }

  void _step(int d) {
    final seq = archSequence(child: _patient.isChild, arch: ToothId.parse(_tooth).arch);
    final i = seq.indexOf(_tooth) + d;
    if (i < 0 || i >= seq.length) return;
    _saveDx();
    setState(() {
      _tooth = seq[i];
      _dx.text = _patient.tooth(_tooth).dx;
    });
  }

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final p = d.patient(widget.patientId);
    if (p == null) return const SizedBox();
    final st = p.tooth(_tooth).status;
    final cases = d.cases.where((x) => x.patientId == p.id && x.teeth.contains(_tooth)).toList();
    return PopScope(
      onPopInvokedWithResult: (_, _) => _saveDx(),
      child: Col(gap: 14, children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            IconButton.outlined(onPressed: () => _step(-1), icon: const Icon(Icons.chevron_left), tooltip: l.t('السن اللي على الشمال')),
            Expanded(
              child: Text(l.toothName(_tooth),
                  textAlign: TextAlign.center,
                  textDirection: l.dir,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            IconButton.outlined(onPressed: () => _step(1), icon: const Icon(Icons.chevron_right), tooltip: l.t('السن اللي على اليمين')),
          ]),
        ),
        Field(l.t('حالة السن'),
            child: ChipWrap(children: [
              for (final k in kToothStatus.keys)
                AppChip(l.statusLabel(k),
                    on: k == st, onTap: () => ref.read(clinicProvider.notifier).setTeeth(p.id, [_tooth], status: k)),
            ])),
        Field(l.t('التشخيص'),
            child: AppInput(controller: _dx, maxLines: null, minLines: 3, hint: l.t('مثال: التهاب لب، تسوس عميق، كسر في التاج...'))),
        if (cases.isNotEmpty)
          Field(l.t('إجراءات على السن ده'),
              child: Col(gap: 8, children: [
                for (final x in cases)
                  Builder(builder: (_) {
                    final si = StageInfo.of(x);
                    return Material(
                      color: c.surface2,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14), side: BorderSide(color: c.stage(si.color), width: 1.5)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          await _saveDx();
                          if (context.mounted) Navigator.pop(context, OpenCaseAction(x.id));
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(children: [
                            Expanded(child: Text(l.typeLabel(x.type), style: const TextStyle(fontWeight: FontWeight.w600))),
                            CaseStageBadge(si),
                          ]),
                        ),
                      ),
                    );
                  }),
              ])),
        ActionsRow(children: [
          Btn(l.t('+ إجراء على السن ده'), kind: BtnKind.primary, onTap: () async {
            await _saveDx();
            if (context.mounted) Navigator.pop(context, NewCaseAction(_tooth));
          }),
          Btn(l.t('تم'), onTap: () => Navigator.pop(context)),
        ]),
      ]),
    );
  }
}

/// New procedure sheet. Returns the created case id.
Future<String?> showNewCaseSheet(BuildContext context, String patientId, {List<String> preselected = const []}) =>
    showAppSheet<String>(context, (_) => _NewCaseSheet(patientId: patientId, preselected: preselected));

class _NewCaseSheet extends ConsumerStatefulWidget {
  const _NewCaseSheet({required this.patientId, required this.preselected});
  final String patientId;
  final List<String> preselected;
  @override
  ConsumerState<_NewCaseSheet> createState() => _NewCaseSheetState();
}

class _NewCaseSheetState extends ConsumerState<_NewCaseSheet> {
  late final List<String> _sel = [...widget.preselected];
  late String _type;
  late String _clinic;
  bool _planned = false;
  final _other = TextEditingController(), _total = TextEditingController(), _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p = ref.read(dataProvider).patient(widget.patientId)!;
    final pre0 = widget.preselected.isEmpty ? null : widget.preselected.first;
    _type = pre0 != null && p.tooth(pre0).status == 'caries' ? CaseTypes.filling : CaseTypes.rct;
    _clinic = p.clinic;
  }

  @override
  void dispose() {
    _other.dispose();
    _total.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l = ref.read(l10nProvider);
    var type = _type;
    if (CaseTypes.needTooth.contains(type) && _sel.isEmpty) return toast(context, l.t('اختار السن من الخريطة الأول.'));
    if (type == CaseTypes.other && _other.text.trim().isEmpty) type = CaseTypes.other;
    final c = await ref.read(clinicProvider.notifier).createCase(
          patientId: widget.patientId,
          type: type,
          otherName: _other.text,
          teeth: [..._sel],
          total: parseNum(_total.text) ?? 0,
          clinic: _clinic,
          notes: _notes.text.trim(),
          planned: _planned,
        );
    if (mounted) Navigator.pop(context, c.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final p = d.patient(widget.patientId);
    if (p == null) return const SizedBox();
    final types = d.pickerTypes;
    return Col(gap: 14, children: [
      SheetTitle(l.t('إجراء جديد')),
      MedicalAlertBanner(medicalAlerts(p, caseType: _type), l),
      Field(l.t('نوع الإجراء'),
          child: ChipWrap(children: [
            for (final t in types) AppChip(l.typeLabel(t), on: _type == t, onTap: () => setState(() => _type = t)),
          ])),
      if (_type == CaseTypes.other)
        Field(l.t('اسم الإجراء'), child: AppInput(controller: _other, hint: l.t('مثال: تبييض، زرعة، تقويم...'))),
      Field(l.t('السن (اضغط على السن أو أكتر)'),
          child: Col(gap: 6, children: [
            ToothChart(
              patient: p,
              plain: true,
              selected: _sel.toSet(),
              onTap: (id) => setState(() => _sel.contains(id) ? _sel.remove(id) : _sel.add(id)),
            ),
            Hint(_sel.isEmpty ? l.t('لسه مفيش سن مختار.') : l.selectedList(_sel.map(l.toothShort).join(l.isAr ? ' ، ' : ', '))),
          ])),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Field(l.t('الاتفاق الكلي (ج.م)'), child: AppInput(controller: _total, number: true, hint: '0'))),
        const SizedBox(width: 10),
        Expanded(
          child: Field(l.t('العيادة'),
              child: AppDropdown(items: d.settings.clinics, value: _clinic, blank: '—', onChanged: (v) => setState(() => _clinic = v))),
        ),
      ]),
      Field(l.t('ملاحظات عن السن (اختياري)'),
          child: AppInput(controller: _notes, maxLines: null, minLines: 3, hint: l.t('أي بيانات أو ملاحظات...'))),
      ChipWrap(children: [
        AppChip(l.t('أضفه للخطة فقط (لسه ما بدأتش)'), on: _planned, onTap: () => setState(() => _planned = !_planned)),
      ]),
      ActionsRow(children: [
        Btn(l.t(_planned ? 'إضافة للخطة' : 'إنشاء الحالة'), kind: BtnKind.primary, onTap: _create),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
    ]);
  }
}
