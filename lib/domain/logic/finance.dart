import '../../core/utils/dates.dart';
import '../entities/clinic_data.dart';
import '../entities/clinic_extras.dart';
import '../entities/dental_case.dart';

/// Money and statistics rules (SPEC §5), cash basis: a month = month of the event's own date.
double paidOf(DentalCase c) => c.sessions.fold(0.0, (s, x) => s + x.paid);
double remainingOf(DentalCase c) {
  if (c.isPlanned) return 0; // not started: nothing is owed yet
  final r = c.total - paidOf(c);
  return r > 0 ? r : 0;
}

int minutesOf(DentalCase c) => c.sessions.fold(0, (s, x) => s + x.minutes);
double materialsOf(DentalCase c) => c.sessions.fold(0.0, (s, x) => s + x.materialsTotal);

double patientRemaining(ClinicData d, String patientId) =>
    d.cases.where((c) => c.patientId == patientId).fold(0.0, (s, c) => s + remainingOf(c));

/// share% = case override -> clinic default (Settings) -> 100.
double shareOf(DentalCase c, AppSettings s) => c.share ?? s.shares[c.clinic] ?? 100;

class FinanceSummary {
  double gross = 0, mine = 0, materials = 0, lab = 0;
  int n = 0;
  double get net => mine - materials - lab;
}

FinanceSummary calcFinance(Iterable<DentalCase> cases, String period, AppSettings s) {
  final r = FinanceSummary();
  for (final c in cases) {
    final sh = shareOf(c, s) / 100;
    var g = 0.0, m = 0.0, l = 0.0;
    for (final x in c.sessions) {
      if (inPeriod(x.date, period)) {
        g += x.paid;
        m += x.materialsTotal;
      }
    }
    if (c.lab != null && inPeriod(c.lab!.date, period)) l = c.lab!.amount;
    if (g != 0 || m != 0 || l != 0) r.n++;
    r.gross += g;
    r.mine += g * sh;
    r.materials += m;
    r.lab += l;
  }
  return r;
}

/// Ad spend booked on the campaign's own date (not allocated to clinics).
double adSpend(List<Campaign> campaigns, String period, {String? id}) => campaigns
    .where((a) => (id == null || a.id == id) && inPeriod(a.date, period))
    .fold(0.0, (t, a) => t + a.spend);

/// Procedure type -> number of cases with activity in the period.
Map<String, int> typeCounts(Iterable<DentalCase> cases, String period) {
  final m = <String, int>{};
  for (final c in cases) {
    final has = period == 'all' ||
        c.sessions.any((x) => inPeriod(x.date, period)) ||
        (c.sessions.isEmpty && inPeriod(ymd(DateTime.fromMillisecondsSinceEpoch(c.createdAt)), period));
    if (has) m[c.type] = (m[c.type] ?? 0) + 1;
  }
  return m;
}

/// Case profit card numbers.
class CaseProfit {
  final double gross, share, mine, materials, lab;
  const CaseProfit(this.gross, this.share, this.mine, this.materials, this.lab);
  double get net => mine - materials - lab;
}

CaseProfit caseProfit(DentalCase c, AppSettings s) {
  final g = paidOf(c), sh = shareOf(c, s);
  return CaseProfit(g, sh, g * sh / 100, materialsOf(c), c.lab?.amount ?? 0);
}
