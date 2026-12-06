import 'package:dental_clinic/core/theme/app_theme.dart';
import 'package:dental_clinic/core/theme/skins.dart';
import 'package:dental_clinic/data/seed/demo_seed.dart';
import 'dart:io';

import 'package:dental_clinic/domain/entities/clinic_data.dart';
import 'package:dental_clinic/domain/repositories/clinic_repository.dart';
import 'package:dental_clinic/presentation/features/admin/admin_screen.dart';
import 'package:dental_clinic/presentation/features/case_detail/case_screen.dart';
import 'package:dental_clinic/presentation/features/cases_log/cases_log_screen.dart';
import 'package:dental_clinic/presentation/features/patient/patient_screen.dart';
import 'package:dental_clinic/presentation/features/patients/patients_screen.dart';
import 'package:dental_clinic/presentation/features/today/today_screen.dart';
import 'package:dental_clinic/presentation/features/portfolio/portfolio_screen.dart';
import 'package:dental_clinic/presentation/features/settings/settings_screen.dart';
import 'package:dental_clinic/presentation/features/stats/stats_screen.dart';
import 'package:dental_clinic/presentation/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeClinic extends ClinicController {
  @override
  Future<ClinicData> build() async => DemoSeed.build();
}

class _FakeRepo implements ClinicRepository {
  @override
  File mediaFile(String id) => File('/nonexistent/$id');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeSync extends SyncController {
  @override
  SyncState build() => const SyncState();
}

class _Unlocked extends AdminUnlocked {
  @override
  bool build() => true;
}

Future<void> _pump(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      repositoryProvider.overrideWithValue(_FakeRepo()),
      clinicProvider.overrideWith(_FakeClinic.new),
      syncProvider.overrideWith(_FakeSync.new),
      adminUnlockedProvider.overrideWith(_Unlocked.new),
    ],
    child: Consumer(builder: (context, ref, _) {
      final ok = ref.watch(clinicProvider).hasValue;
      return MaterialApp(
        theme: buildTheme(AppColors.of(kSkins.first, false)),
        home: Directionality(textDirection: TextDirection.rtl, child: ok ? screen : const SizedBox()),
      );
    }),
  ));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en_GB');
    await initializeDateFormatting('en_US');
  });
  testWidgets('portfolio', (t) async => _pump(t, const PortfolioScreen()));
  testWidgets('stats', (t) async => _pump(t, const StatsScreen()));
  testWidgets('settings', (t) async => _pump(t, const SettingsScreen()));
  testWidgets('admin', (t) async => _pump(t, const AdminScreen()));
  testWidgets('today', (t) async => _pump(t, const TodayScreen()));
  testWidgets('patients', (t) async => _pump(t, const PatientsScreen()));
  for (final id in ['p1', 'p2', 'p3', 'p4']) {
    testWidgets('patient $id', (t) async => _pump(t, PatientScreen(patientId: id)));
  }
  for (final tab in ['file', 'dx', 'cases']) {
    testWidgets('patient p1 tab $tab', (t) async => _pump(t, PatientScreen(patientId: 'p1', initialTab: tab)));
  }
  for (final id in ['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7']) {
    testWidgets('case $id', (t) async => _pump(t, CaseScreen(caseId: id)));
  }
  testWidgets('cases log', (t) async => _pump(t, const CasesLogScreen()));
}
