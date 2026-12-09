// Clinical constants ported 1:1 from the HTML prototype (docs/prototype/index.html).
// Data is stored with language-neutral ids; Arabic strings below are the *label keys*
// that the L10n layer translates (see core/l10n).

/// Base procedure type ids (custom types are stored by their typed name).
abstract final class CaseTypes {
  static const filling = 'filling';
  static const rct = 'rct';
  static const extraction = 'extraction';
  static const fixed = 'fixed';
  static const removable = 'removable';
  static const scaling = 'scaling';
  static const other = 'other'; // picker-only: "Other" + free name

  /// Order used in the "new procedure" picker.
  static const base = [filling, rct, extraction, fixed, removable, scaling];

  static const labelsAr = {
    filling: 'حشو عادي',
    rct: 'حشو عصب',
    extraction: 'خلع',
    fixed: 'تركيبات ثابتة',
    removable: 'تركيبات متحركة',
    scaling: 'تنظيف وجير',
    other: 'أخرى',
  };

  /// Types that require at least one tooth.
  static const needTooth = [filling, rct, extraction, fixed];

  /// Tooth status applied to the chart when a case of this type completes.
  static const doneStatus = {rct: 'rct', filling: 'filled', extraction: 'missing', fixed: 'crown'};

  static bool isBase(String t) => labelsAr.containsKey(t) && t != other;
  static bool isProsthesis(String t) => t == fixed || t == removable;
}

abstract final class CaseStatus {
  static const planned = 'planned'; // in the treatment plan, not started yet
  static const active = 'active';
  static const done = 'done';
}

class StepDef {
  final String id, en, ar;
  final bool optional;
  const StepDef(this.id, this.en, this.ar, {this.optional = false});
}

/// Stages per procedure type (data/steps.json).
const Map<String, List<StepDef>> kSteps = {
  CaseTypes.rct: [
    StepDef('access', 'Access Cavity', 'فتح العصب'),
    StepDef('orifice', 'Orifice Opener', 'فتح فوهات القنوات'),
    StepDef('wl', 'Working Length', 'قياس طول القنوات'),
    StepDef('mech1', 'Mechanical 1', 'التحضير الميكانيكي 1'),
    StepDef('mech2', 'Mechanical 2', 'التحضير الميكانيكي 2', optional: true),
    StepDef('mech3', 'Mechanical 3', 'التحضير الميكانيكي 3', optional: true),
    StepDef('obt', 'Obturation', 'حشو القنوات'),
    StepDef('comp', 'Composite Restoration', 'الحشو التجميلي'),
  ],
  CaseTypes.filling: [
    StepDef('anes', 'Anesthesia', 'التخدير'),
    StepDef('caries', 'Caries Removal', 'إزالة التسوس'),
    StepDef('liner', 'Liner / Base', 'بطانة'),
    StepDef('fill', 'Restoration', 'الحشو'),
    StepDef('finish', 'Finishing & Polishing', 'تشطيب وتلميع'),
  ],
  CaseTypes.extraction: [
    StepDef('anes', 'Anesthesia', 'التخدير'),
    StepDef('lux', 'Luxation', 'تحريك السن'),
    StepDef('ext', 'Extraction', 'الخلع'),
    StepDef('curet', 'Socket Curettage', 'تنظيف السنخ'),
    StepDef('suture', 'Suturing', 'خياطة وإيقاف النزيف'),
    StepDef('post', 'Post-op Instructions', 'تعليمات ما بعد الخلع'),
  ],
  CaseTypes.fixed: [
    StepDef('prep', 'Tooth Preparation', 'تحضير السن'),
    StepDef('imp', 'Impression', 'أخذ المقاس'),
    StepDef('temp', 'Temporary Crown', 'تركيبة مؤقتة'),
    StepDef('try', 'Try-in', 'تجربة التركيبة'),
    StepDef('cem', 'Cementation', 'التثبيت النهائي'),
  ],
  CaseTypes.removable: [
    StepDef('imp1', 'Primary Impression', 'مقاس أولي'),
    StepDef('imp2', 'Final Impression', 'مقاس نهائي'),
    StepDef('bite', 'Bite Registration', 'تسجيل العضة'),
    StepDef('try', 'Try-in', 'التجربة'),
    StepDef('ins', 'Insertion', 'التسليم'),
    StepDef('adj', 'Adjustment', 'ضبط ومتابعة'),
  ],
  CaseTypes.scaling: [
    StepDef('scal', 'Scaling', 'تنظيف الجير'),
    StepDef('pol', 'Polishing', 'تلميع'),
    StepDef('ins', 'Instructions', 'تعليمات'),
  ],
};

