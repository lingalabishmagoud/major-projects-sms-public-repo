import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:shared/src/services/auth_service.dart';

/// Exposes the latest realtime event for the database.
class GlobalSyncEvent {
  final RealtimeMessage message;
  final String collectionId;
  final String action; // create, update, delete

  GlobalSyncEvent(this.message, this.collectionId, this.action);
}

class GlobalSyncNotifier extends StateNotifier<GlobalSyncEvent?> {
  final Client _client;
  RealtimeSubscription? _subscription;

  GlobalSyncNotifier(this._client) : super(null) {
    _init();
  }

  void _init() {
    final realtime = Realtime(_client);
    // Listen to ALL collections in the database!
    _subscription = realtime.subscribe([
      'databases.${AppwriteConstants.databaseId}.collections.*.documents',
    ]);

    _subscription?.stream.listen((event) {
      final channels = event.channels.join(',');
      String collectionId = '';
      String action = 'unknown';

      // Extract collection ID
      final collMatch = RegExp(r'collections\.([\w_]+)\.documents').firstMatch(channels);
      if (collMatch != null) {
        collectionId = collMatch.group(1) ?? '';
      }

      // Extract action
      final eventsStr = event.events.join(',');
      if (eventsStr.contains('.create')) action = 'create';
      else if (eventsStr.contains('.update')) action = 'update';
      else if (eventsStr.contains('.delete')) action = 'delete';

      if (collectionId.isNotEmpty) {
        state = GlobalSyncEvent(event, collectionId, action);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }
}

final globalSyncProvider = StateNotifierProvider<GlobalSyncNotifier, GlobalSyncEvent?>((ref) {
  final client = ref.watch(appwriteClientProvider);
  return GlobalSyncNotifier(client);
});
