import '../../core/images/image_pipeline.dart';
import '../../core/images/image_pipeline_config.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_config.dart';
import '../../core/network/authenticating_api_client.dart';
import '../../core/network/connectivity_monitor.dart';
import '../../core/network/memory_api_client.dart';
import '../../core/network/memory_connectivity_monitor.dart';
import '../../core/network/offline_mode_resolver.dart';
import '../../core/network/openapi/mi_iptv_api_client.dart';
import '../../core/network/realtime/memory_realtime_client.dart';
import '../../core/network/realtime/realtime_client.dart';
import '../../core/oem/oem_compatibility.dart';
import '../../core/persistence/local_media_store.dart';
import '../../core/persistence/memory_local_media_store.dart';
import '../../core/storage/memory_secure_storage.dart';
import '../../core/storage/secure_storage.dart';
import '../../features/auth/data/network/session_token_refresher.dart';
import '../../features/auth/data/repositories/api_auth_repository.dart';
import '../../features/auth/data/repositories/secure_session_token_store.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/repositories/session_token_store.dart';
import '../../features/auth/domain/usecases/login_account.dart';
import '../../features/auth/domain/usecases/register_account.dart';
import '../../features/catalog/data/repositories/in_memory_catalog_repository.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/domain/services/companion_local_cache.dart';
import '../../features/devices/data/gateways/realtime_companion_remote_command_gateway.dart';
import '../../features/devices/data/repositories/api_devices_repository.dart';
import '../../features/devices/data/repositories/local_linked_tv_status_store.dart';
import '../../features/devices/data/repositories/local_self_device_id_store.dart';
import '../../features/devices/data/repositories/secure_pairing_store.dart';
import '../../features/devices/domain/repositories/devices_repository.dart';
import '../../features/devices/domain/repositories/linked_tv_status_store.dart';
import '../../features/devices/domain/repositories/pairing_secure_store.dart';
import '../../features/devices/domain/repositories/self_device_id_store.dart';
import '../../features/devices/domain/usecases/list_linked_tvs.dart';
import '../../features/devices/domain/usecases/rename_linked_tv.dart';
import '../../features/devices/domain/usecases/select_active_tv.dart';
import '../../features/devices/domain/usecases/send_companion_remote_key.dart';
import '../../features/devices/domain/usecases/send_companion_transport_command.dart';
import '../../features/devices/domain/usecases/send_content_to_tv.dart';
import '../../features/player/data/adapters/memory_media_player_controller.dart';
import '../../features/player/data/adapters/memory_playback_session_host.dart';
import '../../features/player/domain/repositories/media_player_controller.dart';
import '../../features/player/domain/repositories/playback_session_host.dart';
import '../../features/player/domain/services/playback_retry_coordinator.dart';
import '../../features/player/domain/services/playback_retry_policy.dart';
import '../../features/player/domain/services/playback_session_coordinator.dart';
import '../../features/profiles/data/repositories/api_profiles_repository.dart';
import '../../features/profiles/domain/repositories/profiles_repository.dart';
import '../../features/profiles/domain/usecases/save_onboarding_preferences.dart';
import '../../features/sources/data/repositories/api_sources_repository.dart';
import '../../features/sources/data/repositories/secure_source_credential_store.dart';
import '../../features/sources/domain/repositories/source_credential_store.dart';
import '../../features/sources/domain/repositories/sources_repository.dart';
import '../../features/sources/domain/usecases/add_and_test_source.dart';
import '../../features/sync/data/gateways/api_sync_remote_gateway.dart';
import '../../features/sync/data/repositories/in_memory_sync_repository.dart';
import '../../features/sync/domain/repositories/sync_remote_gateway.dart';
import '../../features/sync/domain/repositories/sync_repository.dart';
import '../../features/sync/domain/services/offline_sync_engine.dart';
import '../../features/sync/domain/usecases/resolve_sync_conflict.dart';
import '../app_environment.dart';
import '../client_kind.dart';