List<StepDef> stepsOf(String type) => kSteps[type] ?? const [];

/// Photo / X-ray stage ids and their label keys.
abstract final class Stages {
  static const xrPreop = 'xr_preop';
  static const xrPano = 'xr_pano';
  static const xrFiles = 'xr_files';
  static const xrMaster = 'xr_master';
  static const xrPostObt = 'xr_postobt';
  static const xrFollow = 'xr_follow';
  static const xrIntra = 'xr_intra';
  static const xrPostop = 'xr_postop';
  static const before = 'ph_before';
  static const after = 'ph_after';
  static const other = 'ph_other';
  static const finalPhoto = 'final';
  static const evBefore = 'ev_before';
  static const evAfter = 'ev_after';

  static const xrRct = [xrPreop, xrPano, xrFiles, xrMaster, xrPostObt, xrFollow];
  static const xrOther = [xrPreop, xrPano, xrIntra, xrPostop];
  static const photos = [before, after, other];

  static const labelsAr = {
    xrPreop: 'أشعة قبل العملية (Pre-op)',
    xrPano: 'أشعة بانوراما',
    xrFiles: 'أشعة أثناء الشغل (فايلات)',
    xrMaster: 'أشعة Master Cone',
    xrPostObt: 'أشعة بعد الحشو النهائي',
    xrFollow: 'أشعة متابعة',
    xrIntra: 'أشعة أثناء الشغل',
    xrPostop: 'أشعة بعد العملية',
    before: 'قبل العلاج',
    after: 'بعد العلاج',
    other: 'صور أخرى',
    finalPhoto: 'ختامية',
    evBefore: 'قبل',
    evAfter: 'بعد',
  };

  static List<String> xraysFor(String type) => type == CaseTypes.rct ? xrRct : xrOther;
}

/// Tooth statuses (key -> Arabic label key). Order matters (chips + legend).
const Map<String, String> kToothStatus = {
  'healthy': 'سليم',
  'caries': 'تسوس',
  'filled': 'حشو',
  'rct_need': 'يحتاج حشو عصب',
  'rct': 'حشو عصب',
  'crown': 'تاج / تركيبة',
  'fracture': 'كسر',
  'implant': 'زرعة',
  'missing': 'مخلوع / مفقود',
};

abstract final class Gender {
  static const male = 'male';
  static const female = 'female';
  static const labelsAr = {male: 'ذكر', female: 'أنثى'};
}

/// Admin-editable option lists: default values.
abstract final class ListKeys {
  static const clinics = 'clinics';
  static const assistants = 'assistants';
  static const cond = 'cond';
  static const imp = 'imp';
  static const canalNames = 'canalNames';
  static const canalNotes = 'canalNotes';
  static const evtRct = 'evtRct';
  static const evtExt = 'evtExt';
  static const evtOut = 'evtOut';
  static const pdoc = 'pdoc';
  static const mins = 'mins';

  /// Lists stored in settings.lists (clinics/assistants live in their own settings fields).
  static const editable = [cond, imp, canalNames, canalNotes, evtRct, evtExt, evtOut, pdoc, mins];
}

