import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/patient.dart';
import '../../domain/logic/schedule.dart';
import '../providers/providers.dart';
import '../widgets/pickers.dart';
import '../widgets/ui.dart';

const kBookingReasons = ['كشف', 'استشارة', 'متابعة', 'تنظيف', 'تركيب', 'أخرى'];
const kBookingMinutes = [15, 30, 45, 60, 90];

/// Book a new appointment (a consultation, a check-up, a new patient...) or edit / cancel one.
Future<void> showBookingSheet(BuildContext context, {String? bookingId, String? patientId, DateTime? day, DateTime? at}) =>
    showAppSheet(context, (_) => _BookingSheet(bookingId: bookingId, patientId: patientId, day: day, at: at));

class _BookingSheet extends ConsumerStatefulWidget {
  const _BookingSheet({this.bookingId, this.patientId, this.day, this.at});
  final String? bookingId, patientId;
  final DateTime? day;

  /// Exact start (e.g. a tapped hour on the timeline); wins over [day].
  final DateTime? at;
  @override
  ConsumerState<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends ConsumerState<_BookingSheet> {
  late final Booking? _b = widget.bookingId == null ? null : ref.read(dataProvider).booking(widget.bookingId!);
  final _q = TextEditingController(), _newName = TextEditingController(), _newPhone = TextEditingController();
  final _note = TextEditingController();
  String? _pid;
  bool _newPatient = false;
  String _reason = kBookingReasons.first;
  int _mins = 30;
  late String _at;

  @override
  void initState() {
    super.initState();
    final b = _b;
    if (b != null) {
      _pid = b.patientId;
      _reason = b.reason.isEmpty ? kBookingReasons.first : b.reason;
      _mins = b.minutes;
      _at = b.at;
      _note.text = b.note;
    } else {
      _pid = widget.patientId;
      final now = DateTime.now();
      final d = widget.at ?? widget.day ?? now;
      final sameDay = ymd(d) == ymd(now);
      // today: the next full hour; another day: 9:00
      _at = widget.at != null
          ? isoLocal(widget.at!)
          : isoLocal(sameDay ? DateTime(now.year, now.month, now.day, now.hour + 1) : DateTime(d.year, d.month, d.day, 9));
    }
  }

  @override
  void dispose() {
    for (final c in [_q, _newName, _newPhone, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = ref.read(l10nProvider);
    final at = parseLocal(_at);
    if (at == null) return toast(context, l.t('اختار ميعاد.'));
    final ctl = ref.read(clinicProvider.notifier);
    var pid = _pid;
    if (_b == null && _newPatient) {
      final name = _newName.text.trim();
      if (name.isEmpty) return toast(context, l.t('اكتب اسم المريض.'));
      pid = await ctl.addQuickPatient(name, _newPhone.text.trim());
    }
    if (pid == null) return toast(context, l.t('اختار المريض الأول.'));
    final base = _b ?? Booking(id: newId(), patientId: pid, at: _at, createdAt: DateTime.now().millisecondsSinceEpoch);
    await ctl.saveBooking(base.copyWith(patientId: pid, at: _at, minutes: _mins, reason: _reason, note: _note.text.trim()));
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, l.t('اتحجز الميعاد.'));
  }

  Future<void> _status(String st, String msg) async {
    await ref.read(clinicProvider.notifier).setBookingStatus(_b!.id, st);
    if (!mounted) return;
    Navigator.pop(context);
    toast(context, ref.read(l10nProvider).t(msg));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = ref.watch(l10nProvider);
    final d = ref.watch(dataProvider);
    final at = parseLocal(_at);
    final conflicts = at == null
        ? <ScheduleItem>[]
        : scheduleConflicts(d, at, _mins, exceptBookingId: _b?.id);
    final q = _q.text.trim().toLowerCase();
    final matches = (d.patients.where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.phone.contains(q)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
        .take(6)
        .toList();
    final picked = _pid == null ? null : d.patient(_pid!);

    return Col(gap: 14, children: [
      SheetTitle(l.t(_b != null ? 'تعديل الحجز' : 'حجز ميعاد')),
      if (_b != null || (widget.patientId != null && picked != null))
        Field(l.t('المريض'), child: Text(picked?.name ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))
      else ...[
        Field(l.t('المريض'),
            child: Col(gap: 8, children: [
              if (!_newPatient) ...[
                AppInput(controller: _q, hint: l.t('ابحث باسم المريض أو تليفونه'), onChanged: (_) => setState(() {})),
                ChipWrap(children: [
                  for (final Patient p in matches) AppChip(p.name, on: _pid == p.id, onTap: () => setState(() => _pid = p.id)),
                  AppChip(l.t('+ مريض جديد'), onTap: () => setState(() {
                        _newPatient = true;
                        _pid = null;
                      })),
                ]),
              ] else ...[
                AppInput(controller: _newName, hint: l.t('الاسم'), autofocus: true),
                AppInput(controller: _newPhone, hint: l.t('رقم التليفون'), phone: true, ltr: true),
                Btn(l.t('اختار مريض موجود'), small: true, kind: BtnKind.link, onTap: () => setState(() => _newPatient = false)),
              ],
            ])),
      ],
      Field(l.t('سبب الزيارة'),
          child: ChipWrap(children: [
            for (final r in kBookingReasons) AppChip(l.t(r), on: _reason == r, onTap: () => setState(() => _reason = r)),
          ])),
      Field(l.t('الميعاد'), child: DateTimeField(value: _at, clearable: false, onChanged: (v) => setState(() => _at = v))),
      Field(l.t('المدة'),
          child: ChipWrap(children: [
            for (final m in kBookingMinutes) AppChip(l.minsChip('$m'), on: _mins == m, onTap: () => setState(() => _mins = m)),
          ])),
      if (conflicts.isNotEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: c.danger.withValues(alpha: .08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.danger)),
          child: Text(
            '${l.t('تعارض مع ميعاد تاني')}: ${conflicts.map((x) => '${x.patient?.name ?? ''} ${l.time(x.at)}').join(' ، ')}',
            style: TextStyle(color: c.danger, fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
      Field(l.t('ملاحظات (اختياري)'), child: AppInput(controller: _note, maxLines: null, minLines: 2)),
      ActionsRow(children: [
        Btn(l.t('حفظ الحجز'), kind: BtnKind.primary, onTap: _save),
        Btn(l.t('إلغاء'), onTap: () => Navigator.pop(context)),
      ]),
      if (_b != null) ...[
        if (_b.isScheduled)
          Row(children: [
            Expanded(child: Btn(l.t('تمت الزيارة'), small: true, onTap: () => _status(BookingStatus.done, 'اتسجلت الزيارة.'))),
            const SizedBox(width: 8),
            Expanded(child: Btn(l.t('ما حضرش'), small: true, onTap: () => _status(BookingStatus.noShow, 'اتسجل إنه ما حضرش.'))),
            const SizedBox(width: 8),
            Expanded(child: Btn(l.t('إلغاء الميعاد'), small: true, onTap: () => _status(BookingStatus.cancelled, 'اتلغى الميعاد.'))),
          ])
        else
          Btn(l.t('رجّع الميعاد'), small: true, onTap: () => _status(BookingStatus.scheduled, 'رجع الميعاد.')),
        Btn(l.t('احذف الحجز'), kind: BtnKind.link, onTap: () async {
          if (await confirmSheet(context, ref, l.t('تحذف الحجز ده؟'), l.t('احذف'))) {
            await ref.read(clinicProvider.notifier).deleteBooking(_b.id);
            if (mounted) Navigator.pop(context);
          }
        }),
      ],
    ]);
  }
}
