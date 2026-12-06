import '../entities/clinic_data.dart';
import '../entities/common.dart';
import '../usecases/clinic_rules.dart';

/// Where a list of photos lives (prototype `holder(spec)`).
sealed class PhotoHolder {
  const PhotoHolder();
  List<PhotoRef> read(ClinicData d);
  ClinicData write(ClinicData d, List<PhotoRef> photos);
}

class PatientDocs extends PhotoHolder {
  final String patientId;
  const PatientDocs(this.patientId);
  @override
  List<PhotoRef> read(ClinicData d) => d.patient(patientId)?.documents ?? const [];
  @override
  ClinicData write(ClinicData d, List<PhotoRef> photos) {
    final p = d.patient(patientId);
    return p == null ? d : ClinicRules.putPatient(d, p.copyWith(documents: photos));
  }
}

class CasePhotos extends PhotoHolder {
  final String caseId;
  const CasePhotos(this.caseId);
  @override
  List<PhotoRef> read(ClinicData d) => d.caseById(caseId)?.photos ?? const [];
  @override
  ClinicData write(ClinicData d, List<PhotoRef> photos) {
    final c = d.caseById(caseId);
    return c == null ? d : ClinicRules.putCase(d, c.copyWith(photos: photos));
  }
}

class CaseFinals extends PhotoHolder {
  final String caseId;
  const CaseFinals(this.caseId);
  @override
  List<PhotoRef> read(ClinicData d) => d.caseById(caseId)?.finals ?? const [];
  @override
  ClinicData write(ClinicData d, List<PhotoRef> photos) {
    final c = d.caseById(caseId);
    return c == null ? d : ClinicRules.putCase(d, c.copyWith(finals: photos));
  }
}

class EventPhotos extends PhotoHolder {
  final String caseId, eventId;
  final bool after;
  const EventPhotos(this.caseId, this.eventId, {required this.after});
  @override
  List<PhotoRef> read(ClinicData d) {
    final e = d.caseById(caseId)?.events.where((x) => x.id == eventId).firstOrNull;
    return e == null ? const [] : (after ? e.after : e.before);
  }

  @override
  ClinicData write(ClinicData d, List<PhotoRef> photos) {
    final c = d.caseById(caseId);
    if (c == null) return d;
    return ClinicRules.putCase(
        d,
        c.copyWith(events: [
          for (final e in c.events)
            e.id == eventId ? (after ? e.copyWith(after: photos) : e.copyWith(before: photos)) : e
        ]));
  }
}
