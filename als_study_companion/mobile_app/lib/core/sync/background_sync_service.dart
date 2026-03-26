import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:backend_services/backend_services.dart';
import 'package:shared_core/shared_core.dart';
import '../database/database_helper.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      const supabaseUrl     = String.fromEnvironment('SUPABASE_URL');
      const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );

      final dbService   = SupabaseDatabaseService(client: Supabase.instance.client);
      final syncService = SyncService(databaseService: dbService);

      const pushableTables = [
        ('progress',      DbConstants.tableProgress),
        ('sessions',      DbConstants.tableSessions),
        ('announcements', DbConstants.tableAnnouncements),
        ('lessons',       DbConstants.tableLessons),
        ('quizzes',       DbConstants.tableQuizzes),
      ];

      final db = DatabaseHelper.instance;
      int pushedCount = 0;

      for (final (remoteTable, localTable) in pushableTables) {
        final pending = await db.queryWhere(
          localTable,
          where: "sync_status != ?",
          whereArgs: ['synced'],
        );

        if (pending.isNotEmpty) {
          final toPush = pending.map((record) {
            final map = Map<String, dynamic>.from(record);
            map.remove('sync_status');
            return map;
          }).toList();

          await syncService.pushDocuments(remoteTable, toPush);

          for (final record in pending) {
            final id = record['id'] as String?;
            if (id == null) continue;
            await db.update(localTable, {'sync_status': 'synced'}, id);
            pushedCount++;
          }
        }
      }

      debugPrint('Background Sync: pushed $pushedCount records.');
      return Future.value(true);
    } catch (e) {
      debugPrint('Background Sync Error: $e');
      return Future.value(false);
    }
  });
}

class BackgroundSyncService {
  static const String syncTaskName = "com.als.study.companion.sync_task";

  static Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );

    await Workmanager().registerPeriodicTask(
      "periodic-sync-task",
      syncTaskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }
}