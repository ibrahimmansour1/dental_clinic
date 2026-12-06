import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'data/datasources/local_db.dart';
import 'data/datasources/media_store.dart';
import 'data/repositories/clinic_repository_impl.dart';
import 'presentation/providers/providers.dart';

/// Composition root: opens local storage and wires the data layer into Riverpod.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en_GB');
  await initializeDateFormatting('en_US');
  DateFormat.useNativeDigitsByDefaultFor('ar', false); // Western digits in every language (SPEC §6)

  final db = await LocalDb.open();
  final docs = await getApplicationDocumentsDirectory();
  final media = MediaStore(Directory(p.join(docs.path, 'media')));
  final repo = ClinicRepositoryImpl(db, media);

  runApp(ProviderScope(
    overrides: [
      repositoryProvider.overrideWithValue(repo),
      syncGatewayProvider.overrideWithValue(FakeSyncGateway()),
    ],
    child: const DentalClinicApp(),
  ));
}
