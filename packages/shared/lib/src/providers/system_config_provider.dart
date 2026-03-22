import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/services/auth_service.dart';

class SystemConfig {
  final bool maintenanceMode;
  final bool dbPaused;

  const SystemConfig({
    this.maintenanceMode = false,
    this.dbPaused = false,
  });
}

class SystemConfigNotifier extends StateNotifier<SystemConfig> {
  final Client _client;
  RealtimeSubscription? _subscription;

  SystemConfigNotifier(this._client) : super(const SystemConfig()) {
    _init();
  }

  Future<void> _init() async {
    final db = Databases(_client);
    try {
      final doc = await db.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.systemConfigCollection,
        documentId: 'main_config',
      );
      if (mounted) {
        state = SystemConfig(
          maintenanceMode: doc.data['maintenance_mode'] == true,
          dbPaused: doc.data['db_paused'] == true,
        );
      }
    } catch (e) {
      debugPrint('Failed to load initial system config: $e');
    }

    // Set up realtime sync!
    final realtime = Realtime(_client);
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.systemConfigCollection}.documents.main_config'
    ]);

    _subscription?.stream.listen((event) {
      final data = event.payload;
      if (mounted) {
        state = SystemConfig(
          maintenanceMode: data['maintenance_mode'] == true,
          dbPaused: data['db_paused'] == true,
        );
      }
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }
}

final systemConfigProvider = StateNotifierProvider<SystemConfigNotifier, SystemConfig>((ref) {
  final client = ref.watch(appwriteClientProvider);
  return SystemConfigNotifier(client);
});
