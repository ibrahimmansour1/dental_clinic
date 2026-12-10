import '../../core/constants/clinical.dart';
import '../../core/utils/dates.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/clinic_data.dart';
import '../../domain/entities/clinic_extras.dart';
import '../../domain/entities/common.dart';
import '../../domain/entities/dental_case.dart';
import '../../domain/entities/patient.dart';

/// Sample data, identical to the prototype's `seed()` (dates relative to [now]).
/// Final-photo ids listed in [demoFinalPhotoIds] get generated placeholder images.
class DemoSeed {
  static const clinicA = 'عيادة المعادي';
  static const clinicB = 'عيادة مدينة نصر';

  static List<String> get demoFinalPhotoIds => ['demo-c6-1', 'demo-c6-2', 'demo-c2-1', 'demo-c2-2'];

  static ClinicData build({DateTime? now, AppSettings? keep}) {
    final n = now ?? DateTime.now();
    DateTime day(int d, [int h = 0, int m = 0]) => DateTime(n.year, n.month, n.day + d, h, m);
    String dd(int d) => ymd(day(d));
    String at(int d, int h, int m) => isoLocal(day(d, h, m));
    int ms(int d) => day(d).millisecondsSinceEpoch;
    MedicalCondition cond(String k, String note, String month, int d) =>
        MedicalCondition(key: k, note: note, month: month, since: dd(d));
    var mid = 0;
    MaterialCost mat(String name, double a) => MaterialCost(id: 'm${++mid}', name: name, amount: a);

    final patients = [
      Patient(
        id: 'p1', name: 'أحمد سمير', age: 34, gender: Gender.male, phone: '01012345678', nationalId: '29001011234567',
        clinic: clinicA, createdAt: ms(-3),
        firstDx: FirstDx(
            text: 'ألم شديد في الضرس العلوي الأيمن من أسبوع مع حساسية للبارد والسخن. تسوس عميق في الضرس السفلي الأيمن. ضرس العقل العلوي الأيسر مخلوع من سنتين.',
            date: dd(-3)),
        impression: const Impression(
            tags: ['رغّاي', 'ملتزم بالمواعيد'], note: 'بيحب يعرف كل خطوة قبل ما تتعمل. الأحسن أشرح له الأول وأديه وقت يسأل.'),
        conditions: [cond('سكر', 'نوع 2، مضبوط بالدواء', '', -3), cond('سيولة الدم', 'أسبرين يوميًا', '', -3)],
        teeth: const {
          'UR6': ToothRecord(status: 'rct_need', dx: 'التهاب لب لا رجعي، ألم ليلي.'),
          'LL5': ToothRecord(status: 'filled'),
          'UL8': ToothRecord(status: 'missing', dx: 'مخلوع من سنتين.'),
          'LR7': ToothRecord(status: 'caries', dx: 'تسوس عميق على السطح الوحشي.'),
        },
      ),
      Patient(
        id: 'p2', name: 'منى عادل', age: 8, gender: Gender.female, phone: '01198765432', clinic: clinicB,
        dentition: 'child', createdAt: ms(0),
        firstDx: FirstDx(
            text: 'تسوس على السطح الإطباقي للضرس اللبني العلوي الأيمن (5)، وبداية تسوس في الضرس السفلي الأيسر (4).',
            date: dd(0)),
        impression: const Impression(
            tags: ['عصبي / خايف'], note: 'محتاجة تهدئة وتدرّج في كل خطوة، ووالدتها لازم تفضل جنبها.'),
        conditions: [cond('حساسية أدوية', 'بنسلين', '', 0)],
        teeth: const {
          'cUR5': ToothRecord(status: 'caries', dx: 'تسوس على السطح الإطباقي.'),
          'cLL4': ToothRecord(status: 'caries'),
        },
      ),
      Patient(
        id: 'p3', name: 'هدى خالد', age: 52, gender: Gender.female, phone: '01255550000', clinic: clinicA,
        createdAt: ms(-40),
        firstDx: FirstDx(text: 'ضرس علوي أيسر (4) محتاج علاج عصب، وضرس العقل السفلي الأيمن مائل ومحتاج خلع.', date: dd(-40)),
        impression: const Impression(
            tags: ['صعب الإرضاء', 'بيسأل كتير'], note: 'عايزة نتيجة تجميلية بالمللي. أحسن أوضح لها الحدود من الأول.'),
        conditions: [cond('ضغط', 'على علاج منتظم', '', -40)],
        teeth: const {
          'UL4': ToothRecord(status: 'rct', dx: 'علاج عصب مكتمل.'),
          'LR8': ToothRecord(status: 'healthy', dx: 'ضرس عقل مائل.'),
        },
      ),
      Patient(
        id: 'p4', name: 'سارة محمود', age: 29, gender: Gender.female, phone: '01077776666', clinic: clinicB,
        createdAt: ms(-1),
        firstDx: FirstDx(text: 'التهاب لثة حمل، ونزيف عند التفريش.', date: dd(-1)),
        impression: const Impression(tags: ['هادئ ومتعاون']),
        conditions: [cond('حمل', 'أول حمل', '5', -1)],
      ),
    ];

    List<PhotoRef> finals(String cid) => [
          PhotoRef(id: 'demo-$cid-1', stage: Stages.finalPhoto, ts: ms(-2)),
          PhotoRef(id: 'demo-$cid-2', stage: Stages.finalPhoto, ts: ms(-2)),
        ];

    final cases = [
      DentalCase(
        id: 'c1', patientId: 'p1', type: CaseTypes.rct, teeth: const ['UR6'], total: 1500, clinic: clinicA,
        createdAt: ms(-3), notes: 'الضرس عميق، يفضل نبدأ بتخدير كويس.', source: 'a2',
        canals: const {
          'UR6': [
            Canal(name: 'ميزيو بكال', length: '19', note: 'ضيقة'),
            Canal(name: 'ديستو بكال', length: '18'),
            Canal(name: 'بلاتال', length: '21'),
          ]
        },
        sessions: [
          Session(id: 's1', date: dd(-3), steps: const ['access', 'orifice', 'wl'],
              notes: 'فتح العصب وإزالة اللب وتحضير القنوات، حشو مؤقت.', minutes: 45, paid: 500, assistant: 'أ. سارة',
              next: at(1, 17, 0), materials: [mat('فايلات روتاري', 120), mat('مادة حشو مؤقت', 25)]),
        ],
        events: [
          CaseEvent(id: 'e1', type: 'ليدج', tooth: 'UR6', canal: 'ميزيو بكال', detail: 'ليدج صغير عند الثلث التاجي للقناة',
              handling: 'اتعدّى بفايل 10 منحني مع EDTA وغسيل بالصوديوم هيبوكلوريت.', outcome: 'اتعدّت', ts: ms(-3)),
        ],
      ),
      DentalCase(
        id: 'c2', patientId: 'p1', type: CaseTypes.filling, teeth: const ['LL5'], total: 400, clinic: clinicA,
        status: CaseStatus.done, createdAt: ms(-20), finals: finals('c2'),
        sessions: [
          Session(id: 's2', date: dd(-20), steps: const ['anes', 'caries', 'liner', 'fill', 'finish'],
              notes: 'حشو تجميلي ضوئي.', minutes: 40, paid: 400, assistant: 'أ. محمد',
              materials: [mat('كومبوزيت', 45), mat('بوند', 15)]),
        ],
      ),
      DentalCase(
        id: 'c3', patientId: 'p2', type: CaseTypes.filling, teeth: const ['cUR5'], total: 300, clinic: clinicB,
        createdAt: ms(0), source: 'a1',
        sessions: [
          Session(id: 's3', date: dd(0), steps: const ['anes', 'caries'], notes: 'تنظيف التسوس وحشو مؤقت.', minutes: 30,
              paid: 100, assistant: 'أ. سارة', next: at(2, 12, 30), materials: [mat('كومبوزيت أطفال', 30)]),
        ],
      ),
      DentalCase(
        id: 'c4', patientId: 'p3', type: CaseTypes.scaling, total: 350, clinic: clinicA, createdAt: ms(-14), source: 'a1',
        sessions: [
          Session(id: 's4', date: dd(-14), steps: const ['scal'], notes: 'تنظيف جير.', minutes: 35, paid: 350,
              assistant: 'أ. محمد', next: at(0, 19, 30), materials: [mat('أدوات تلميع', 20)]),
        ],
      ),
      DentalCase(
        id: 'c5', patientId: 'p3', type: CaseTypes.extraction, teeth: const ['LR8'], total: 300, clinic: clinicA,
        createdAt: ms(0), notes: 'الضرس مائل، نعمل أشعة قبل الخلع.',
      ),
      DentalCase(
        id: 'c6', patientId: 'p3', type: CaseTypes.rct, teeth: const ['UL4'], total: 1800, clinic: clinicA,
        status: CaseStatus.done, createdAt: ms(-40), source: 'a2', share: 70, finals: finals('c6'),
        canals: const {
          'UL4': [Canal(name: 'بكال', length: '21'), Canal(name: 'بلاتال', length: '22', note: 'منحنية')]
        },
        sessions: [
          Session(id: 's5', date: dd(-40), steps: const ['access', 'orifice', 'wl', 'mech1'],
              notes: 'فتح وتحضير أولي وقياس الطول.', minutes: 50, paid: 800, assistant: 'أ. سارة', next: at(-33, 12, 0),
              materials: [mat('فايلات روتاري', 150)]),
          Session(id: 's6', date: dd(-33), steps: const ['mech2', 'obt'], notes: 'تحضير نهائي وحشو القنوات.', minutes: 55,
              paid: 600, assistant: 'أ. سارة', next: at(-26, 12, 0), materials: [mat('جوتا بيركا', 80)]),
          Session(id: 's7', date: dd(-26), steps: const ['comp'], notes: 'حشو تجميلي نهائي.', minutes: 30, paid: 400,
              assistant: 'أ. محمد', materials: [mat('كومبوزيت', 45)]),
        ],
      ),
      DentalCase(
        id: 'c7', patientId: 'p4', type: CaseTypes.fixed, teeth: const ['UR6'], total: 4500, clinic: clinicB,
        createdAt: ms(-6), source: 'a1', lab: LabFee(name: 'معمل النخبة', amount: 900, date: dd(-6)),
        sessions: [
          Session(id: 's8', date: dd(-6), steps: const ['prep', 'imp', 'temp'], notes: 'تحضير وأخذ مقاس.', minutes: 60,
              paid: 2000, assistant: 'أ. محمد', next: at(3, 16, 0),
              materials: [mat('مادة طبع', 60), mat('تاج مؤقت', 40)]),
        ],
      ),
    ];

    final campaigns = [
      Campaign(id: 'a1', name: 'إعلان فيسبوك: تبييض وتنظيف', spend: 1500, date: dd(-25), note: 'أسبوعين'),
      Campaign(id: 'a2', name: 'إعلان إنستجرام: علاج عصب', spend: 2500, date: dd(-45)),
    ];

    final base = keep ?? const AppSettings();
    final settings = base.copyWith(
      clinics: const [clinicA, clinicB],
      assistants: const ['أ. سارة', 'أ. محمد'],
      customTypes: const [],
      shares: const {clinicA: 60, clinicB: 50},
      demo: true,
    );

    return ClinicData(
      patients: patients,
      cases: cases,
      campaigns: campaigns,
      bookings: [
        Booking(id: 'b1', patientId: 'p2', at: at(1, 11, 0), minutes: 30, reason: 'استشارة', createdAt: ms(0)),
      ],
      portfolio: const Portfolio(items: [
        PortfolioItem(caseId: 'c6', caption: 'علاج عصب وحشو تجميلي نهائي'),
        PortfolioItem(caseId: 'c2'),
      ]),
      settings: settings,
    );
  }
}