/// Manual composition root (CMP-002 / TV-002 / TV-005 / CMP-004 / CMP-005 /
/// CMP-006 / CMP-008 / CMP-030 / CMP-031 / CMP-033 / TV-007 / TV-008 / TV-009 / TV-010 / TV-011 /
/// TV-012 / TV-021 / TV-023 / TV-024 / TV-050 / TV-052 / TV-054).
///
/// TV and Companion mount the **same** shared domain graph; only [clientKind]
/// (and later surface adapters) differ. No third-party DI until approved.
///
/// [secureStorage] defaults to [MemorySecureStorage] for unit tests.
/// Device [bootstrap] injects [FlutterSecureStorageAdapter] (CMP-005 / TV-008).
/// [localMediaStore] defaults to [MemoryLocalMediaStore] for unit tests;
/// device [bootstrap] injects [DriftLocalMediaStore] (TV-007).
/// [connectivity] defaults to [MemoryConnectivityMonitor] for unit tests;
/// device [bootstrap] injects [PollingConnectivityMonitor] (TV-010).
/// [oemCompatibility] defaults to [OemCompatibility.unknown]; TV [bootstrap]
/// resolves from Android `Build.*` (TV-011).
/// [imagePipeline] defaults from OEM / Companion budgets (TV-012).
/// [mediaPlayer] defaults to [MemoryMediaPlayerController]; TV [bootstrap]
/// injects [Media3PlayerAdapter] (TV-050). Lifecycle is owned here / native
/// engine — not by player screens.
/// [playbackSession] defaults to memory host; TV [bootstrap] injects Android
/// audio-focus / keep-screen-on / HDMI host (TV-052).
/// [playbackRetry] wraps [mediaPlayer] with capped exponential backoff (TV-054).
/// [transportClient] defaults to [MemoryApiClient] for unit tests; device
/// [bootstrap] injects [HttpApiClient]. Auth interceptor + refresh wrap that
/// transport into [apiClient] / [api] (CMP-004 / TV-006).
/// [realtime] defaults to [MemoryRealtimeClient] for unit tests; device
/// [bootstrap] injects [IoWebSocketRealtimeClient] (CMP-033).
/// [offlineSyncEngine] defaults to [OfflineSyncEngine] over [ApiSyncRemoteGateway]
/// (TV-009); tests may inject a memory remote gateway.
final class AppDependencies {
  factory AppDependencies({
    required ClientKind clientKind,
    AppEnvironment environment = AppEnvironment.dev,
    CatalogRepository? catalogRepository,
    SyncRepository? syncRepository,
    SecureStorage? secureStorage,
    SessionTokenStore? sessionTokenStore,
    AuthRepository? authRepository,
    RegisterAccount? registerAccount,
    LoginAccount? loginAccount,
    PairingSecureStore? pairingSecureStore,
    SourceCredentialStore? sourceCredentialStore,
    SourcesRepository? sourcesRepository,
    AddAndTestSource? addAndTestSource,
    ProfilesRepository? profilesRepository,
    SaveOnboardingPreferences? saveOnboardingPreferences,
    LocalMediaStore? localMediaStore,
    LinkedTvStatusStore? linkedTvStatusStore,
    SelfDeviceIdStore? selfDeviceIdStore,
    DevicesRepository? devicesRepository,
    SendContentToTv? sendContentToTv,
    CompanionLocalCache? companionLocalCache,
    LocaleController? localeController,
    ConnectivityMonitor? connectivity,
    OemCompatibility? oemCompatibility,
    ImagePipeline? imagePipeline,
    MediaPlayerController? mediaPlayer,
    PlaybackSessionHost? playbackSessionHost,
    PlaybackSessionCoordinator? playbackSession,
    PlaybackRetryCoordinator? playbackRetry,
    PlaybackRetryPolicy retryPolicy = PlaybackRetryPolicy.defaults,
    ResolveSyncConflict syncConflictResolver = const ResolveSyncConflict(),
    SyncRemoteGateway? syncRemoteGateway,
    OfflineSyncEngine? offlineSyncEngine,
    ApiConfig? apiConfig,
    ApiClient? transportClient,
    ApiClient? apiClient,
    MiIptvApiClient? api,
    RealtimeClient? realtime,
    SendCompanionRemoteKey? sendCompanionRemoteKey,
    SendCompanionTransportCommand? sendCompanionTransportCommand,
  }) {
    final storage = secureStorage ?? MemorySecureStorage();
    final player = mediaPlayer ?? MemoryMediaPlayerController();
    final mediaStore = localMediaStore ?? MemoryLocalMediaStore();
    final linkedTvStore =
        linkedTvStatusStore ?? LocalLinkedTvStatusStore(mediaStore);
    final companionCache =
        companionLocalCache ??
        CompanionLocalCache(
          mediaStore: mediaStore,
          linkedTvStatusStore: linkedTvStore,
        );
    final network = connectivity ?? MemoryConnectivityMonitor();
    final oem = oemCompatibility ?? OemCompatibility.unknown();
    final images =
        imagePipeline ??
        ImagePipeline(
          config: clientKind == ClientKind.companion
              ? ImagePipelineConfig.companionDefault
              : ImagePipelineConfig.forOem(oem.profile),
        );
    final sessionHost = playbackSessionHost ?? MemoryPlaybackSessionHost();
    final locales = localeController ?? LocaleController(store: mediaStore);
    final tokens = sessionTokenStore ?? SecureSessionTokenStore(storage);
    final resolvedApiConfig =
        apiConfig ?? ApiConfig.resolve(fallback: environment.defaultApiBaseUrl);
    final transport = transportClient ?? MemoryApiClient();
    final refreshApi = MiIptvApiClient(transport);
    final authenticating = AuthenticatingApiClient(
      inner: transport,
      tokenSource: StoreAccessTokenSource(tokens),
      tokenRefresher: StoreSessionTokenRefresher(
        store: tokens,
        refreshClient: refreshApi,
      ),
    );
    final resolvedClient = apiClient ?? authenticating;
    final resolvedApi = api ?? MiIptvApiClient(resolvedClient);
    final resolvedRealtime = realtime ?? MemoryRealtimeClient();
    final devices = devicesRepository ?? ApiDevicesRepository(resolvedApi);
    final selfDevice =
        selfDeviceIdStore ?? LocalSelfDeviceIdStore(mediaStore);
    final auth =
        authRepository ??
        ApiAuthRepository(api: resolvedApi, selfDeviceIdStore: selfDevice);
    final register =
        registerAccount ??
        RegisterAccount(auth: auth, sessionTokenStore: tokens);
    final login =
        loginAccount ?? LoginAccount(auth: auth, sessionTokenStore: tokens);
    final sourceCredentials =
        sourceCredentialStore ?? SecureSourceCredentialStore(storage);
    final sources = sourcesRepository ?? ApiSourcesRepository(resolvedApi);
    final addSource =
        addAndTestSource ??
        AddAndTestSource(sources: sources, credentialStore: sourceCredentials);
    final profiles = profilesRepository ?? ApiProfilesRepository(resolvedApi);
    final savePrefs = saveOnboardingPreferences ??
        SaveOnboardingPreferences(profiles: profiles);
    final syncRemote = syncRemoteGateway ?? ApiSyncRemoteGateway(resolvedApi);
    final syncEngine =
        offlineSyncEngine ??
        OfflineSyncEngine(
          store: mediaStore,
          remote: syncRemote,
          conflictResolver: syncConflictResolver,
        );
    return AppDependencies._(
      clientKind: clientKind,
      environment: environment,
      catalogRepository: catalogRepository ?? InMemoryCatalogRepository(),
      syncConflictResolver: syncConflictResolver,
      syncRepository:
          syncRepository ??
          InMemorySyncRepository(conflictResolver: syncConflictResolver),
      syncRemoteGateway: syncRemote,
      offlineSyncEngine: syncEngine,
      secureStorage: storage,
      sessionTokenStore: tokens,
      authRepository: auth,
      registerAccount: register,
      loginAccount: login,
      pairingSecureStore: pairingSecureStore ?? SecurePairingStore(storage),
      sourceCredentialStore: sourceCredentials,
      sourcesRepository: sources,
      addAndTestSource: addSource,
      profilesRepository: profiles,
      saveOnboardingPreferences: savePrefs,
      localMediaStore: mediaStore,
      linkedTvStatusStore: linkedTvStore,
      devicesRepository: devices,
      listLinkedTvs: ListLinkedTvs(
        devices: devices,
        activeTvStore: linkedTvStore,
      ),
      renameLinkedTv: RenameLinkedTv(
        devices: devices,
        activeTvStore: linkedTvStore,
      ),
      selectActiveTv: SelectActiveTv(activeTvStore: linkedTvStore),
      selfDeviceIdStore: selfDevice,
      sendContentToTv:
          sendContentToTv ??
          SendContentToTv(
            devices: devices,
            activeTvStore: linkedTvStore,
            selfDeviceIdStore: selfDevice,
          ),
      companionLocalCache: companionCache,
      localeController: locales,
      connectivity: network,
      offlineMode: OfflineModeResolver(
        connectivity: network,
        localMediaStore: mediaStore,
      ),
      oemCompatibility: oem,
      imagePipeline: images,
      mediaPlayer: player,
      playbackSessionHost: sessionHost,
      playbackSession:
          playbackSession ??
          PlaybackSessionCoordinator(player: player, host: sessionHost),
      playbackRetry:
          playbackRetry ??
          PlaybackRetryCoordinator(player: player, policy: retryPolicy),
      apiConfig: resolvedApiConfig,
      apiClient: resolvedClient,
      api: resolvedApi,
      realtime: resolvedRealtime,
      sendCompanionRemoteKey:
          sendCompanionRemoteKey ??
          SendCompanionRemoteKey(
            activeTv: linkedTvStore,
            gateway: RealtimeCompanionRemoteCommandGateway(resolvedRealtime),
          ),
      sendCompanionTransportCommand:
          sendCompanionTransportCommand ??
          SendCompanionTransportCommand(
            activeTv: linkedTvStore,
            gateway: RealtimeCompanionRemoteCommandGateway(resolvedRealtime),
          ),
    );
  }

