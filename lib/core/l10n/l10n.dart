import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../constants/clinical.dart';
import '../../domain/logic/teeth.dart';
import 'i18n_data.dart';

/// Three language modes (client requirement):
///  - ar : everything Arabic, RTL
///  - en : everything English, LTR (patient names / typed text never translated)
///  - mix: Arabic UI + names, MEDICAL terms in English (types, teeth, stages, x-rays, canals, conditions...)
enum LangMode { ar, en, mix }

LangMode langFromString(String s) => s == 'ar' ? LangMode.ar : s == 'en' ? LangMode.en : LangMode.mix;

class L10n {
  final LangMode mode;
  L10n(this.mode)
      : _loc = mode == LangMode.en ? 'en_GB' : 'ar',
        _locT = mode == LangMode.en ? 'en_US' : 'ar';

  final String _loc, _locT;

  bool get isEn => mode == LangMode.en;
  bool get isAr => mode == LangMode.ar;
  bool get rtl => mode != LangMode.en;
  TextDirection get dir => rtl ? TextDirection.rtl : TextDirection.ltr;
  Locale get locale => isEn ? const Locale('en') : const Locale('ar');

  /// Translate an interface string (Arabic source string is the key).
  String t(String ar) {
    switch (mode) {
      case LangMode.ar:
        return ar;
      case LangMode.mix:
        return medEn[ar] ?? ar;
      case LangMode.en:
        return uiEn[ar] ?? medEn[ar] ?? ar;
    }
  }

  /// Inline pair for strings that are not in the dictionary.
  String s(String ar, String en) => isEn ? en : ar;

  /// Medical value from an editable list (may be a comma-separated list, e.g. canal notes).
  String med(String v) {
    if (v.isEmpty || isAr) return v;
    String one(String p) => medEn[p] ?? (isEn ? uiEn[p] : null) ?? p;
    final parts = v.trim().split(RegExp(r'\s*[،,]\s*'));
    return parts.length == 1 ? one(parts.first) : parts.map(one).join(', ');
  }

  String typeLabel(String type) => CaseTypes.labelsAr.containsKey(type) ? t(CaseTypes.labelsAr[type]!) : type;
  String stageLabel(String id) => t(Stages.labelsAr[id] ?? id);
  String stepLabel(StepDef x) => isAr ? x.ar : x.en;
  String statusLabel(String k) => t(kToothStatus[k] ?? k);
  String genderLabel(String g) => t(Gender.labelsAr[g] ?? g);

  /// "Molar 6 · Upper Right" / "ضرس 6 · علوي أيمن".
  String toothName(String id) {
    final p = ToothId.parse(id);
    final en = !isAr;
    final kind = en
        ? (p.n <= 2 ? 'Incisor' : p.n == 3 ? 'Canine' : p.child ? 'Primary molar' : p.n <= 5 ? 'Premolar' : 'Molar')
        : (p.n <= 2 ? 'قاطع' : p.n == 3 ? 'ناب' : p.child ? 'ضرس لبني' : p.n <= 5 ? 'ضاحك' : 'ضرس');
    final a = en ? (p.upper ? 'Upper' : 'Lower') : (p.upper ? 'علوي' : 'سفلي');
    final sd = en ? (p.side == 'R' ? 'Right' : 'Left') : (p.side == 'R' ? 'أيمن' : 'أيسر');
    return '$kind ${p.n} · $a $sd';
  }

  String toothShort(String id) {
    final p = ToothId.parse(id);
    final en = !isAr;
    return '${p.n} ${en ? (p.upper ? 'Upper' : 'Lower') : (p.upper ? 'علوي' : 'سفلي')} '
        '${en ? (p.side == 'R' ? 'Right' : 'Left') : (p.side == 'R' ? 'يمين' : 'يسار')}';
  }

  String teethText(List<String> teeth) =>
      teeth.isEmpty ? t('بدون سن محدد') : teeth.map(toothShort).join(isAr ? ' ، ' : ', ');

  // ---------- numbers / money ----------
  static final _nf = NumberFormat('#,##0', 'en');
  String num0(num n) => _nf.format(n.round());
  String get currency => isEn ? 'EGP' : 'ج.م';
  String money(num n) => '${_nf.format(n.round())} $currency';

