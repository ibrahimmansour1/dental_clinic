import 'package:flutter/material.dart';
import '../../../domain/logic/schedule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/clinical.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../domain/entities/patient.dart';
import '../../../domain/logic/finance.dart';
import '../../../domain/logic/photo_holder.dart';
import '../../../domain/logic/teeth.dart';
import '../../providers/providers.dart';
import '../../sheets/case_sheets.dart';
import '../../sheets/patient_sheets.dart';
import '../../shell/app_page.dart';
import '../../shell/nav.dart';
import '../../widgets/case_widgets.dart';
import '../../widgets/photos.dart';
import '../../widgets/tooth_chart.dart';
import '../../widgets/ui.dart';

class PatientScreen extends ConsumerStatefulWidget {
  const PatientScreen({super.key, required this.patientId, this.initialTab});
  final String patientId;
  final String? initialTab;
  @override
  ConsumerState<PatientScreen> createState() => _PatientScreenState();
}

class _PatientScreenState extends ConsumerState<PatientScreen> {
  String? _tab;
  String? _docKind;
  bool _msel = false;
  final Set<String> _mset = {};
  final _mdx = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void dispose() {
    _mdx.dispose();
    super.dispose();
  }

  Future<void> _editPatient() async {
    final r = await showPatientForm(context, patientId: widget.patientId);
    if (r == 'deleted' && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _newCase({List<String> teeth = const []}) async {
    final id = await showNewCaseSheet(context, widget.patientId, preselected: teeth);
    if (id == null || !mounted) return;
    setState(() {
      _tab = 'cases';
      _mset.clear();
    });
    // planned work stays on the patient (the plan card shows it); started work opens the case
    if (ref.read(dataProvider).caseById(id)?.isPlanned ?? false) return;
    openCase(context, id, patientId: widget.patientId);
  }

  Future<void> _tooth(String id) async {
    if (_msel) {
      setState(() => _mset.contains(id) ? _mset.remove(id) : _mset.add(id));
      return;
    }
    final a = await showToothSheet(context, widget.patientId, id);
    if (!mounted) return;
    switch (a) {
      case OpenCaseAction(:final caseId):
        openCase(context, caseId, patientId: widget.patientId);
      case NewCaseAction(:final toothId):
        _newCase(teeth: [toothId]);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final p = d.patient(widget.patientId);
    if (p == null) return AppPage(title: l.t('المرضى'), children: [EmptyBox(l.t('المريض مش موجود.'))]);
    final cs = d.casesOf(p.id);
    final tab = _tab ?? 'dx';
    return AppPage(title: p.name, children: [
      _header(p),
      Seg3<String>(
        options: [('dx', l.t('التشخيص')), ('cases', l.casesTab(cs.length)), ('file', l.t('الملف'))],
        value: tab,
        onChanged: (v) => setState(() => _tab = v),
      ),
      ...switch (tab) {
        'file' => _fileTab(p),
        'dx' => _dxTab(p),
        _ => _casesTab(p),
      },
    ]);
  }

  Widget _header(Patient p) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final imp = p.impression;
    return AppCard(children: [
      Row(children: [
        Avatar(p.name, size: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Col(gap: 2, children: [
            Text(p.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.3)),
            Wrap(spacing: 12, runSpacing: 2, children: [
              Text(l.years(p.age), style: TextStyle(fontSize: 13.5, color: c.muted)),
              Text(l.genderLabel(p.gender), style: TextStyle(fontSize: 13.5, color: c.muted)),
              if (p.phone.isNotEmpty)
                GestureDetector(
                  onTap: () => ref.read(contactServiceProvider).call(p.phone),
                  child: Ltr(p.phone, style: TextStyle(fontSize: 13.5, color: c.accent)),
                ),
              if (p.clinic.isNotEmpty) Text(p.clinic, style: TextStyle(fontSize: 13.5, color: c.muted)),
            ]),
          ]),
        ),
        Btn(l.t('تعديل'), small: true, onTap: _editPatient),
      ]),
      if (noShowCount(d, p.id) > 0)
        Wrap(spacing: 6, children: [Tag(l.missedVisits(noShowCount(d, p.id)), kind: TagKind.neg)]),
      if (p.conditions.isNotEmpty && d.feature('medical'))
        Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(l.t('طبي'), style: TextStyle(fontSize: 12, color: c.muted, fontWeight: FontWeight.w600)),
          for (final m in p.conditions)
            Tag('${l.med(m.key)}${m.key == kPregnancy && m.month.isNotEmpty ? ' · ${l.pregnancyMonth(m.month)}' : ''}',
                kind: TagKind.neg),
        ]),
      if (d.feature('impression'))
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [mix(c.accent, c.surface, 12), c.surface]),
            border: Border.all(color: mix(c.accent, c.line, 28)),
          ),
          child: Col(gap: 8, children: [
            Row(children: [
              Expanded(
                  child: Text(l.t('انطباعي عن المريض'),
                      style: TextStyle(fontSize: 14, color: c.accent, fontWeight: FontWeight.w700))),
              GestureDetector(
                onTap: () => showImpressionSheet(context, p.id),
                child: Text(l.t(imp.isEmpty ? '+ إضافة' : 'تعديل'),
                    style: TextStyle(color: c.accent, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ]),
            if (imp.isEmpty) Hint(l.t('لسه ما سجلتش انطباعك عن المريض ده.')),
            if (imp.tags.isNotEmpty) impressionTags(p, l),
            if (imp.note.isNotEmpty) Text(imp.note, style: const TextStyle(fontSize: 14)),
          ]),
        ),
    ]);
  }

  List<Widget> _fileTab(Patient p) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final kinds = d.list(ListKeys.pdoc);
    final kind = _docKind != null && kinds.contains(_docKind) ? _docKind! : (kinds.isEmpty ? 'أخرى' : kinds.first);
    final holder = PatientDocs(p.id);
    Widget cond(String title, List<String> lines) => Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: c.surface2,
            borderRadius: BorderRadius.circular(12),
            border: BorderDirectional(start: BorderSide(color: c.danger, width: 4)),
          ),
          child: Col(gap: 2, children: [
            Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
            for (final x in lines) Text(x, style: TextStyle(fontSize: 13, color: c.muted)),
          ]),
        );
    final med = [
      for (final m in p.conditions)
        cond('${l.med(m.key)}${m.key == kPregnancy && m.month.isNotEmpty ? ' · ${l.pregnancyMonthLong(m.month)}' : ''}', [
          if (m.note.isNotEmpty) m.note,
          if (parseLocal(m.since) != null) l.firstRecorded(l.dShort(parseLocal(m.since)!)),
        ]),
      if (p.otherMedicalNotes.isNotEmpty) cond(l.t('ملاحظات طبية أخرى'), [p.otherMedicalNotes]),
    ];
    return [
      AppCard(
        title: l.t('بيانات المريض'),
        action: Btn(l.t('تعديل'), small: true, onTap: _editPatient),
        children: [
          KvGrid([
            (l.t('العمر'), l.years(p.age), false),
            (l.t('النوع'), l.genderLabel(p.gender), false),
            (l.t('التليفون'), p.phone.isEmpty ? '—' : p.phone, true),
            (l.t('الرقم القومي'), p.nationalId.isEmpty ? '—' : p.nationalId, true),
            (l.t('العيادة'), p.clinic.isEmpty ? '—' : p.clinic, false),
            (l.t('أول زيارة'), l.dShort(DateTime.fromMillisecondsSinceEpoch(p.createdAt)), false),
            if (parseLocal(p.birth) != null) (l.t('تاريخ الميلاد'), '${l.dShort(parseLocal(p.birth)!)} ${parseLocal(p.birth)!.year}', false),
            if (p.address.isNotEmpty) (l.t('العنوان'), p.address, false),
            if (p.guardian.isNotEmpty) (l.t('ولي الأمر'), p.guardian, false),
            if (p.guardianPhone.isNotEmpty) (l.t('تليفون ولي الأمر'), p.guardianPhone, true),
            if (p.referral.isNotEmpty) (l.t('عرف العيادة منين؟'), p.referral, false),
          ]),
        ],
      ),
      if (d.feature('medical'))
        AppCard(
          title: l.t('التاريخ المرضي'),
          action: Btn(l.t('تعديل'), small: true, onTap: () => showMedicalSheet(context, p.id)),
          children: [
            if (med.isEmpty)
              Hint(l.t('مفيش أمراض مسجلة. اضغط تعديل لو المريض عنده سكر أو ضغط أو حامل أو حساسية.'))
            else
              Col(gap: 8, children: med),
          ],
        ),
      if (d.feature('pdocs'))
        AppCard(title: l.t('وثائق المريض'), children: [
          Hint(l.t('البطاقة والإمضاءات والموافقات والتقارير.')),
          Field(l.t('نوع الوثيقة اللي هتضيفها'),
              child: ChipWrap(children: [
                for (final k in kinds) AppChip(l.t(k), on: k == kind, onTap: () => setState(() => _docKind = k)),
              ])),
          PhotoGrid(
            photos: p.documents,
            captionOf: (x) => l.t(x.stage),
            addLabel: l.t('إضافة وثيقة'),
            onAdd: () => addPhotosFlow(context, ref, holder, kind),
            onOpen: (x) => PhotoViewer.openHolder(context, ref, holder, x, l.t(x.stage)),
          ),
        ]),
    ];
  }

  List<Widget> _dxTab(Patient p) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final fd = p.firstDx;
    final ctl = ref.read(clinicProvider.notifier);
    final open = d.casesOf(p.id).where((x) => !x.isDone && !x.isPlanned).toList();
    return [
      AppCard(title: l.t('خريطة الأسنان'), children: [
        Row(children: [
          Expanded(child: Hint(l.t('اضغط على أي سن لتسجيل حالته وتشخيصه'))),
          Seg<String>(
            options: [('adult', l.t('بالغ')), ('child', l.t('أطفال'))],
            value: p.dentition,
            onChanged: (v) {
              setState(() => _mset.clear());
              ctl.savePatient(p.copyWith(dentition: v));
            },
          ),
        ]),
        ChipWrap(children: [
          AppChip(l.t('تحديد أكتر من سن'), on: _msel, onTap: () => setState(() {
                _msel = !_msel;
                _mset.clear();
                _mdx.clear();
              })),
        ]),
        ToothChart(patient: p, selected: _msel ? _mset : null, onTap: _tooth),
        if (_msel) _multiPanel(p),
        const ChartLegend(),
      ]),
      if (open.isNotEmpty)
        AppCard(title: l.t('شغل شغّال'), children: [
          for (final x in open) CaseCard(x),
          for (final x in open)
            Btn('${l.t('ابدأ الزيارة')} · ${l.typeLabel(x.type)}',
                kind: BtnKind.primary,
                icon: const Icon(Icons.play_arrow_rounded),
                onTap: () => openCase(context, x.id, patientId: p.id, startVisit: true)),
        ]),
      if (d.feature('firstdx'))
        AppCard(
          title: l.t('أول تشخيص (أول مرة دخل العيادة)'),
          action: Btn(l.t(fd.text.isNotEmpty ? 'تعديل' : '+ إضافة'), small: true, onTap: () => showFirstDxSheet(context, p.id)),
          children: [
            if (fd.text.isEmpty)
              Hint(l.t('لسه ما اتسجلش أول تشخيص.'))
            else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: context.c.surface2, borderRadius: BorderRadius.circular(12)),
                child: Text(fd.text, style: const TextStyle(fontSize: 14.5)),
              ),
              if (parseLocal(fd.date) != null) Hint(l.onDate(l.dShort(parseLocal(fd.date)!))),
            ],
          ],
        ),
    ];
  }

  Widget _multiPanel(Patient p) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final ctl = ref.read(clinicProvider.notifier);
    final n = _mset.length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: c.accentSoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: mix(c.accent, c.line, 30))),
      child: Col(gap: 10, children: [
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.spaceBetween, children: [
          Text(n > 0 ? l.selectedTeeth(n) : l.t('اضغط على الأسنان اللي عايز تحدد حالتها مع بعض'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Btn(l.t('تحديد الكل'), small: true, onTap: () => setState(() => _mset.addAll(allTeeth(child: p.isChild)))),
            if (n > 0) ...[
              const SizedBox(width: 6),
              Btn(l.t('مسح التحديد'), small: true, onTap: () => setState(_mset.clear)),
            ],
          ]),
        ]),
        if (n > 0) ...[
          Field(l.t('حالة الأسنان المختارة (بتتطبق على كلها)'),
              child: ChipWrap(children: [
                for (final k in kToothStatus.keys)
                  AppChip(l.statusLabel(k), onTap: () async {
                    final dx = _mdx.text.trim();
                    final teeth = [..._mset];
                    await ctl.setTeeth(p.id, teeth, status: k, dx: dx.isEmpty ? null : dx);
                    setState(() {
                      _mset.clear();
                      _mdx.clear();
                    });
                    if (mounted) toast(context, l.teethSet(teeth.length, l.statusLabel(k)));
                  }),
              ])),
          Field(l.t('تشخيص للأسنان دي (اختياري)'),
              child: AppInput(controller: _mdx, maxLines: null, minLines: 2, hint: l.t('مثال: تسوس عميق، محتاج حشو عصب...'))),
          ActionsRow(children: [
            Btn(l.t('+ إجراء للأسنان دي'), kind: BtnKind.primary, onTap: () => _newCase(teeth: [..._mset])),
            Btn(l.t('حفظ التشخيص بس'), onTap: () async {
              final dx = _mdx.text.trim();
              if (dx.isEmpty) return toast(context, l.t('اكتب التشخيص الأول.'));
              final teeth = [..._mset];
              await ctl.setTeeth(p.id, teeth, dx: dx);
              setState(() {
                _mset.clear();
                _mdx.clear();
              });
              if (mounted) toast(context, l.dxSavedOn(teeth.length));
            }),
          ]),
          Hint(l.t('بعد ما تطبّق حالة، التحديد بيتمسح وتقدر تختار مجموعة تانية.')),
        ],
      ]),
    );
  }

  List<Widget> _casesTab(Patient p) {
    final l = ref.watch(l10nProvider);
    final all = ref.watch(dataProvider).casesOf(p.id);
    final plan = all.where((x) => x.isPlanned).toList();
    final cs = all.where((x) => !x.isPlanned).toList();
    final c = context.c;
    final tot = cs.fold(0.0, (s, x) => s + x.total);
    final paid = cs.fold(0.0, (s, x) => s + paidOf(x));
    final rem = cs.fold(0.0, (s, x) => s + remainingOf(x));
    return [
      Tiles([
        TileData(l.t('الاتفاق الكلي'), l.money(tot)),
        TileData(l.t('المدفوع'), l.money(paid), kind: TileKind.good),
        TileData(l.t('المتبقي'), l.money(rem), kind: TileKind.rem),
      ]),
      if (plan.isNotEmpty)
        AppCard(
          title: l.t('خطة العلاج'),
          action: Pill('${l.t('إجمالي الخطة')}: ${l.money(plan.fold(0.0, (s, x) => s + x.total))}'),
          children: [
            for (final x in plan)
              Row(children: [
                Expanded(
                  child: Col(gap: 2, children: [
                    Text(l.typeLabel(x.type), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    Text([if (x.teeth.isNotEmpty) l.teethText(x.teeth), l.money(x.total)].join(' · '),
                        style: TextStyle(fontSize: 13, color: c.muted)),
                  ]),
                ),
                Btn(l.t('ابدأ'),
                    small: true,
                    kind: BtnKind.primary,
                    onTap: () => openCase(context, x.id, patientId: p.id, startVisit: true)),
              ]),
          ],
        ),
      SecHeader(
          title: l.t('الحالات والإجراءات'),
          action: Btn(l.t('+ إجراء جديد'), small: true, kind: BtnKind.primary, onTap: () => _newCase())),
      if (cs.isEmpty)
        EmptyBox(l.t('مفيش إجراءات لسه. اضغط على سن في خريطة التشخيص أو «+ إجراء جديد».'))
      else
        Col(gap: 10, children: [for (final x in cs) CaseCard(x)]),
    ];
  }
}
