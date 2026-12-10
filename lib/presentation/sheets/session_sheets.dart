import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/clinical.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../domain/entities/clinic_extras.dart';
import '../../domain/entities/common.dart';
import '../../domain/entities/dental_case.dart';
import '../../domain/logic/medical_alerts.dart';
import '../../domain/logic/stages.dart';
import '../providers/providers.dart';
import '../widgets/photos.dart';
import '../widgets/pickers.dart';
import '../widgets/ui.dart';
import 'patient_sheets.dart';

// ======================= session =======================
Future<void> showSessionSheet(BuildContext context, String caseId, {String? sessionId}) =>
    showAppSheet(context, (_) => _SessionSheet(caseId: caseId, sessionId: sessionId));

class _SessionSheet extends ConsumerStatefulWidget {
  const _SessionSheet({required this.caseId, this.sessionId});
  final String caseId;
  final String? sessionId;
  @override
  ConsumerState<_SessionSheet> createState() => _SessionSheetState();
}

class _SessionSheetState extends ConsumerState<_SessionSheet> {
  late final DentalCase _c = ref.read(dataProvider).caseById(widget.caseId)!;
  late final Session? _s = widget.sessionId == null ? null : _c.sessions.where((x) => x.id == widget.sessionId).firstOrNull;
  late String _date = _s?.date ?? ymd(DateTime.now());
  // New visit: pre-select the next required step so the common case is one tap on Save.
  late final Set<String> _steps = {...?_s?.steps, if (_s == null) ..._nextStep()};
  late final _notes = TextEditingController(text: _s?.notes ?? '');
  late final _mins = TextEditingController(text: (_s?.minutes ?? 0) > 0 ? '${_s!.minutes}' : '');
  late final _paid = TextEditingController(text: (_s?.paid ?? 0) > 0 ? _fmt(_s!.paid) : '');
  late final List<MaterialCost> _mats = [...?_s?.materials];
  final _matName = TextEditingController(), _matAmt = TextEditingController();
  final _matFocus = FocusNode();
  late String _asst;
  late String _next = _s?.next ?? '';

  double _remainingExcludingThis() {
    final others = _c.sessions.where((x) => x.id != _s?.id).fold(0.0, (a, x) => a + x.paid);
    final r = _c.total - others;
    return r > 0 ? r : 0;
  }

  Set<String> _nextStep() {
    if (_c.isDone) return {};
    final done = doneMap(_c);
    for (final x in stepsOf(_c.type)) {
      if (!x.optional && !done.containsKey(x.id)) return {x.id};
    }
    return {};
  }

