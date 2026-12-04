// Riverpod wiring of the garden database, its repository, backup service and
// the live snapshot stream that every screen watches.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'garden_backup.dart';
import 'garden_database.dart';
import 'garden_repository.dart';
import 'garden_snapshot.dart';

final databaseProvider = Provider<GardenDatabase>((ref) {
  final db = GardenDatabase.onDevice();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<GardenRepository>(
  (ref) => GardenRepository(ref.watch(databaseProvider)),
);

final backupProvider = Provider<GardenBackup>(
  (ref) => GardenBackup(ref.watch(databaseProvider)),
);

final snapshotProvider = StreamProvider<GardenSnapshot>(
  (ref) => ref.watch(repositoryProvider).watchSnapshot(),
);