  /// Signed money (stats): "−1,200 ج.م".
  String mny(num n) {
    final r = n.round();
    return '${r < 0 ? '−' : ''}${_nf.format(r.abs())} $currency';
  }

  /// Always shown as a deduction.
  String neg(num n) => n.round() == 0 ? mny(0) : '−${mny(n.abs())}';

  String mins(int m) {
    if (m <= 0) return '—';
    final h = m ~/ 60, r = m % 60;
    return [if (h > 0) '$h ${isEn ? 'h' : 'س'}', if (r > 0) '$r ${isEn ? 'm' : 'د'}'].join(' ');
  }

  // ---------- dates ----------
  String dShort(DateTime d) => DateFormat('d MMM', _loc).format(d);
  String dLong(DateTime d) => DateFormat('EEEE d MMMM', _loc).format(d);
  String dWeek(DateTime d) => DateFormat('EEE', _loc).format(d);
  String time(DateTime d) => DateFormat('h:mm a', _locT).format(d);
  String monthYear(DateTime d) => DateFormat('MMMM y', _loc).format(d);
  String monthShort(DateTime d) => DateFormat('MMM', _loc).format(d);

  String dayLabel(DateTime d, int diff) {
    if (diff == 0) return t('اليوم');
    if (diff == 1) return t('بكرة');
    if (diff == 2) return t('بعد بكرة');
    return dLong(d);
  }

  // ---------- dynamic strings (prototype UIRULES) ----------
  String years(Object n) => isEn ? '$n y' : '$n سنة';
  String medAlerts(int n) => isEn ? '$n medical alert${n == 1 ? '' : 's'}' : '$n حالة طبية';
  String paidOfTotal(String a, String b) => isEn ? 'Paid $a of $b' : 'دفع $a من $b';
  String paidX(String a) => isEn ? 'Paid $a' : 'دفع $a';
  String dueX(String a) => isEn ? 'Due $a' : 'متبقي $a';
  String owesX(String a) => isEn ? 'Owes $a' : 'عليه $a';
  String sessionsN(int n) => isEn ? '$n session${n == 1 ? '' : 's'}' : '$n جلسة';
  String timeX(String a) => isEn ? 'Time: $a' : 'الوقت: $a';
  String timeMeta(String a) => isEn ? 'Time: $a' : 'الوقت $a';
  String nextApptX(String a) => isEn ? 'Next appointment: $a' : 'الميعاد القادم: $a';
  String nextX(String a) => isEn ? 'Next: $a' : 'الميعاد $a';
  String assistantX(String a) => isEn ? 'Assistant: $a' : 'المساعد: $a';
  String materialsX(String a) => isEn ? 'Materials $a' : 'خامات $a';
  String casesAdCost(int n, String c) =>
      isEn ? '$n case${n == 1 ? '' : 's'} · ad cost $c' : '$n حالة · تكلفة الإعلان $c';
  String casesWithoutAd(int n) => isEn ? 'Cases without an ad: $n' : 'حالات من غير إعلان: $n';
  String adPatients(int n, String? perCase) => isEn
      ? '$n patient${n == 1 ? '' : 's'} came from this ad${perCase != null ? ' · cost per case $perCase' : ''}'
      : '$n مريض جُم من الإعلان ده${perCase != null ? ' · تكلفة الحالة الواحدة $perCase' : ''}';
  String myShareX(String a) => isEn ? 'My share ($a)' : 'نصيبي ($a)';
  String shareHint(String a) => isEn ? 'If left empty, the clinic rate ($a) is used.' : 'لو سبتها فاضية بتتحسب بنسبة العيادة ($a).';
  String teethSet(int n, String st) => isEn ? '$n teeth set: $st' : 'اتحدّدت $n أسنان: $st';
  String dxSavedOn(int n) => isEn ? 'Diagnosis saved on $n teeth.' : 'اتسجل التشخيص على $n أسنان.';
  String pfAdded(int n) => isEn ? '$n case${n == 1 ? '' : 's'} added to the portfolio.' : 'اتضافت $n حالة للبورتفوليو.';
  String addDoneCases(int n) => isEn
      ? '+ Add completed cases${n > 0 ? ' ($n)' : ''}'
      : '+ إضافة الحالات المنتهية${n > 0 ? ' ($n)' : ''}';
  String sessionN(int n) => isEn ? 'Session $n' : 'الجلسة $n';
  String stagesOf(int a, int b) => isEn ? '$a of $b stages' : '$a من $b مراحل';
  String canalsN(int n) => isEn ? '$n canal${n == 1 ? '' : 's'}' : '$n قنوات';
  String canalsTotal(int n) => isEn ? '$n canal${n == 1 ? '' : 's'}' : '$n قناة';
  String photosN(int n) => isEn ? '$n photo${n == 1 ? '' : 's'}' : '$n صورة';
  String casesTab(int n) => isEn ? 'Cases ($n)' : 'الحالات ($n)';
  String pendingN(int n) => isEn ? '$n pending' : '$n تنتظر';
  String onDate(String a) => isEn ? 'On $a' : 'بتاريخ $a';
  String firstRecorded(String a) => isEn ? 'First recorded at the clinic: $a' : 'أول تسجيل في العيادة: $a';
  String canalX(String a) => isEn ? 'Canal: $a' : 'القناة: $a';
  String selectedTeeth(int n) => isEn ? '$n teeth selected' : 'المختار: $n أسنان';
  String selectedList(String a) => isEn ? 'Selected: $a' : 'المختار: $a';
  String todayCount(int n) => isEn
      ? 'You have $n appointment${n == 1 ? '' : 's'} today'
      : 'عندك النهارده $n ${n == 1 ? 'ميعاد' : n < 11 ? 'مواعيد' : 'ميعاد'}';
  String savedPhotos(int n, bool online) {
    if (isEn) {
      final w = n > 1 ? '$n photos' : 'Photo saved';
      if (n > 1) return online ? 'Saved $w' : 'Saved $w on your phone. They will upload when the network returns';
      return online ? w : 'Photo saved on your phone. It will upload when the network returns';
    }
    final w = n > 1 ? '$n صور' : 'الصورة';
    return online ? 'اتحفظت $w' : 'اتحفظت $w على الموبايل وهتترفع لما النت يرجع';
  }