const Map<String, List<String>> kDefaultLists = {
  ListKeys.cond: ['سكر', 'ضغط', 'قلب', 'سيولة الدم', 'حمل', 'حساسية أدوية', 'ربو', 'كلى', 'كبد', 'أمراض معدية', 'تدخين'],
  ListKeys.imp: ['هادئ ومتعاون', 'رغّاي', 'صعب الإرضاء', 'عصبي / خايف', 'بيسأل كتير', 'ملتزم بالمواعيد', 'بيتأخر / بيلغي', 'بيماطل في الدفع', 'محتاج وقت وصبر', 'مهم / VIP'],
  ListKeys.canalNames: ['ميزيو بكال', 'ديستو بكال', 'بلاتال', 'ميزيو لساني', 'ميزيال', 'ديستال', 'قناة واحدة'],
  ListKeys.canalNotes: ['ضيقة', 'متكلسة', 'منحنية', 'نزيف', 'صعبة الوصول', 'سليمة'],
  ListKeys.evtRct: ['فايل مكسور', 'ليدج', 'باي باس', 'ثقب جذر', 'وول بيلد أب', 'أخرى'],
  ListKeys.evtExt: ['كسر جذر', 'نزيف / مضاعفات', 'أخرى'],
  ListKeys.evtOut: ['لسه بنتعامل معاها', 'اتعدّت', 'اتشالت', 'اتسابت في القناة'],
  ListKeys.pdoc: ['صورة البطاقة', 'إمضاء / موافقة', 'تقرير طبي', 'أخرى'],
  ListKeys.mins: ['15', '30', '45', '60', '90', '120'],
};

/// Items locked in an editable list (cannot be renamed/deleted).
const Map<String, List<String>> kLockedListItems = {
  ListKeys.cond: ['حمل'],
};

const String kPregnancy = 'حمل';
const List<String> kEvtDefault = ['مضاعفة / ملاحظة خاصة'];

const List<String> kNegTags = ['رغّاي', 'صعب الإرضاء', 'عصبي / خايف', 'بيتأخر / بيلغي', 'بيماطل في الدفع'];
const List<String> kPosTags = ['هادئ ومتعاون', 'ملتزم بالمواعيد', 'مهم / VIP'];

const Map<String, String> kCondHint = {
  'سكر': 'نوعه ومستوى السكر',
  'ضغط': 'مضبوط ولا لأ، والدواء',
  'قلب': 'التشخيص والأدوية',
  'سيولة الدم': 'أسبرين / وارفارين...',
  'حمل': 'ملاحظات',
  'حساسية أدوية': 'من أنهي دواء؟',
  'ربو': 'ملاحظات',
  'كلى': 'ملاحظات',
  'كبد': 'ملاحظات',
  'أمراض معدية': 'نوع المرض',
  'تدخين': 'كام سيجارة في اليوم',
};

/// Admin feature flags: key -> Arabic label key.
const List<(String, String)> kFeatures = [
  ('today', 'تاب اليوم'),
  ('portfolio', 'البورتفوليو والصور الختامية'),
  ('log', 'تاب سجل الحالات'),
  ('stats', 'تاب الإحصائيات والتكاليف'),
  ('xray', 'الأشعة'),
  ('photos', 'صور الحالة (قبل وبعد)'),
  ('events', 'المضاعفات (ليدج، فايل مكسور...)'),
  ('canals', 'القنوات وأطوالها'),
  ('mins', 'وقت الجلسة'),
  ('report', 'معاينة وتصدير PDF'),
  ('impression', 'انطباعي عن المريض'),
  ('medical', 'التاريخ المرضي'),
  ('pdocs', 'وثائق المريض'),
  ('firstdx', 'أول تشخيص'),
  ('themes', 'اختيار الثيمات'),
  ('lang', 'اختيار اللغة'),
  ('sync', 'كارت المزامنة والأوفلاين'),
];

/// Admin list editors: key -> Arabic title key.
const List<(String, String)> kListTitles = [
  (ListKeys.clinics, 'العيادات'),
  (ListKeys.assistants, 'المساعدين'),
  (ListKeys.cond, 'الحالات الطبية (التاريخ المرضي)'),
  (ListKeys.imp, 'اختيارات انطباعي عن المريض'),
  (ListKeys.canalNames, 'أسماء القنوات'),
  (ListKeys.canalNotes, 'ملاحظات القنوات السريعة'),
  (ListKeys.evtRct, 'أنواع المضاعفات: حشو العصب'),
  (ListKeys.evtExt, 'أنواع المضاعفات: الخلع'),
  (ListKeys.evtOut, 'نتيجة المضاعفة'),
  (ListKeys.pdoc, 'أنواع وثائق المريض'),
  (ListKeys.mins, 'أوقات الجلسة السريعة (دقيقة)'),
];

const String kDefaultAdminPassword = '12345';
const int kMaxFinalPhotos = 2;
