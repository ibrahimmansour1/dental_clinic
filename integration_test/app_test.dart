// End-to-end flows, run against the real app (real SQLite, real navigation) on a device/simulator:
//   flutter test integration_test/app_test.dart -d <device id>
import 'package:dental_clinic/core/constants/clinical.dart';
import 'package:dental_clinic/core/l10n/l10n.dart';
import 'package:dental_clinic/main.dart' as app;
import 'package:dental_clinic/presentation/widgets/tooth_chart.dart';
import 'package:dental_clinic/presentation/widgets/ui.dart';
import 'package:flutter/material.dart';
import 'package:dental_clinic/presentation/features/portfolio/studio_screen.dart';
import 'package:dental_clinic/presentation/features/today/day_timeline.dart';
import 'package:dental_clinic/presentation/widgets/photos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dental_clinic/presentation/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

L10n l = L10n(LangMode.mix); // language currently shown by the app

String t(String ar) => l.t(ar);

Future<void> settle(WidgetTester tt, [int ms = 700]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tt.pump(const Duration(milliseconds: 100));
  }
}

void dump(String why) {
  final ts = find.byType(Text).hitTestable().evaluate().map((e) => (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText() ?? '').where((x) => x.isNotEmpty).toList();
  String sync = '?';
  try {
    final c = ProviderScope.containerOf(find.byType(MaterialApp).evaluate().first);
    final st = c.read(syncProvider);
    sync = 'network=${st.network} offlineSim=${st.offlineSim} pending=${st.pending}';
  } catch (_) {}
  // ignore: avoid_print
  print('DUMP[$why] SYNC[$sync]: ${ts.take(70).join(' | ')}');
}

/// Visible + tappable text (ignores what's hidden behind a sheet).
Finder txt(String s) => find.text(s).hitTestable();

Future<void> scrollTo(WidgetTester tt, Finder f) async {
  // Lists build lazily, so scan down first, then back up, until the target exists and is tappable.
  for (final dy in [-260.0, 300.0, -260.0]) {
    for (var i = 0; i < 30; i++) {
      if (f.evaluate().isNotEmpty) {
        await tt.ensureVisible(f.first);
        await settle(tt, 200);
        if (f.hitTestable().evaluate().isNotEmpty) return;
      }
      final sc = find.byType(Scrollable).evaluate().where((e) {
        final w = e.widget as Scrollable;
        if (w.axis != Axis.vertical) return false;
        return find.ancestor(of: find.byWidget(w), matching: find.byType(EditableText)).evaluate().isEmpty;
      }).toList();
      if (sc.isEmpty) return;
      // prefer the top-most scrollable that can really scroll (the page list or the open sheet)
      final movable = sc.where((e) => ((e as StatefulElement).state as ScrollableState).position.maxScrollExtent > 0).toList();
      final pick = movable.isNotEmpty ? movable.last : sc.last;
      final st = (pick as StatefulElement).state as ScrollableState;
      final pos = st.position.pixels;
      await tt.drag(find.byWidget(pick.widget), Offset(0, dy), warnIfMissed: false);
      await settle(tt, 150);
      if ((st.position.pixels - pos).abs() < 1) break; // reached the end in this direction
    }
  }
}

Future<void> tap(WidgetTester tt, String s, {int ms = 700}) async {
  final f = txt(s);
  if (f.evaluate().isEmpty) await scrollTo(tt, find.text(s));
  if (txt(s).evaluate().isEmpty) dump('tap "$s"');
  expect(txt(s), findsWidgets, reason: 'tap target "$s" not visible');
  await tt.tap(txt(s).first, warnIfMissed: false);
  await settle(tt, ms);
}

Future<void> tapFinder(WidgetTester tt, Finder f, {int ms = 700}) async {
  await scrollTo(tt, f);
  if (f.hitTestable().evaluate().isEmpty) {
    dump('tapFinder: ${f.describeMatch(Plurality.many)} exists=${f.evaluate().length} offstageAware=${f.hitTestable().evaluate().length} rect=${f.evaluate().isEmpty ? null : tt.getRect(f.first)} size=${tt.view.physicalSize / tt.view.devicePixelRatio}');
  }
  await tt.tap(f.hitTestable().first, warnIfMissed: false);
  await settle(tt, ms);
}

Future<void> enterAt(WidgetTester tt, Finder f, String v) async {
  await scrollTo(tt, f);
  await tt.enterText(f.hitTestable().first, v);
  await settle(tt, 300);
}

Future<void> tapTab(WidgetTester tt, String ar) async {
  await tt.tap(find.text(t(ar)).last, warnIfMissed: false);
  await settle(tt, 800);
}

Future<void> typeIn(WidgetTester tt, String label, String value) async {
  final f = find.descendant(of: find.widgetWithText(Field, t(label)).last, matching: find.byType(TextField));
  await scrollTo(tt, f);
  await tt.enterText(f.first, value);
  await settle(tt, 200);
}

void see(String s, {String? why}) {
  if (find.text(s).evaluate().isEmpty) dump('see "$s"');
  expect(find.text(s), findsWidgets, reason: why ?? 'expected to see "$s"');
}
void notSee(String s) => expect(find.text(s), findsNothing, reason: 'did not expect "$s"');

Future<void> back(WidgetTester tt) async {
  final b = find.byIcon(Icons.arrow_back_ios_new_rounded).hitTestable();
  if (b.evaluate().isNotEmpty) {
    await tt.tap(b.last);
    await settle(tt, 600);
  }
}

Future<void> launch(WidgetTester tt) async {
  l = L10n(LangMode.mix);
  await app.main();
  await settle(tt, 2500);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // every run starts from a fresh install (demo data, default settings)
    await deleteDatabase(p.join(await getDatabasesPath(), 'clinic.db'));
  });

  testWidgets('01 launch: demo data, every tab opens', (tt) async {
    await launch(tt);
    see(t('المتبقي عند المرضى'));
    see('سارة محمود');
    await tapTab(tt, 'المرضى');
    see('أحمد سمير');
    see(t('+ مريض جديد'));
    await tapTab(tt, 'الحالات');
    see(t('ابحث باسم المريض أو نوع الإجراء'), why: 'search hint');
    await tapTab(tt, 'البورتفوليو');
    see(t('استخراج PDF كامل'));
    await tapTab(tt, 'الإحصائيات');
    see(t('تفاصيل الحساب'));
    await tapTab(tt, 'الإعدادات');
    see(t('اللغة'));
    await tapTab(tt, 'اليوم');
    see(t('المتبقي عند المرضى'));
  });

  testWidgets('02 patient: create, edit, impression, medical, delete', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, t('+ مريض جديد'));
    await typeIn(tt, 'الاسم', 'مريض اختبار');
    await typeIn(tt, 'السن (العمر)', '30');
    await typeIn(tt, 'رقم التليفون', '01012345678');
    await tap(tt, t('حفظ'), ms: 1200);
    see('مريض اختبار', why: 'patient page opened after save');
    see('01012345678');

    // edit
    await tap(tt, t('تعديل'));
    see(t('تعديل بيانات المريض'));
    await typeIn(tt, 'الاسم', 'مريض اختبار معدّل');
    await tap(tt, t('حفظ'), ms: 1000);
    see('مريض اختبار معدّل');

    // impression
    await tapFinder(tt, find.text(t('+ إضافة')));
    see(t('انطباعي عن المريض'));
    await tap(tt, t('هادئ ومتعاون'));
    await tap(tt, t('حفظ'), ms: 1000);
    see(t('هادئ ومتعاون'));

    // medical history: pick a condition
    await scrollTo(tt, find.text(t('التاريخ المرضي')));
    final medEdit = find.descendant(
        of: find.ancestor(of: find.text(t('التاريخ المرضي')), matching: find.byType(AppCard)).first,
        matching: find.text(t('تعديل')));
    await tapFinder(tt, medEdit);
    await tap(tt, l.med('سكر'));
    await tap(tt, t('حفظ'), ms: 1000);
    see(l.med('سكر'));

    // delete
    await tapFinder(tt, find.text(t('تعديل')));
    await tap(tt, t('حذف المريض'));
    await tap(tt, t('احذف المريض'), ms: 1200);
    await settle(tt, 600);
    notSee('مريض اختبار معدّل');
  });

  testWidgets('03 new case without tooth: session, payment, done, report', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, 'أحمد سمير');
    await tapFinder(tt, find.textContaining('الحالات ('));
    await tap(tt, t('+ إجراء جديد'));
    await tap(tt, l.typeLabel(CaseTypes.scaling));
    await typeIn(tt, 'الاتفاق الكلي (ج.م)', '500');
    await tap(tt, t('إنشاء الحالة'), ms: 1500);
    see(t('مراحل الحالة'), why: 'case screen opened');

    // session with payment
    await tap(tt, t('+ جلسة'));
    // the first required step is pre-selected (no tap needed); fill in time and payment
    await typeIn(tt, 'الوقت المستغرق (دقيقة)', '30');
    await typeIn(tt, 'المبلغ المدفوع (ج.م)', '200');
    await tap(tt, t('حفظ الجلسة'), ms: 1200);
    see(l.paidX(l.money(200)));

    // mark done
    await tapFinder(tt, find.text(t('منتهية')));
    await settle(tt, 800);

    // report preview
    await tapFinder(tt, find.text(t('معاينة وتصدير PDF')), ms: 6000);
    see(t('حفظ كملف PDF'));
    await tapFinder(tt, find.text(t('إظهار المبالغ')), ms: 3000);
    await back(tt);
    // back to patients, then delete the case
    see(t('مراحل الحالة'));
    await tapFinder(tt, find.text(t('حذف الحالة')));
    await tap(tt, t('احذف الحالة'), ms: 1200);
  });

  testWidgets('04 new case from the tooth chart (multi-select) + events + canals', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, 'أحمد سمير');
    await tapFinder(tt, find.text(t('التشخيص')));
    await tapFinder(tt, find.text(t('تحديد أكتر من سن')));
    final chart = find.byType(ToothChart);
    await scrollTo(tt, chart);
    await tt.tap(find.descendant(of: chart, matching: find.text('6')).hitTestable().first, warnIfMissed: false);
    await settle(tt, 400);
    await tt.tap(find.descendant(of: chart, matching: find.text('5')).hitTestable().first, warnIfMissed: false);
    await settle(tt, 400);
    await tapFinder(tt, find.text(t('+ إجراء للأسنان دي')));
    see(t('إجراء جديد'));
    await tap(tt, l.typeLabel(CaseTypes.rct));
    await typeIn(tt, 'الاتفاق الكلي (ج.م)', '1200');
    await tap(tt, t('إنشاء الحالة'), ms: 1500);
    see(t('مراحل الحالة'));
    await scrollTo(tt, find.textContaining(t('القنوات وأطوالها')));
    expect(find.textContaining(t('القنوات وأطوالها')), findsWidgets, reason: 'canals card for RCT');

    // event
    await tapFinder(tt, find.text(t('+ إضافة')));
    await typeIn(tt, 'التفاصيل (نوع ومقاس الفايل، مكان الليدج...)', 'فايل مكسور 25');
    await tap(tt, t('حفظ'), ms: 1000);
    expect(find.textContaining('فايل مكسور 25'), findsWidgets, reason: 'event details shown');

    // cost / lab
    await scrollTo(tt, find.text(t('التكاليف والربح (ليك بس)')));
    see(t('صافي ربح الحالة'));

    // portfolio switch
    await scrollTo(tt, find.text(t('ضمن البورتفوليو')));
    await tt.tap(find.descendant(of: find.widgetWithText(SwitchRow, t('ضمن البورتفوليو')), matching: find.byType(Switch)), warnIfMissed: false);
    await settle(tt, 600);

    await tapFinder(tt, find.text(t('حذف الحالة')));
    await tap(tt, t('احذف الحالة'), ms: 1200);
  });

  testWidgets('05 seed case: open from log, search and filter', (tt) async {
    await launch(tt);
    await tapTab(tt, 'الحالات');
    await tapFinder(tt, find.text(t('منتهية')));
    see(t('اتدفع'));
    await tapFinder(tt, find.text(t('عليها متبقي')));
    await tapFinder(tt, find.text(t('الكل')));
    await enterAt(tt, find.byType(TextField), 'سارة');
    await settle(tt, 600);
    see('سارة محمود');
    await enterAt(tt, find.byType(TextField), 'لا يوجد أحد');
    await settle(tt, 600);
    see(t('مفيش حالات بالفلتر ده.'));
  });

  testWidgets('05b today: start visit opens the visit sheet', (tt) async {
    await launch(tt);
    expect(find.text(t('التالي')).evaluate().length + find.text(t('فات ميعاده')).evaluate().length, greaterThan(0),
        reason: 'today list marks appointments as next or overdue');
    await tapFinder(tt, find.text(t('ابدأ الزيارة')));
    see(t('ملاحظات الجلسة'));
    see(t('حفظ الجلسة'), why: 'visit sheet is open straight from Today');
    // the next required step is pre-selected: saving with no extra taps must record a session
    await tap(tt, t('حفظ الجلسة'), ms: 1200);
    expect(find.textContaining(t('الجلسة')), findsWidgets);
  });

  testWidgets('05c treatment plan: add planned work, then start it', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, 'سارة محمود');
    await tapFinder(tt, find.textContaining('الحالات ('));
    await tap(tt, t('+ إجراء جديد'));
    await tap(tt, l.typeLabel(CaseTypes.scaling));
    await typeIn(tt, 'الاتفاق الكلي (ج.م)', '800');
    await tap(tt, t('أضفه للخطة فقط (لسه ما بدأتش)'));
    await tap(tt, t('إضافة للخطة'), ms: 1500);
    see(t('خطة العلاج'), why: 'plan card on the patient');
    expect(find.textContaining('800'), findsWidgets);
    await tap(tt, t('ابدأ'), ms: 1500);
    see(t('حفظ الجلسة'), why: 'starting a planned item opens the visit sheet');
    await tap(tt, t('حفظ الجلسة'), ms: 1200);
    await back(tt);
    expect(find.text(t('خطة العلاج')), findsNothing, reason: 'started work leaves the plan');
  });

  testWidgets('05d medical alert: extraction for a patient on blood thinners', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, 'أحمد سمير');
    await tapFinder(tt, find.textContaining('الحالات ('));
    await tap(tt, t('+ إجراء جديد'));
    expect(find.text(t('تنبيه طبي')), findsNothing, reason: 'no alert for the default (root canal) with diabetes only');
    await tap(tt, l.typeLabel(CaseTypes.extraction));
    see(t('تنبيه طبي'));
    expect(find.textContaining(t('راجع السيولة قبل الخلع والجراحة')), findsWidgets);
  });

  testWidgets('05e child patient: guardian details', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, t('+ مريض جديد'));
    await typeIn(tt, 'الاسم', 'طفل اختبار');
    expect(find.text(t('ولي الأمر')), findsNothing, reason: 'guardian is hidden for an adult age');
    await typeIn(tt, 'السن (العمر)', '8');
    await typeIn(tt, 'ولي الأمر', 'أم الطفل');
    await typeIn(tt, 'العنوان (اختياري)', 'المعادي');
    await tap(tt, t('فيسبوك'));
    await tap(tt, t('حفظ'), ms: 1200);
    await tapFinder(tt, find.text(t('الملف')));
    see('أم الطفل');
    see('المعادي');
    see(t('فيسبوك'));
  });

  testWidgets('05f booking: book, spot a clash, mark no-show, new patient on the fly', (tt) async {
    await launch(tt);
    // tomorrow already has the seeded consultation (منى عادل); open that day
    await tap(tt, t('بكرة'));
    see('منى عادل');
    // book a second appointment at the same default time (9:00 on another day) for an existing patient
    await tap(tt, t('+ حجز ميعاد'));
    await typeIn(tt, 'ابحث باسم المريض أو تليفونه', 'أحمد');
    await tap(tt, 'أحمد سمير');
    await tap(tt, t('حفظ الحجز'), ms: 1200);
    see(t('اتحجز الميعاد.'));
    see('أحمد سمير');

    // second booking at the exact same time must show the clash warning
    await tap(tt, t('+ حجز ميعاد'));
    await tap(tt, 'سارة محمود');
    expect(find.textContaining(t('تعارض مع ميعاد تاني')), findsWidgets, reason: 'same slot as أحمد سمير');
    await tap(tt, t('إلغاء'));

    // mark the booking as a no-show from its sheet
    await tapFinder(tt, find.text('أحمد سمير'));
    await tap(tt, t('ما حضرش'), ms: 1200);
    see(t('اتسجل إنه ما حضرش.'));
    expect(find.text(t('ما حضرش')), findsWidgets, reason: 'card shows the no-show tag');

    // a brand-new patient booked from the same sheet
    await tap(tt, t('+ حجز ميعاد'));
    await tap(tt, t('+ مريض جديد'));
    // name and phone are the first two boxes of the sheet
    await tt.enterText(find.byType(TextField).hitTestable().at(0), 'مريض هاتف');
    await tt.enterText(find.byType(TextField).hitTestable().at(1), '01255555555');
    await settle(tt, 300);
    await tap(tt, t('حفظ الحجز'), ms: 1500);
    see('مريض هاتف');
    await tapTab(tt, 'المرضى');
    see('مريض هاتف');
  });

  testWidgets('05g timeline: hourly view, tap a free hour to book it', (tt) async {
    await launch(tt);
    await tap(tt, t('جدول'));
    expect(find.byType(DayTimeline), findsOneWidget);
    // 8:00 pm is a free hour in the seed data
    await tapFinder(tt, find.text(l.time(DateTime(2026, 1, 1, 20))));
    see(t('حجز ميعاد'));
    expect(find.textContaining(l.time(DateTime(2026, 1, 1, 20))), findsWidgets, reason: 'sheet opens at the tapped hour');
    await tap(tt, t('إلغاء'));
    await tap(tt, t('قائمة'));
    expect(find.byType(DayTimeline), findsNothing);
  });

  testWidgets('06 today: reschedule an appointment', (tt) async {
    await launch(tt);
    await tapFinder(tt, find.text(t('تغيير الميعاد')));
    expect(find.textContaining(t('الميعاد الحالي')), findsWidgets);
    await tap(tt, t('+ يوم'));
    await tap(tt, t('حفظ الميعاد'), ms: 1200);
    see(t('اتغيّر الميعاد.'), why: 'reschedule toast');
  });

  testWidgets('07 portfolio: add completed, caption, reorder, disable, PDF', (tt) async {
    await launch(tt);
    await tapTab(tt, 'البورتفوليو');
    await typeIn(tt, 'عنوان البورتفوليو', 'أعمالي');
    await typeIn(tt, 'اسم الدكتور / العيادة (يظهر في الغلاف)', 'د. اختبار');
    await tapFinder(tt, find.text(t('إخفاء اسم المريض')));
    await tapFinder(tt, find.text('▼'));
    await tapFinder(tt, find.text('▲'));
    final sw = find.byType(Switch).hitTestable();
    await tt.tap(sw.first, warnIfMissed: false);
    await settle(tt, 600);
    await tt.tap(find.byType(Switch).hitTestable().first, warnIfMissed: false);
    await settle(tt, 600);
    await tapFinder(tt, find.text(t('استخراج PDF كامل')), ms: 6000);
    see(t('حفظ كملف PDF كامل'));
    await back(tt);
  });

  testWidgets('07b portfolio studio: outside case check, build a picture from case photos, save it', (tt) async {
    await launch(tt);
    await tapTab(tt, 'البورتفوليو');
    // outside case needs at least one photo
    await tap(tt, t('+ حالة من بره'));
    await tap(tt, t('إضافة للبورتفوليو'));
    see(t('ضيف صورة واحدة على الأقل.'));
    await tap(tt, t('إلغاء'));
    // studio
    await tap(tt, t('استوديو الصور'));
    await tap(tt, t('من صور الحالات'));
    await tt.tap(find.byType(MediaImage).hitTestable().at(0), warnIfMissed: false);
    await settle(tt, 300);
    await tt.tap(find.byType(MediaImage).hitTestable().at(1), warnIfMissed: false);
    await settle(tt, 300);
    await tapFinder(tt, find.textContaining('${t('تم')} ('));
    expect(find.byType(StudioCanvas), findsOneWidget, reason: 'live preview appears once photos are chosen');
    see(t('قبل'), why: 'two photos get before/after tags');
    await tap(tt, t('فوق بعض'));
    await tap(tt, '9:16');
    await typeIn(tt, 'العنوان (اختياري)', 'تبييض الأسنان');
    await tap(tt, t('حفظ في البورتفوليو'), ms: 300);
    // capturing the picture is real async engine work: give it real time, then let the UI settle
    await tt.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
    await settle(tt, 2000);
    see(t('من بره التطبيق'), why: 'the finished picture is now a portfolio item');
    see('تبييض الأسنان');
  });

  testWidgets('08 stats: month nav, overall, new ad, campaign page', (tt) async {
    await launch(tt);
    await tapTab(tt, 'الإحصائيات');
    await tapFinder(tt, find.byIcon(Icons.chevron_left));
    await tapFinder(tt, find.byIcon(Icons.chevron_right));
    await tapFinder(tt, find.text(t('الإجمالي')));
    see(t('تفاصيل الحساب'));
    await tapFinder(tt, find.text(t('+ إعلان جديد')));
    await typeIn(tt, 'اسم الإعلان', 'إعلان اختبار');
    await typeIn(tt, 'تكلفة الإعلان (ج.م)', '250');
    await tap(tt, t('حفظ'), ms: 1200);
    see('إعلان اختبار');
    await tap(tt, 'إعلان اختبار');
    see(t('حساب الإعلان'));
    await tapFinder(tt, find.text(t('تعديل')));
    await tap(tt, t('حذف الإعلان'));
    await tap(tt, t('احذف الإعلان'), ms: 1200);
    await scrollTo(tt, find.text(t('تفاصيل الحساب')));
    see(t('تفاصيل الحساب'), why: 'back on stats after deleting the ad');
    notSee('إعلان اختبار');
  });

  testWidgets('09 settings: language, theme, mode, offline, sync, shares', (tt) async {
    await launch(tt);
    await tapTab(tt, 'الإعدادات');
    // English
    await tapFinder(tt, find.text('English'));
    l = L10n(LangMode.en);
    see(l.t('اللغة'));
    see(l.t('الإعدادات'));
    // Arabic
    await tapFinder(tt, find.text('العربية'));
    l = L10n(LangMode.ar);
    see(l.t('اللغة'));
    // back to Mix
    await tapFinder(tt, find.text('Mix'));
    l = L10n(LangMode.mix);
    // theme + dark mode
    await tapFinder(tt, find.text('ملكي'));
    await tapFinder(tt, find.text(t('داكن')));
    await tapFinder(tt, find.text(t('فاتح')));
    await tapFinder(tt, find.text('تركواز'));
    // luxe theme forces dark and hides the mode switch
    final luxe = find.text(t('ثيمات فاخرة (داكنة)'));
    await scrollTo(tt, luxe);
    // offline simulation
    await scrollTo(tt, find.text(t('المزامنة والأوفلاين')));
    await tt.tap(find.descendant(of: find.widgetWithText(SwitchRow, t('تجربة وضع الأوفلاين (قطع النت)')), matching: find.byType(Switch)), warnIfMissed: false);
    await settle(tt, 800);
    see(t('أوفلاين'));
    await tt.tap(find.descendant(of: find.widgetWithText(SwitchRow, t('تجربة وضع الأوفلاين (قطع النت)')), matching: find.byType(Switch)), warnIfMissed: false);
    await settle(tt, 3500);
    see(t('متزامن'));
    // clinic share
    await scrollTo(tt, find.text(t('الإحصائيات والتكاليف (اختياري)')));
    see(t('نسبتك من كل عيادة (%) بتتحسب تلقائيًا على كل حالة، وتقدر تغيّرها لحالة بعينها.'));
  });

  testWidgets('10 settings lists, admin panel, features, password', (tt) async {
    await launch(tt);
    await tapTab(tt, 'الإعدادات');
    // clinics list: add + delete
    await scrollTo(tt, find.text(t('اسم عيادة جديدة')));
    await enterAt(tt, find.widgetWithText(TextField, t('اسم عيادة جديدة')), 'عيادة اختبار');
    await settle(tt, 300);
    final addBtn = find.descendant(of: find.ancestor(of: find.text(t('اسم عيادة جديدة')), matching: find.byType(AppCard)).first, matching: find.text(t('إضافة')));
    await tapFinder(tt, addBtn);
    see('عيادة اختبار');
    await tapFinder(tt, find.byTooltip(l.deleteX('عيادة اختبار')));
    notSee('عيادة اختبار');

    // admin: wrong password, then right
    await tapFinder(tt, find.text(t('دخول الأدمن')));
    await enterAt(tt, find.byType(TextField), '0000');
    await tap(tt, t('دخول'));
    see(t('الباسورد غلط.'));
    await enterAt(tt, find.byType(TextField), '12345');
    await tap(tt, t('دخول'), ms: 1200);
    see(t('إظهار وإخفاء الخصائص'));

    // hide a feature -> tab disappears; show it again
    await tt.tap(find.descendant(of: find.widgetWithText(SwitchRow, t('تاب سجل الحالات')), matching: find.byType(Switch)), warnIfMissed: false);
    await settle(tt, 800);
    await back(tt);
    await back(tt);
    expect(find.text(t('الحالات')), findsNothing, reason: 'cases tab hidden');
    await tapTab(tt, 'الإعدادات');
    await tapFinder(tt, find.text(t('دخول الأدمن')));
    await tt.tap(find.descendant(of: find.widgetWithText(SwitchRow, t('تاب سجل الحالات')), matching: find.byType(Switch)), warnIfMissed: false);
    await settle(tt, 800);

    // admin list: add option, rename option (propagation), delete with confirm
    await scrollTo(tt, find.text(t('الحالات الطبية (التاريخ المرضي)')));
    see(t('ثابت'), why: 'pregnancy is locked');
    final card = find.ancestor(of: find.text(t('الحالات الطبية (التاريخ المرضي)')), matching: find.byType(AppCard)).first;
    await enterAt(tt, find.descendant(of: card, matching: find.widgetWithText(TextField, t('إضافة اختيار جديد'))), 'اختيار جديد');
    await tapFinder(tt, find.descendant(of: card, matching: find.text(t('إضافة'))));
    see('اختيار جديد');

    // change password
    await scrollTo(tt, find.text(t('تغيير باسورد الأدمن')));
    await typeIn(tt, 'الباسورد الجديد', '12');
    await tap(tt, t('حفظ الباسورد'));
    see(t('الباسورد لازم يكون 4 حروف أو أرقام على الأقل.'));
    await typeIn(tt, 'الباسورد الجديد', '12345');
    await tap(tt, t('حفظ الباسورد'));
    see(t('اتغير الباسورد.'));

    // lock
    await scrollTo(tt, find.text(t('قفل لوحة الأدمن')));
    await tap(tt, t('قفل لوحة الأدمن'), ms: 1000);
    await scrollTo(tt, find.text(t('اللغة')));
    see(t('اللغة'));
    await scrollTo(tt, find.text(t('دخول الأدمن')));
    see(t('دخول الأدمن'), why: 'admin panel is locked again');
  });

  testWidgets('11 data: wipe everything, then restore samples', (tt) async {
    await launch(tt);
    await tapTab(tt, 'الإعدادات');
    await tapFinder(tt, find.text(t('امسح كل شيء')));
    await tap(tt, t('امسح كل شيء'), ms: 1500);
    await tapTab(tt, 'المرضى');
    see(t('لسه مفيش مرضى. اضغط «+ مريض جديد» وسجّل أول مريض.'));
    await tapTab(tt, 'الحالات');
    see(t('مفيش حالات بالفلتر ده.'));
    await tapTab(tt, 'الإعدادات');
    await tapFinder(tt, find.text(t('رجّع الأمثلة')));
    await tap(tt, t('رجّع'), ms: 2500);
    await tapTab(tt, 'المرضى');
    see('سارة محمود');
  });

  testWidgets('12 data survives an app restart', (tt) async {
    await launch(tt);
    await tapTab(tt, 'المرضى');
    await tap(tt, t('+ مريض جديد'));
    await typeIn(tt, 'الاسم', 'مريض يفضل محفوظ');
    await typeIn(tt, 'السن (العمر)', '40');
    await tap(tt, t('حفظ'), ms: 1200);
    await launch(tt);
    await tapTab(tt, 'المرضى');
    see('مريض يفضل محفوظ', why: 'patient persisted in SQLite across relaunch');
  });
}