  String chartUpdated(String st) => isEn ? 'Dental chart updated: $st' : 'اتحدّثت خريطة الأسنان: $st';
  String agreedX(String a) => isEn ? 'Agreed: $a' : 'الاتفاق: $a';
  String paidColon(String a) => isEn ? 'Paid: $a' : 'المدفوع: $a';
  String remainingColon(String a) => isEn ? 'Remaining: $a' : 'المتبقي: $a';
  String deleteX(String a) => isEn ? 'Delete $a' : 'حذف $a';
  String offlineBar(int data, int media) => isEn
      ? 'You are offline. Everything is saved on your phone${data + media > 0 ? ' ($data changes, $media photos waiting for the network)' : ''}.'
      : 'أنت أوفلاين. كل شغلك بيتحفظ على الموبايل${data + media > 0 ? ' ($data تغيير، $media صورة بتستنى النت)' : ''}.';
  String doneInSession(int n) => isEn ? '✓ session $n' : '✓ جلسة $n';
  String pregnancyMonth(String m) => isAr ? 'شهر $m' : 'Month $m';
  String pregnancyMonthLong(String m) => isAr ? 'الشهر $m' : 'Month $m';
  String missedVisits(int n) => isEn ? 'Missed $n ${n == 1 ? 'visit' : 'visits'}' : (n == 1 ? 'غاب مرة' : 'غاب $n مرات');
  String minsChip(String m) => isEn ? '$m m' : '$m د';
  String deleteOption(String x) => isEn
      ? 'Delete “$x” from the options? Records that already use it stay as they are.'
      : 'تحذف «$x» من الاختيارات؟ اللي اتسجل بيه قبل كده بيفضل زي ما هو.';
  String pfCount(int n) => isEn ? '$n cases' : '$n حالة';
  String langToast() => isAr ? 'اتغيرت اللغة للعربي' : isEn ? 'Language set to English' : 'تم اختيار الوضع المختلط';
}
