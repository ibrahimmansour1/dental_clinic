import 'dart:io';
import 'dart:typed_data';

import '../entities/booking.dart';
import '../entities/clinic_data.dart';
import '../entities/clinic_extras.dart';
import '../entities/dental_case.dart';
import '../entities/patient.dart';

class PendingCounts {
  final int data;
  final int media;
  const PendingCounts(this.data, this.media);
  int get total => data + media;
}

/// Single source of truth for persisted data. Implementations must work fully offline;
/// every write is also an outbox entry (dirty row / tombstone) for later sync.
abstract interface class ClinicRepository {
  Future<ClinicData?> load(); // null = first launch (nothing stored yet)

  Future<void> savePatient(Patient p);
  Future<void> deletePatient(String id);
  Future<void> saveCase(DentalCase c);
  Future<void> deleteCase(String id);
  Future<void> saveBooking(Booking b);
  Future<void> deleteBooking(String id);
  Future<void> saveCampaign(Campaign a);
  Future<void> deleteCampaign(String id);
  Future<void> savePortfolio(Portfolio p);
  /// [sync] = false for device-only preferences (theme, language...) that need no upload.
  Future<void> saveSettings(AppSettings s, {bool sync = true});

  /// Replaces patients, cases, campaigns and portfolio (wipe / restore samples).
  Future<void> replaceAll(ClinicData d);

  // media
  Future<String> saveMedia(Uint8List bytes, {String? id});
  Future<void> deleteMedia(Iterable<String> ids);
  Future<void> deleteAllMedia();
  File mediaFile(String id);

  // sync outbox
  Future<PendingCounts> pending();
  Future<void> markSynced();
}

/// Remote backend contract. No backend exists yet (SPEC §7); a fake gateway is wired in.
abstract interface class SyncGateway {
  Future<bool> push(PendingCounts pending);
}
