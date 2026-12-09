import 'package:flutter/material.dart';

import '../features/case_detail/case_screen.dart';
import '../features/patient/patient_screen.dart';

/// Navigation helpers. Each tab has its own Navigator (tab bar stays visible), like the prototype.
Route<T> pageRoute<T>(Widget page, {String? name, Object? arguments}) =>
    MaterialPageRoute<T>(builder: (_) => page, settings: RouteSettings(name: name, arguments: arguments));

Future<T?> pushPage<T>(BuildContext context, Widget page, {String? name}) =>
    Navigator.of(context).push<T>(pageRoute(page, name: name));

String patientRouteName(String id) => 'patient:$id';

void openPatient(BuildContext context, String patientId, {String? initialTab}) =>
    pushPage(context, PatientScreen(patientId: patientId, initialTab: initialTab), name: patientRouteName(patientId));

/// Opens a case with its patient underneath (back from the case shows the patient file).
Future<void> openCase(BuildContext context, String caseId, {required String patientId, bool startVisit = false}) async {
  final nav = Navigator.of(context);
  final here = ModalRoute.of(context)?.settings.name;
  if (here != patientRouteName(patientId)) {
    nav.push(pageRoute(PatientScreen(patientId: patientId, initialTab: 'cases'), name: patientRouteName(patientId)));
  }
  await nav.push(pageRoute(CaseScreen(caseId: caseId, startVisit: startVisit), name: 'case:$caseId', arguments: patientId));
}

/// From a case: go back to its patient if that is the previous page, otherwise open it.
void openPatientFromCase(BuildContext context, String patientId) {
  final args = ModalRoute.of(context)?.settings.arguments;
  if (args == patientId && Navigator.of(context).canPop()) {
    Navigator.of(context).pop();
  } else {
    openPatient(context, patientId, initialTab: 'cases');
  }
}
