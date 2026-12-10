import '../../core/constants/clinical.dart';
import '../entities/patient.dart';

/// One safety reminder derived from a patient's medical history.
class MedicalAlert {
  final String condition; // label key of the condition (as stored on the patient)
  final String note; // the doctor's own note on that condition
  final String advice; // Arabic label key, translated by the UI
  const MedicalAlert(this.condition, this.note, this.advice);
}

const _allergy = 'حساسية أدوية';
const _thinners = 'سيولة الدم';
const _heart = 'قلب';
const _pressure = 'ضغط';
const _diabetes = 'سكر';
const _infectious = 'أمراض معدية';

/// Surgical steps (blood thinners matter); anaesthesia alone only needs the general check.
const _surgicalSteps = {'lux', 'ext', 'suture'};

/// What the doctor should double-check before this work.
/// [caseType] / [steps] narrow it to what is about to be done; with neither, only the always-relevant ones show.
/// Matching uses the default condition names; a condition renamed in the admin panel will not match.
List<MedicalAlert> medicalAlerts(Patient p, {String? caseType, Iterable<String> steps = const []}) {
  final surgical = caseType == CaseTypes.extraction || steps.any(_surgicalSteps.contains);
  final sedating = surgical || steps.contains('anes');
  final out = <MedicalAlert>[];
  for (final c in p.conditions) {
    switch (c.key) {
      case _allergy:
        out.add(MedicalAlert(c.key, c.note, 'تأكد من الدواء والمخدر قبل أي وصفة أو تخدير'));
      case kPregnancy:
        out.add(MedicalAlert(c.key, c.note, 'تجنّب الأشعة والأدوية غير الضرورية'));
      case _thinners:
        if (surgical) out.add(MedicalAlert(c.key, c.note, 'راجع السيولة قبل الخلع والجراحة'));
      case _heart || _pressure || _diabetes:
        if (sedating) out.add(MedicalAlert(c.key, c.note, 'راجع حالة المريض قبل التخدير والخلع'));
      case _infectious:
        out.add(MedicalAlert(c.key, c.note, 'احتياطات مكافحة العدوى'));
    }
  }
  return out;
}
