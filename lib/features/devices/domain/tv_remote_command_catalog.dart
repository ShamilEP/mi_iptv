import 'entities/tv_remote_command.dart';

/// Supported companion commands on Android TV (TV-016 / FR-036 / FR-037).
///
/// The TV flavor minSdk is API 34. Every command needs a running TV process.
/// UI commands also need the Leanback activity resumed (`singleTop`). A normal
/// app must not call `startActivity` from the background, and it cannot hold
/// `INJECT_EVENTS`.
///
/// Volume is device media volume (`AudioManager` / `STREAM_MUSIC`), not
/// ExoPlayer gain (PlaybackAudioState is TV-056 and stays on-screen only).
abstract final class TvRemoteCommandCatalog {
  /// Companion remote seek step (DSN-051 / CMP-031).
  static const Duration seekStep = Duration(seconds: 10);

  /// Normal permission volume commands need. Not declared in this spike.
  static const String modifyAudioSettings =
      'android.permission.MODIFY_AUDIO_SETTINGS';

  static const String _resumed = 'TV activity is resumed.';

  static const List<TvRemoteCommandSpec> all = <TvRemoteCommandSpec>[
    TvRemoteCommandSpec(
      wireName: 'dpad.up',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Move Flutter focus one step up inside the resumed TV activity. '
          'Do not inject a KeyEvent.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'dpad.down',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Move Flutter focus one step down inside the resumed TV activity. '
          'Do not inject a KeyEvent.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'dpad.left',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Move Flutter focus one step left inside the resumed TV activity. '
          'Do not inject a KeyEvent.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'dpad.right',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Move Flutter focus one step right inside the resumed TV activity. '
          'Do not inject a KeyEvent.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'ok',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Activate the focused in-app control. '
          'Do not inject KEYCODE_DPAD_CENTER.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'back',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Pop the in-app route. Do not inject KEYCODE_BACK into another package.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'home',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'From the resumed activity, start ACTION_MAIN with CATEGORY_HOME '
          'so the Leanback launcher comes forward. Do not inject KEYCODE_HOME. '
          'If the activity is not resumed, reject the command. '
          'Add a manifest queries intent for CATEGORY_HOME if resolution is filtered.',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'volume.up',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'AudioManager.adjustStreamVolume on STREAM_MUSIC with ADJUST_RAISE. '
          'Device media volume, not PlaybackAudioState or ExoPlayer gain (TV-056).',
      precondition: 'TV process is running.',
      normalPermission: modifyAudioSettings,
    ),
    TvRemoteCommandSpec(
      wireName: 'volume.down',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'AudioManager.adjustStreamVolume on STREAM_MUSIC with ADJUST_LOWER. '
          'Device media volume, not PlaybackAudioState or ExoPlayer gain (TV-056).',
      precondition: 'TV process is running.',
      normalPermission: modifyAudioSettings,
    ),
    TvRemoteCommandSpec(
      wireName: 'volume.mute',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'AudioManager.adjustStreamVolume on STREAM_MUSIC with ADJUST_TOGGLE_MUTE. '
          'Device media volume, not PlaybackAudioState or ExoPlayer gain (TV-056).',
      precondition: 'TV process is running.',
      normalPermission: modifyAudioSettings,
    ),
    TvRemoteCommandSpec(
      wireName: 'transport.play',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Resume the active session through MediaPlayerController.play with '
          'the current request, then seek to the current position. '
          'Does not start a different title and does not auto-resume in the background (TV-052).',
      precondition:
          'TV activity is resumed and an active playback request exists.',
    ),
    TvRemoteCommandSpec(
      wireName: 'transport.pause',
      feasibility: TvRemoteFeasibility.supported,
      mechanism: 'Call MediaPlayerController.pause on the active session.',
      precondition: 'TV activity is resumed and a playback session is active.',
    ),
    TvRemoteCommandSpec(
      wireName: 'transport.seek',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Add or subtract the 10 second step from the current position, '
          'then call MediaPlayerController.seek with that absolute position.',
      precondition: 'TV activity is resumed and a playback session is active.',
    ),
    TvRemoteCommandSpec(
      wireName: 'text',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'Insert the string into the focused in-app editable field. '
          'Do not drive another app input method.',
      precondition:
          'TV activity is resumed and an editable field is focused.',
    ),
    TvRemoteCommandSpec(
      wireName: 'session.open',
      feasibility: TvRemoteFeasibility.supported,
      mechanism:
          'While the activity is resumed (launchMode singleTop), navigate '
          'in-app to the live or VOD route for the requested title (FR-037).',
      precondition: _resumed,
    ),
    TvRemoteCommandSpec(
      wireName: 'session.wake',
      feasibility: TvRemoteFeasibility.unsupported,
      mechanism:
          'Silent wake or cold start is unsupported on API 34. '
          'Do not call startActivity when the activity is stopped or the process is dead.',
    ),
    TvRemoteCommandSpec(
      wireName: 'system.injectKey',
      feasibility: TvRemoteFeasibility.unsupported,
      mechanism:
          'INJECT_EVENTS is signature or privileged. '
          'The app cannot synthesize D-pad, Back, or Home key events.',
    ),
    TvRemoteCommandSpec(
      wireName: 'system.power',
      feasibility: TvRemoteFeasibility.unsupported,
      mechanism:
          'Device power, sleep, and hardware wake are not available to a normal app.',
    ),
    TvRemoteCommandSpec(
      wireName: 'system.hdmiCec',
      feasibility: TvRemoteFeasibility.unsupported,
      mechanism: 'HDMI-CEC transmit is not available to a normal app.',
    ),
  ];

  /// Buttons CMP-030 may show. All are [TvRemoteFeasibility.supported].
  static const List<String> companionRemoteWireNames = <String>[
    'dpad.up',
    'dpad.down',
    'dpad.left',
    'dpad.right',
    'ok',
    'back',
    'home',
    'volume.up',
    'volume.down',
    'volume.mute',
  ];

  /// Remote schema BE-079 validates. Excludes send-to-TV and rejections.
  static const List<String> remoteSchemaWireNames = <String>[
    ...companionRemoteWireNames,
    'transport.play',
    'transport.pause',
    'transport.seek',
    'text',
  ];

  static List<TvRemoteCommandSpec> get supported =>
      all.where((spec) => spec.isSupported).toList(growable: false);

  static List<TvRemoteCommandSpec> get unsupported =>
      all.where((spec) => !spec.isSupported).toList(growable: false);

  static TvRemoteCommandSpec? tryByWireName(String wireName) {
    for (final spec in all) {
      if (spec.wireName == wireName) return spec;
    }
    return null;
  }
}