  AppDependencies._({
    required this.clientKind,
    required this.environment,
    required this.catalogRepository,
    required this.syncRepository,
    required this.syncConflictResolver,
    required this.syncRemoteGateway,
    required this.offlineSyncEngine,
    required this.secureStorage,
    required this.sessionTokenStore,
    required this.authRepository,
    required this.registerAccount,
    required this.loginAccount,
    required this.pairingSecureStore,
    required this.sourceCredentialStore,
    required this.sourcesRepository,
    required this.addAndTestSource,
    required this.profilesRepository,
    required this.saveOnboardingPreferences,
    required this.localMediaStore,
    required this.linkedTvStatusStore,
    required this.devicesRepository,
    required this.listLinkedTvs,
    required this.renameLinkedTv,
    required this.selectActiveTv,
    required this.selfDeviceIdStore,
    required this.sendContentToTv,
    required this.companionLocalCache,
    required this.localeController,
    required this.connectivity,
    required this.offlineMode,
    required this.oemCompatibility,
    required this.imagePipeline,
    required this.mediaPlayer,
    required this.playbackSessionHost,
    required this.playbackSession,
    required this.playbackRetry,
    required this.apiConfig,
    required this.apiClient,
    required this.api,
    required this.realtime,
    required this.sendCompanionRemoteKey,
    required this.sendCompanionTransportCommand,
  });