  static String _fmt(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  @override
  void initState() {
    super.initState();
    final st = ref.read(settingsProvider);
    _asst = _s?.assistant ??
        (_c.sessions.isNotEmpty ? sortedSessions(_c).last.assistant : (st.assistants.isNotEmpty ? st.assistants.first : ''));
  }

  @override
  void dispose() {
    for (final x in [_notes, _mins, _paid, _matName, _matAmt]) {
      x.dispose();
    }
    _matFocus.dispose();
    super.dispose();
  }

  bool _addMaterial({bool silent = false}) {
    final n = _matName.text.trim();
    if (n.isEmpty) {
      if (!silent) toast(context, ref.read(l10nProvider).t('اكتب اسم البند.'));
      return false;
    }
    setState(() {
      _mats.add(MaterialCost(id: newId(), name: n, amount: parseNum(_matAmt.text) ?? 0));
      _matName.clear();
      _matAmt.clear();
    });
    return true;
  }

  Future<void> _save() async {
    final l = ref.read(l10nProvider);
    if (_date.isEmpty) return toast(context, l.t('اكتب تاريخ الجلسة.'));
    _addMaterial(silent: true);
    final st = stepsOf(_c.type);
    final s = Session(
      id: _s?.id ?? newId(),
      date: _date,
      steps: [for (final x in st) if (_steps.contains(x.id)) x.id],
      notes: _notes.text.trim(),
      minutes: int.tryParse(_mins.text.trim()) ?? 0,
      paid: parseNum(_paid.text) ?? 0,
      assistant: _asst,
      next: _next,
      materials: [..._mats],
    );
    final r = await ref.read(clinicProvider.notifier).saveSession(_c.id, s);
    if (!mounted) return;
    Navigator.pop(context);
    toast(
        context,
        l.t(r.autoCompleted
            ? 'خلصت كل المراحل، والحالة بقت مكتملة.'
            : s.next.isNotEmpty
                ? 'اتحفظت الجلسة والميعاد ظهر في اليوم.'
                : 'اتحفظت الجلسة.'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final st = stepsOf(_c.type);
    final others = doneMap(_c, exceptSessionId: _s?.id ?? '__new__');
    final showMins = d.feature('mins');
    final names = <String>{for (final k in d.cases) for (final s in k.sessions) for (final m in s.materials) m.name}.toList();

    return Col(gap: 14, children: [
      SheetTitle(l.t(_s != null ? 'تعديل الجلسة' : 'جلسة جديدة')),
      if (d.patient(_c.patientId) case final pt?) MedicalAlertBanner(medicalAlerts(pt, caseType: _c.type, steps: _steps), l),
      Field(l.t('تاريخ الجلسة'), child: DateField(value: _date, onChanged: (v) => setState(() => _date = v))),
      if (st.isNotEmpty)
        Field(l.t('اللي اتعمل في الجلسة دي'),
            child: ChipWrap(children: [
              for (var i = 0; i < st.length; i++)
                AppChip(
                  '${l.stepLabel(st[i])}${others.containsKey(st[i].id) ? ' ${l.doneInSession(others[st[i].id]!)}' : ''}',
                  dot: c.stepColor(i, st.length),
                  suffix: st[i].optional ? l.t('اختياري') : null,
                  on: _steps.contains(st[i].id),
                  onTap: others.containsKey(st[i].id)
                      ? null
                      : () => setState(() => _steps.contains(st[i].id) ? _steps.remove(st[i].id) : _steps.add(st[i].id)),
                ),
            ])),
      Field(l.t('ملاحظات الجلسة'), child: AppInput(controller: _notes, maxLines: null, minLines: 3, hint: l.t('تفاصيل إضافية...'))),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (showMins) ...[
          Expanded(child: Field(l.t('الوقت المستغرق (دقيقة)'), child: AppInput(controller: _mins, number: true, hint: '0'))),
          const SizedBox(width: 10),
        ],
        Expanded(child: Field(l.t('المبلغ المدفوع (ج.م)'), child: AppInput(controller: _paid, number: true, decimal: true, hint: '0'))),
      ]),
      if (_remainingExcludingThis() > 0)
        ChipWrap(children: [
          AppChip('${l.t('دفع المتبقي')} · ${l.money(_remainingExcludingThis())}',
              mini: true, onTap: () => setState(() => _paid.text = _fmt(_remainingExcludingThis()))),
        ]),
      if (showMins)
        ChipWrap(children: [
          for (final m in d.list(ListKeys.mins)) AppChip(l.minsChip(m), mini: true, onTap: () => setState(() => _mins.text = m)),
        ]),
      if (d.statsOn)
        Field(l.t('الخامات المستخدمة في الجلسة'),
            child: Col(gap: 8, children: [
              if (_mats.isEmpty) Hint(l.t('لسه ما سجلتش خامات للجلسة دي.')),
              for (var i = 0; i < _mats.length; i++)
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
                  decoration: BoxDecoration(
                      color: c.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
                  child: Row(children: [
                    Expanded(child: Text(_mats[i].name)),
                    Text(l.mny(_mats[i].amount), style: const TextStyle(fontWeight: FontWeight.w700)),
                    IconButton(
                      onPressed: () => setState(() => _mats.removeAt(i)),
                      icon: Icon(Icons.close, color: c.danger),
                      tooltip: l.deleteX(_mats[i].name),
                    ),
                  ]),
                ),
              Row(children: [
                Expanded(
                  child: RawAutocomplete<String>(
                    textEditingController: _matName,
                    focusNode: _matFocus,
                    optionsBuilder: (v) => v.text.isEmpty ? const [] : names.where((n) => n.contains(v.text) && n != v.text),
                    fieldViewBuilder: (ctx, ctl, fn, _) => TextField(
                      controller: ctl,
                      focusNode: fn,
                      decoration: InputDecoration(hintText: l.t('اسم البند (كومبوزيت، فايلات...)')),
                    ),
                    optionsViewBuilder: (ctx, onSel, opts) => Align(
                      alignment: AlignmentDirectional.topStart,
                      child: Material(
                        elevation: 4,
                        color: c.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 200, maxWidth: 260),
                          child: ListView(padding: EdgeInsets.zero, shrinkWrap: true, children: [
                            for (final o in opts) ListTile(dense: true, title: Text(o), onTap: () => onSel(o)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 88, child: AppInput(controller: _matAmt, number: true, decimal: true, hint: l.t('السعر'))),
                const SizedBox(width: 8),
                Btn(l.t('إضافة'), small: true, kind: BtnKind.primary, onTap: _addMaterial),
              ]),
            ])),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Field(l.t('المساعد'),
              child: AppDropdown(
                  items: d.settings.assistants, value: _asst, blank: l.t('بدون'), onChanged: (v) => setState(() => _asst = v))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Field(l.t('الميعاد القادم (اختياري)'), child: DateTimeField(value: _next, onChanged: (v) => setState(() => _next = v))),
        ),
      ]),
      ActionsRow(children: [
        Btn(l.t('حفظ الجلسة'), kind: BtnKind.primary, onTap: _save),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
      if (_s != null)
        Btn(l.t('حذف الجلسة'), kind: BtnKind.link, onTap: () async {
          if (await confirmSheet(context, ref, l.t('تحذف الجلسة دي؟'), l.t('احذف'))) {
            await ref.read(clinicProvider.notifier).deleteSession(_c.id, _s.id);
            if (context.mounted) Navigator.pop(context);
          }
        }),
    ]);
  }
}

// ======================= complication / event =======================
List<String> eventTypesFor(String caseType, List<String> Function(String) list) => caseType == CaseTypes.rct
    ? list(ListKeys.evtRct)
    : caseType == CaseTypes.extraction
        ? list(ListKeys.evtExt)
        : kEvtDefault;

Future<void> showEventSheet(BuildContext context, String caseId, {String? eventId}) =>
    showAppSheet(context, (_) => _EventSheet(caseId: caseId, eventId: eventId));

class _EventSheet extends ConsumerStatefulWidget {
  const _EventSheet({required this.caseId, this.eventId});
  final String caseId;
  final String? eventId;
  @override
  ConsumerState<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends ConsumerState<_EventSheet> {
  late final DentalCase _c = ref.read(dataProvider).caseById(widget.caseId)!;
  late final CaseEvent? _orig = widget.eventId == null ? null : _c.events.where((x) => x.id == widget.eventId).firstOrNull;
  late CaseEvent _e;
  late final _detail = TextEditingController(text: _orig?.detail ?? '');
  late final _handling = TextEditingController(text: _orig?.handling ?? '');
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final d = ref.read(dataProvider);
    final types = eventTypesFor(_c.type, d.list);
    _e = _orig ??
        CaseEvent(
          id: newId(),
          type: types.first,
          tooth: _c.teeth.isEmpty ? '' : _c.teeth.first,
          outcome: d.list(ListKeys.evtOut).isEmpty ? '' : d.list(ListKeys.evtOut).first,
          ts: DateTime.now().millisecondsSinceEpoch,
        );
  }

  @override
  void dispose() {
    _detail.dispose();
    _handling.dispose();
    super.dispose();
  }

  CaseEvent get _form => _e.copyWith(detail: _detail.text.trim(), handling: _handling.text.trim());

  Future<void> _save() async {
    _saved = true;
    await ref.read(clinicProvider.notifier).saveEvent(_c.id, _form);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, ref.read(l10nProvider).t('اتحفظت المضاعفة.'));
  }

  /// Closing without "Save": a new draft with photos is kept (prototype rule), an empty one leaves nothing;
  /// an existing event keeps photo changes.
  void _onClose() {
    if (_saved) return;
    final ctl = ref.read(clinicProvider.notifier);
    final hasPhotos = _e.before.isNotEmpty || _e.after.isNotEmpty;
    if (_orig == null) {
      if (hasPhotos) ctl.saveEvent(_c.id, _form);
    } else if (!identical(_e.before, _orig.before) || !identical(_e.after, _orig.after)) {
      ctl.saveEvent(_c.id, _orig.copyWith(before: _e.before, after: _e.after));
    }
  }

  Future<void> _addPhotos(bool after) async {
    final imgs = await pickImages(context, ref);
    if (imgs.isEmpty) return;
    final refs = await ref.read(clinicProvider.notifier).storePhotos(imgs, after ? Stages.evAfter : Stages.evBefore);
    if (!mounted) return;
    setState(() => _e = after ? _e.copyWith(after: [..._e.after, ...refs]) : _e.copyWith(before: [..._e.before, ...refs]));
    toast(context, ref.read(l10nProvider).savedPhotos(refs.length, ref.read(syncProvider).online));
  }

  void _open(PhotoRef x, bool after) {
    final l = ref.read(l10nProvider);
    PhotoViewer.open(
      context,
      ref,
      photo: x,
      title: l.t(after ? 'بعد' : 'قبل'),
      onSaveNote: (n) => setState(() {
        List<PhotoRef> upd(List<PhotoRef> a) => [for (final y in a) y.id == x.id ? y.copyWith(note: n) : y];
        _e = after ? _e.copyWith(after: upd(_e.after)) : _e.copyWith(before: upd(_e.before));
      }),
      onDelete: () async {
        setState(() => _e = after
            ? _e.copyWith(after: _e.after.where((y) => y.id != x.id).toList())
            : _e.copyWith(before: _e.before.where((y) => y.id != x.id).toList()));
        await ref.read(clinicProvider.notifier).discardMedia([x.id]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final types = {...eventTypesFor(_c.type, d.list), if (_e.type.isNotEmpty) _e.type}.toList();
    final outs = {...d.list(ListKeys.evtOut), if (_e.outcome.isNotEmpty) _e.outcome}.toList();
    final canals = (_c.canals[_e.tooth] ?? const <Canal>[]).map((x) => x.name).toList();
    Widget grid(bool after) => PhotoGrid(
          photos: after ? _e.after : _e.before,
          columns: 2,
          addLabel: l.t(after ? 'صورة بعد' : 'صورة قبل'),
          onAdd: () => _addPhotos(after),
          onOpen: (x) => _open(x, after),
        );
    return PopScope(
      onPopInvokedWithResult: (_, _) => _onClose(),
      child: Col(gap: 14, children: [
        SheetTitle(l.t(_orig == null ? 'مضاعفة أو ملاحظة خاصة' : 'تعديل المضاعفة')),
        Field(l.t('النوع'),
            child: ChipWrap(children: [
              for (final t in types) AppChip(l.med(t), on: _e.type == t, onTap: () => setState(() => _e = _e.copyWith(type: t))),
            ])),
        if (_c.teeth.isNotEmpty)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Field(l.t('السن'),
                  child: AppDropdown(
                    items: _c.teeth,
                    value: _e.tooth,
                    labelOf: l.toothShort,
                    onChanged: (v) => setState(() => _e = _e.copyWith(tooth: v, canal: '')),
                  )),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Field(l.t('القناة'),
                  child: AppDropdown(
                    key: ValueKey(_e.tooth),
                    items: canals,
                    value: _e.canal,
                    blank: l.t('غير محددة'),
                    labelOf: l.med,
                    onChanged: (v) => setState(() => _e = _e.copyWith(canal: v)),
                  )),
            ),
          ]),
        Field(l.t('التفاصيل (نوع ومقاس الفايل، مكان الليدج...)'), child: AppInput(controller: _detail)),
        Field(l.t('صور قبل وبعد'),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Field(l.t('قبل'), child: grid(false))),
              const SizedBox(width: 10),
              Expanded(child: Field(l.t('بعد'), child: grid(true))),
            ])),
        Field(l.t('إزاي اتعاملنا معاها'),
            child: AppInput(controller: _handling, maxLines: null, minLines: 3, hint: l.s('الطريقة اللي عدّيتها بيها...', 'How you got past it…'))),
        Field(l.t('النتيجة'),
            child: ChipWrap(children: [
              for (final o in outs) AppChip(l.med(o), on: _e.outcome == o, onTap: () => setState(() => _e = _e.copyWith(outcome: o))),
            ])),
        ActionsRow(children: [
          Btn(l.t('حفظ'), kind: BtnKind.primary, onTap: _save),
          Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
        ]),
        if (_orig != null)
          Btn(l.t('حذف'), kind: BtnKind.link, onTap: () async {
            if (await confirmSheet(context, ref, l.t('تحذف المضاعفة دي بصورها؟'), l.t('احذف'))) {
              _saved = true;
              await ref.read(clinicProvider.notifier).deleteEvent(_c.id, _orig.id);
              await ref.read(clinicProvider.notifier).discardMedia(
                  [..._e.before, ..._e.after].map((x) => x.id).where((id) => ![..._orig.before, ..._orig.after].any((y) => y.id == id)));
              if (context.mounted) Navigator.pop(context);
            }
          }),
      ]),
    );
  }
}

// ======================= campaign (ad) =======================
/// Returns 'deleted' when the ad was removed.
Future<String?> showCampaignSheet(BuildContext context, {String? campaignId, String? linkCaseId}) =>
    showAppSheet<String>(context, (_) => _CampaignSheet(campaignId: campaignId, linkCaseId: linkCaseId));

class _CampaignSheet extends ConsumerStatefulWidget {
  const _CampaignSheet({this.campaignId, this.linkCaseId});
  final String? campaignId, linkCaseId;
  @override
  ConsumerState<_CampaignSheet> createState() => _CampaignSheetState();
}

class _CampaignSheetState extends ConsumerState<_CampaignSheet> {
  late final Campaign? _a = widget.campaignId == null ? null : ref.read(dataProvider).campaign(widget.campaignId!);
  late final _name = TextEditingController(text: _a?.name ?? '');
  late final _spend = TextEditingController(text: _a == null ? '' : '${_a.spend.round()}');
  late final _note = TextEditingController(text: _a?.note ?? '');
  late String _date = _a?.date.isNotEmpty == true ? _a!.date : ymd(DateTime.now());

  @override
  void dispose() {
    _name.dispose();
    _spend.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(l10nProvider);
    return Col(gap: 14, children: [
      SheetTitle(l.t(_a != null ? 'تعديل الإعلان' : 'إعلان جديد')),
      Field(l.t('اسم الإعلان'), child: AppInput(controller: _name, hint: l.t('مثال: إعلان فيسبوك للتبييض'))),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Field(l.t('تكلفة الإعلان (ج.م)'), child: AppInput(controller: _spend, number: true, decimal: true, hint: '0'))),
        const SizedBox(width: 10),
        Expanded(child: Field(l.t('تاريخ الإعلان'), child: DateField(value: _date, onChanged: (v) => setState(() => _date = v)))),
      ]),
      Field(l.t('ملاحظات'), child: AppInput(controller: _note, hint: l.t('المنصة، الفترة، العرض...'))),
      ActionsRow(children: [
        Btn(l.t('حفظ'), kind: BtnKind.primary, onTap: () async {
          final nm = _name.text.trim();
          if (nm.isEmpty) return toast(context, l.t('اكتب اسم الإعلان.'));
          final a = (_a ?? Campaign(id: newId(), name: nm))
              .copyWith(name: nm, spend: parseNum(_spend.text) ?? 0, date: _date, note: _note.text.trim());
          await ref.read(clinicProvider.notifier).saveCampaign(a, linkCaseId: _a == null ? widget.linkCaseId : null);
          if (!context.mounted) return;
          Navigator.pop(context);
          toast(context, l.t('اتحفظ الإعلان.'));
        }),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
      if (_a != null)
        Btn(l.t('حذف الإعلان'), kind: BtnKind.link, onTap: () async {
          if (await confirmSheet(context, ref, l.t('تحذف الإعلان ده؟ الحالات المربوطة بيه هتبقى من غير إعلان.'), l.t('احذف الإعلان'))) {
            await ref.read(clinicProvider.notifier).deleteCampaign(_a.id);
            if (context.mounted) Navigator.pop(context, 'deleted');
          }
        }),
    ]);
  }
}
