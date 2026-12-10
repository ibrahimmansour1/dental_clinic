import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/clinical.dart';
import '../../core/utils/dates.dart';
import '../../domain/entities/patient.dart';
import '../providers/providers.dart';
import '../widgets/pickers.dart';
import '../widgets/ui.dart';

/// Dropdown in the app style. [blank] adds an empty first option.
class AppDropdown extends StatelessWidget {
  const AppDropdown({super.key, required this.items, required this.value, required this.onChanged, this.blank, this.labelOf});
  final List<String> items;
  final String value;
  final ValueChanged<String> onChanged;
  final String? blank;
  final String Function(String)? labelOf;
  @override
  Widget build(BuildContext context) {
    final opts = [if (blank != null) '', ...items];
    final v = opts.contains(value) ? value : (opts.isEmpty ? null : opts.first);
    return DropdownButtonFormField<String>(
      initialValue: v,
      isExpanded: true,
      items: [
        for (final o in opts)
          DropdownMenuItem(value: o, child: Text(o.isEmpty ? (blank ?? '') : (labelOf?.call(o) ?? o), overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (x) => onChanged(x ?? ''),
    );
  }
}

/// Result of the patient form: new patient id, or 'deleted'.
Future<String?> showPatientForm(BuildContext context, {String? patientId, String? defaultClinic}) =>
    showAppSheet<String>(context, (_) => _PatientForm(patientId: patientId, defaultClinic: defaultClinic));

class _PatientForm extends ConsumerStatefulWidget {
  const _PatientForm({this.patientId, this.defaultClinic});
  final String? patientId, defaultClinic;
  @override
  ConsumerState<_PatientForm> createState() => _PatientFormState();
}

class _PatientFormState extends ConsumerState<_PatientForm> {
  Patient? _p;
  final _name = TextEditingController(), _age = TextEditingController(), _phone = TextEditingController();
  final _nid = TextEditingController(), _dx = TextEditingController();
  final _addr = TextEditingController(), _guardian = TextEditingController(), _gphone = TextEditingController();
  final _referral = TextEditingController();
  String _gender = Gender.male, _clinic = '', _dent = 'adult', _birth = '';

  @override
  void initState() {
    super.initState();
    final d = ref.read(dataProvider);
    _p = widget.patientId == null ? null : d.patient(widget.patientId!);
    final p = _p;
    if (p != null) {
      _name.text = p.name;
      _age.text = '${p.age}';
      _phone.text = p.phone;
      _nid.text = p.nationalId;
      _gender = p.gender;
      _clinic = p.clinic;
      _dent = p.dentition;
      _birth = p.birth;
      _addr.text = p.address;
      _guardian.text = p.guardian;
      _gphone.text = p.guardianPhone;
      _referral.text = p.referral;
    } else {
      _clinic = widget.defaultClinic ?? (d.settings.clinics.isNotEmpty ? d.settings.clinics.first : '');
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _age, _phone, _nid, _dx, _addr, _guardian, _gphone, _referral]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = ref.read(l10nProvider);
    final name = _name.text.trim();
    if (name.isEmpty) return toast(context, l.t('اكتب اسم المريض.'));
    final age = int.tryParse(_age.text.trim());
    if (age == null) return toast(context, l.t('اكتب سن المريض.'));
    final ctl = ref.read(clinicProvider.notifier);
    final p = _p;
    if (p != null) {
      await ctl.savePatient(p.copyWith(
          name: name,
          age: age,
          gender: _gender,
          phone: _phone.text.trim(),
          nationalId: _nid.text.trim(),
          clinic: _clinic,
          dentition: _dent,
          birth: _birth,
          address: _addr.text.trim(),
          guardian: _guardian.text.trim(),
          guardianPhone: _gphone.text.trim(),
          referral: _referral.text.trim()));
      if (mounted) Navigator.pop(context);
    } else {
      final dx = _dx.text.trim();
      final np = Patient(
        id: newId(),
        name: name,
        age: age,
        gender: _gender,
        phone: _phone.text.trim(),
        nationalId: _nid.text.trim(),
        clinic: _clinic,
        dentition: _dent,
        birth: _birth,
        address: _addr.text.trim(),
        guardian: _guardian.text.trim(),
        guardianPhone: _gphone.text.trim(),
        referral: _referral.text.trim(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
        firstDx: FirstDx(text: dx, date: dx.isEmpty ? '' : ymd(DateTime.now())),
      );
      await ctl.savePatient(np);
      if (mounted) Navigator.pop(context, np.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    return Col(gap: 14, children: [
      SheetTitle(l.t(_p != null ? 'تعديل بيانات المريض' : 'مريض جديد')),
      Field(l.t('الاسم'), child: AppInput(controller: _name, autofocus: _p == null)),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Field(l.t('السن (العمر)'),
              child: AppInput(
                controller: _age,
                number: true,
                onChanged: (v) {
                  final a = int.tryParse(v);
                  setState(() {
                    if (_p == null && a != null) _dent = a <= 11 ? 'child' : 'adult';
                  });
                },
              )),
        ),
        const SizedBox(width: 10),
        Expanded(child: Field(l.t('رقم التليفون'), child: AppInput(controller: _phone, phone: true, ltr: true))),
      ]),
      Field(l.t('تاريخ الميلاد (اختياري)'),
          child: DateField(
            value: _birth,
            birth: true,
            onChanged: (v) => setState(() {
              _birth = v;
              final a = ageFromBirth(v, DateTime.now());
              if (a != null) {
                _age.text = '$a';
                if (_p == null) _dent = a <= 11 ? 'child' : 'adult';
              }
            }),
          )),
      Field(l.t('النوع'),
          child: ChipWrap(children: [
            for (final g in [Gender.male, Gender.female])
              AppChip(l.genderLabel(g), on: _gender == g, onTap: () => setState(() => _gender = g)),
          ])),
      Field(l.t('الرقم القومي (اختياري)'), child: AppInput(controller: _nid, number: true, ltr: true, maxLength: 14)),
      Field(l.t('العيادة'),
          child: AppDropdown(items: d.settings.clinics, value: _clinic, blank: '—', onChanged: (v) => setState(() => _clinic = v))),
      Field(l.t('العنوان (اختياري)'), child: AppInput(controller: _addr)),
      if (_dent == 'child' || (int.tryParse(_age.text.trim()) ?? 99) < 18) ...[
        Field(l.t('ولي الأمر'), child: AppInput(controller: _guardian)),
        Field(l.t('تليفون ولي الأمر'), child: AppInput(controller: _gphone, phone: true, ltr: true)),
      ],
      Field(l.t('عرف العيادة منين؟ (اختياري)'),
          child: Col(gap: 8, children: [
            AppInput(controller: _referral),
            ChipWrap(children: [
              for (final r in const ['صديق / قريب', 'فيسبوك', 'إنستجرام', 'جوجل', 'دكتور تاني'])
                AppChip(l.t(r), mini: true, onTap: () => setState(() => _referral.text = l.t(r))),
            ]),
          ])),
      Field(l.t('الأسنان'),
          child: ChipWrap(children: [
            AppChip(l.t('بالغ'), on: _dent == 'adult', onTap: () => setState(() => _dent = 'adult')),
            AppChip(l.t('أطفال'), on: _dent == 'child', onTap: () => setState(() => _dent = 'child')),
          ])),
      if (_p == null)
        Field(l.t('أول تشخيص (اختياري)'),
            child: AppInput(controller: _dx, maxLines: null, minLines: 3, hint: l.t('التشخيص أول ما دخل العيادة...'))),
      ActionsRow(children: [
        Btn(l.t('حفظ'), kind: BtnKind.primary, onTap: _save),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
      if (_p != null)
        Btn(l.t('حذف المريض'), kind: BtnKind.link, onTap: () async {
          if (await confirmSheet(context, ref, l.t('تحذف المريض وكل حالاته وصوره؟ مش هتقدر ترجّعه.'), l.t('احذف المريض'))) {
            await ref.read(clinicProvider.notifier).deletePatient(_p!.id);
            if (mounted) Navigator.pop(context, 'deleted');
          }
        }),
    ]);
  }
}

// ---------------- impression ----------------
Future<void> showImpressionSheet(BuildContext context, String patientId) =>
    showAppSheet(context, (_) => _ImpressionSheet(patientId));

class _ImpressionSheet extends ConsumerStatefulWidget {
  const _ImpressionSheet(this.patientId);
  final String patientId;
  @override
  ConsumerState<_ImpressionSheet> createState() => _ImpressionSheetState();
}

class _ImpressionSheetState extends ConsumerState<_ImpressionSheet> {
  late final Patient _p = ref.read(dataProvider).patient(widget.patientId)!;
  late final Set<String> _tags = {..._p.impression.tags};
  late final _note = TextEditingController(text: _p.impression.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final opts = ref.watch(dataProvider).list(ListKeys.imp);
    return Col(gap: 14, children: [
      SheetTitle(l.t('انطباعي عن المريض')),
      Hint(l.t('ده مش بيظهر في أي تقرير. بيظهر ليك بس.')),
      Field(l.t('اختار اللي ينطبق'),
          child: ChipWrap(children: [
            for (final t in {...opts, ..._tags})
              AppChip(l.t(t), on: _tags.contains(t), onTap: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t))),
          ])),
      Field(l.t('ملاحظتك بكلامك'),
          child: AppInput(controller: _note, maxLines: null, minLines: 3, hint: l.t('مثال: بيحب يعرف كل خطوة، حساس من الألم...'))),
      ActionsRow(children: [
        Btn(l.t('حفظ'), kind: BtnKind.primary, onTap: () async {
          final ordered = [...opts.where(_tags.contains), ..._tags.where((t) => !opts.contains(t))];
          await ref
              .read(clinicProvider.notifier)
              .savePatient(_p.copyWith(impression: Impression(tags: ordered, note: _note.text.trim())));
          if (context.mounted) Navigator.pop(context);
        }),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
    ]);
  }
}

// ---------------- first diagnosis ----------------
Future<void> showFirstDxSheet(BuildContext context, String patientId) => showAppSheet(context, (_) => _FirstDxSheet(patientId));

class _FirstDxSheet extends ConsumerStatefulWidget {
  const _FirstDxSheet(this.patientId);
  final String patientId;
  @override
  ConsumerState<_FirstDxSheet> createState() => _FirstDxSheetState();
}

class _FirstDxSheetState extends ConsumerState<_FirstDxSheet> {
  late final Patient _p = ref.read(dataProvider).patient(widget.patientId)!;
  late final _text = TextEditingController(text: _p.firstDx.text);
  late String _date = _p.firstDx.date.isEmpty ? ymd(DateTime.now()) : _p.firstDx.date;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    return Col(gap: 14, children: [
      SheetTitle(l.t('أول تشخيص')),
      Field(l.t('التشخيص أول ما دخل العيادة'),
          child: AppInput(controller: _text, maxLines: null, minLines: 5, hint: l.t('اكتب أول تشخيص...'))),
      Field(l.t('التاريخ'), child: DateField(value: _date, onChanged: (v) => setState(() => _date = v))),
      ActionsRow(children: [
        Btn(l.t('حفظ'), kind: BtnKind.primary, onTap: () async {
          await ref.read(clinicProvider.notifier).savePatient(_p.copyWith(firstDx: FirstDx(text: _text.text.trim(), date: _date)));
          if (context.mounted) Navigator.pop(context);
        }),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
    ]);
  }
}

// ---------------- medical history ----------------
Future<void> showMedicalSheet(BuildContext context, String patientId) => showAppSheet(context, (_) => _MedicalSheet(patientId));

class _MedicalSheet extends ConsumerStatefulWidget {
  const _MedicalSheet(this.patientId);
  final String patientId;
  @override
  ConsumerState<_MedicalSheet> createState() => _MedicalSheetState();
}

class _MedicalSheetState extends ConsumerState<_MedicalSheet> {
  late final Patient _p = ref.read(dataProvider).patient(widget.patientId)!;
  late final List<MedicalCondition> _med = [..._p.conditions];
  late final _alerts = TextEditingController(text: _p.otherMedicalNotes);

  @override
  void dispose() {
    _alerts.dispose();
    super.dispose();
  }

  void _toggle(String k) => setState(() {
        final i = _med.indexWhere((m) => m.key == k);
        i >= 0 ? _med.removeAt(i) : _med.add(MedicalCondition(key: k, since: ymd(DateTime.now())));
      });

  void _upd(int i, MedicalCondition m) => _med[i] = m;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final l = ref.watch(l10nProvider);
    final conds = ref.watch(dataProvider).list(ListKeys.cond);
    return Col(gap: 14, children: [
      SheetTitle(l.t('التاريخ المرضي')),
      Field(l.t('الحالات الطبية'),
          child: ChipWrap(children: [
            for (final k in {...conds, ..._med.map((m) => m.key)})
              AppChip(l.med(k), on: _med.any((m) => m.key == k), onTap: () => _toggle(k)),
          ])),
      if (_med.isEmpty)
        Hint(l.t('اختار الحالات اللي عند المريض من فوق.'))
      else
        Col(gap: 10, children: [
          for (var i = 0; i < _med.length; i++)
            Container(
              key: ValueKey(_med[i].key),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: c.primary.withValues(alpha: .05),
                  border: Border.all(color: c.onSurface.withValues(alpha: .11))),
              child: Col(gap: 8, children: [
                Text(l.med(_med[i].key), style: TextStyle(color: c.error, fontWeight: FontWeight.w700, fontSize: 14.5)),
                if (_med[i].key == kPregnancy)
                  Field(l.t('شهر الحمل'),
                      child: AppInput(
                          value: _med[i].month,
                          number: true,
                          hint: l.t('1 إلى 9'),
                          onChanged: (v) => _upd(i, _med[i].copyWith(month: v.trim())))),
                Field(l.t('تفاصيل'),
                    child: AppInput(
                        value: _med[i].note,
                        hint: l.t(kCondHint[_med[i].key] ?? 'ملاحظات'),
                        onChanged: (v) => _upd(i, _med[i].copyWith(note: v)))),
                Field(l.t('أول تسجيل في العيادة'),
                    child: DateField(value: _med[i].since, onChanged: (v) => setState(() => _upd(i, _med[i].copyWith(since: v))))),
              ]),
            ),
        ]),
      Field(l.t('ملاحظات طبية أخرى (أدوية بياخدها، عمليات سابقة...)'),
          child: AppInput(controller: _alerts, maxLines: null, minLines: 3)),
      ActionsRow(children: [
        Btn(l.t('حفظ'), kind: BtnKind.primary, onTap: () async {
          await ref.read(clinicProvider.notifier).savePatient(_p.copyWith(
              conditions: [for (final m in _med) m.copyWith(note: m.note.trim())], otherMedicalNotes: _alerts.text.trim()));
          if (context.mounted) Navigator.pop(context);
        }),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
    ]);
  }
}