  final ClientKind clientKind;
  final AppEnvironment environment;
  final CatalogRepository catalogRepository;
  final SyncRepository syncRepository;
  final ResolveSyncConflict syncConflictResolver;
  final SyncRemoteGateway syncRemoteGateway;
  final OfflineSyncEngine offlineSyncEngine;
  final SecureStorage secureStorage;
  final SessionTokenStore sessionTokenStore;
  final AuthRepository authRepository;
  final RegisterAccount registerAccount;
  final LoginAccount loginAccount;
  final PairingSecureStore pairingSecureStore;
  final SourceCredentialStore sourceCredentialStore;
  final SourcesRepository sourcesRepository;
  final AddAndTestSource addAndTestSource;
  final ProfilesRepository profilesRepository;
  final SaveOnboardingPreferences saveOnboardingPreferences;
  final LocalMediaStore localMediaStore;
  final LinkedTvStatusStore linkedTvStatusStore;
  final DevicesRepository devicesRepository;
  final ListLinkedTvs listLinkedTvs;
  final RenameLinkedTv renameLinkedTv;
  final SelectActiveTv selectActiveTv;
  final SelfDeviceIdStore selfDeviceIdStore;
  final SendContentToTv sendContentToTv;
  final CompanionLocalCache companionLocalCache;
  final LocaleController localeController;
  final ConnectivityMonitor connectivity;
  final OfflineModeResolver offlineMode;
  final OemCompatibility oemCompatibility;
  final ImagePipeline imagePipeline;
  final MediaPlayerController mediaPlayer;
  final PlaybackSessionHost playbackSessionHost;
  final PlaybackSessionCoordinator playbackSession;
  final PlaybackRetryCoordinator playbackRetry;
  final ApiConfig apiConfig;
  final ApiClient apiClient;
  final MiIptvApiClient api;
  final RealtimeClient realtime;

  /// CMP-030: D-pad and key buttons aimed at the active TV.
  final SendCompanionRemoteKey sendCompanionRemoteKey;

  /// CMP-031: play / pause / seek (±10 s and scrubber) aimed at the active TV.
  final SendCompanionTransportCommand sendCompanionTransportCommand;

  static AppDependencies? _mounted;

  /// Active graph for the running client. Null before [bootstrap].
  static AppDependencies get instance {
    final mounted = _mounted;
    if (mounted == null) {
      throw StateError('AppDependencies not mounted — call bootstrap first');
    }
    return mounted;
  }

  static bool get isMounted => _mounted != null;

  /// Install the graph for this process. Idempotent replace is allowed in tests.
  static void mount(AppDependencies dependencies) {
    _mounted = dependencies;
  }

  /// Test-only reset.
  static void debugReset() {
    _mounted = null;
  }
}
