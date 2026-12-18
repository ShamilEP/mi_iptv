import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/app/app_environment.dart';
import 'package:mi_iptv/app/client_kind.dart';
import 'package:mi_iptv/app/di/app_dependencies.dart';
import 'package:mi_iptv/core/images/image_pipeline.dart';
import 'package:mi_iptv/core/network/authenticating_api_client.dart';
import 'package:mi_iptv/core/network/memory_connectivity_monitor.dart';
import 'package:mi_iptv/core/network/openapi/mi_iptv_api_client.dart';
import 'package:mi_iptv/core/network/realtime/memory_realtime_client.dart';
import 'package:mi_iptv/core/oem/oem_compatibility.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/features/catalog/data/repositories/in_memory_catalog_repository.dart';
import 'package:mi_iptv/core/l10n/locale_controller.dart';
import 'package:mi_iptv/features/catalog/domain/services/companion_local_cache.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_remote_key.dart';
import 'package:mi_iptv/features/devices/domain/usecases/send_companion_transport_command.dart';
import 'package:mi_iptv/features/player/data/adapters/memory_media_player_controller.dart';
import 'package:mi_iptv/features/player/domain/services/playback_retry_coordinator.dart';
import 'package:mi_iptv/features/player/domain/services/playback_session_coordinator.dart';
import 'package:mi_iptv/features/sync/data/gateways/api_sync_remote_gateway.dart';
import 'package:mi_iptv/features/sync/data/repositories/in_memory_sync_repository.dart';
import 'package:mi_iptv/features/sync/domain/services/offline_sync_engine.dart';
import 'package:mi_iptv/features/sync/domain/usecases/resolve_sync_conflict.dart';

void main() {
  tearDown(AppDependencies.debugReset);

  test('mount exposes clientKind and environment', () {
    AppDependencies.mount(
      AppDependencies(
        clientKind: ClientKind.companion,
        environment: AppEnvironment.qa,
      ),
    );
    expect(AppDependencies.isMounted, isTrue);
    expect(AppDependencies.instance.clientKind, ClientKind.companion);
    expect(AppDependencies.instance.environment, AppEnvironment.qa);
  });

  test('environment defaults to dev when omitted', () {
    AppDependencies.mount(AppDependencies(clientKind: ClientKind.tv));
    expect(AppDependencies.instance.environment, AppEnvironment.dev);
  });

  test(
    'TV and Companion share catalog, sync, and secure-storage graph types',
    () {
      AppDependencies.mount(AppDependencies(clientKind: ClientKind.tv));
      final tv = AppDependencies.instance;
      expect(tv.catalogRepository, isA<InMemoryCatalogRepository>());
      expect(tv.syncRepository, isA<InMemorySyncRepository>());
      expect(tv.syncConflictResolver, isA<ResolveSyncConflict>());
      expect(tv.syncRemoteGateway, isA<ApiSyncRemoteGateway>());
      expect(tv.offlineSyncEngine, isA<OfflineSyncEngine>());
      expect(tv.secureStorage, isNotNull);
      expect(tv.sessionTokenStore, isNotNull);
      expect(tv.authRepository, isNotNull);
      expect(tv.registerAccount, isNotNull);
      expect(tv.loginAccount, isNotNull);
      expect(tv.pairingSecureStore, isNotNull);
      expect(tv.sourceCredentialStore, isNotNull);
      expect(tv.localMediaStore, isA<MemoryLocalMediaStore>());
      expect(tv.linkedTvStatusStore, isA<LocalLinkedTvStatusStore>());
      expect(tv.devicesRepository, isNotNull);
      expect(tv.listLinkedTvs, isNotNull);
      expect(tv.renameLinkedTv, isNotNull);
      expect(tv.selectActiveTv, isNotNull);
      expect(tv.companionLocalCache, isA<CompanionLocalCache>());
      expect(tv.localeController, isA<LocaleController>());
      expect(tv.connectivity, isA<MemoryConnectivityMonitor>());
      expect(tv.offlineMode, isNotNull);
      expect(tv.oemCompatibility, isA<OemCompatibility>());
      expect(tv.imagePipeline, isA<ImagePipeline>());
      expect(tv.mediaPlayer, isA<MemoryMediaPlayerController>());
      expect(tv.playbackSession, isA<PlaybackSessionCoordinator>());
      expect(tv.playbackRetry, isA<PlaybackRetryCoordinator>());
      expect(tv.apiClient, isA<AuthenticatingApiClient>());
      expect(tv.api, isA<MiIptvApiClient>());
      expect(tv.realtime, isA<MemoryRealtimeClient>());
      expect(tv.sendCompanionRemoteKey, isA<SendCompanionRemoteKey>());
      expect(
        tv.sendCompanionTransportCommand,
        isA<SendCompanionTransportCommand>(),
      );

      AppDependencies.mount(AppDependencies(clientKind: ClientKind.companion));
      final companion = AppDependencies.instance;
      expect(companion.catalogRepository, isA<InMemoryCatalogRepository>());
      expect(companion.syncRepository, isA<InMemorySyncRepository>());
      expect(companion.sessionTokenStore, isNotNull);
      expect(companion.mediaPlayer, isA<MemoryMediaPlayerController>());
      expect(companion.playbackRetry, isA<PlaybackRetryCoordinator>());
      expect(companion.api, isA<MiIptvApiClient>());
      expect(companion.realtime, isA<MemoryRealtimeClient>());
      expect(
        companion.sendCompanionTransportCommand,
        isA<SendCompanionTransportCommand>(),
      );
    },
  );

  test('instance throws before mount', () {
    expect(AppDependencies.isMounted, isFalse);
    expect(() => AppDependencies.instance, throwsStateError);
  });
}
