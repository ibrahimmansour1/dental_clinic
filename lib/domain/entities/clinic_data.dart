import '../../core/constants/clinical.dart';
import 'booking.dart';
import 'clinic_extras.dart';
import 'dental_case.dart';
import 'patient.dart';

/// Immutable snapshot of everything the app shows. Produced by the repository,
/// held by the ClinicController, read by every screen.
class ClinicData {
  final List<Patient> patients;
  final List<DentalCase> cases;
  final List<Campaign> campaigns;
  final List<Booking> bookings;
  final Portfolio portfolio;
  final AppSettings settings;

  const ClinicData({
    this.patients = const [],
    this.cases = const [],
    this.campaigns = const [],
    this.bookings = const [],
    this.portfolio = const Portfolio(),
    this.settings = const AppSettings(),
  });

  Patient? patient(String id) {
    for (final p in patients) {
      if (p.id == id) return p;
    }
    return null;
  }

  DentalCase? caseById(String id) {
    for (final c in cases) {
      if (c.id == id) return c;
    }
    return null;
  }

  Booking? booking(String id) {
    for (final b in bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  Campaign? campaign(String id) {
    for (final c in campaigns) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<DentalCase> casesOf(String patientId) =>
      cases.where((c) => c.patientId == patientId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Effective editable option list (admin override or default).
  List<String> list(String key) {
    if (key == ListKeys.clinics) return settings.clinics;
    if (key == ListKeys.assistants) return settings.assistants;
    return settings.lists[key] ?? kDefaultLists[key] ?? const [];
  }

  bool feature(String k) => settings.feature(k);
  bool get statsOn => settings.statsEnabled && feature('stats');

  /// Types shown in the "new procedure" picker.
  List<String> get pickerTypes => [
        ...CaseTypes.base.where((t) => !settings.hiddenTypes.contains(t)),
        ...settings.customTypes,
        CaseTypes.other,
      ];

  /// Portfolio items whose case still exists.
  List<PortfolioItem> get portfolioItems =>
      portfolio.items.where((x) => x.isCustom || caseById(x.caseId) != null).toList();

  ClinicData copyWith({
    List<Patient>? patients,
    List<DentalCase>? cases,
    List<Campaign>? campaigns,
    List<Booking>? bookings,
    Portfolio? portfolio,
    AppSettings? settings,
  }) =>
      ClinicData(
        patients: patients ?? this.patients,
        cases: cases ?? this.cases,
        campaigns: campaigns ?? this.campaigns,
        bookings: bookings ?? this.bookings,
        portfolio: portfolio ?? this.portfolio,
        settings: settings ?? this.settings,
      );
}
