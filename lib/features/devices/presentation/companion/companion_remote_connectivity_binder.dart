import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../core/network/connectivity_monitor.dart';
import '../../../../core/network/connectivity_status.dart';
import '../../../../core/persistence/local_media_store.dart';
import '../../domain/companion_transport_commands.dart';
import '../../domain/entities/linked_tv_snapshot.dart';
import '../../domain/repositories/linked_tv_status_store.dart';
import '../../domain/tv_remote_command_catalog.dart';
import '../../domain/usecases/send_companion_remote_key.dart';
import '../../domain/usecases/send_companion_transport_command.dart';
import 'companion_remote_copy.dart';
import 'companion_remote_page.dart';

/// Applies last-known TV status and sends CMP-030 keys / CMP-031 transport.
class CompanionRemoteConnectivityBinder extends StatefulWidget {
  const CompanionRemoteConnectivityBinder({
    super.key,
    this.connectivity,
    this.linkedTvStatusStore,
    this.localMediaStore,
    this.scrubberPosition,
    this.scrubberDuration,
    this.onCommand,
    this.onScrub,
    this.onKeyboardSubmit,
    this.onFeedback,
    this.sendKey,
    this.sendTransport,
  });

  final ConnectivityMonitor? connectivity;
  final LinkedTvStatusStore? linkedTvStatusStore;
  final LocalMediaStore? localMediaStore;

  /// Overrides progress loaded from [localMediaStore] (tests).
  final Duration? scrubberPosition;
  final Duration? scrubberDuration;

  final ValueChanged<CompanionRemoteCommand>? onCommand;
  final ValueChanged<Duration>? onScrub;

  /// Sends CMP-030 keys. Falls back to the mounted composition root.
  final SendCompanionRemoteKey? sendKey;

  /// Sends CMP-031 transport. Falls back to the mounted composition root.
  final SendCompanionTransportCommand? sendTransport;
  final ValueChanged<String>? onKeyboardSubmit;
  final Future<void> Function()? onFeedback;

  @override
  State<CompanionRemoteConnectivityBinder> createState() =>
      _CompanionRemoteConnectivityBinderState();
}

class _CompanionRemoteConnectivityBinderState
    extends State<CompanionRemoteConnectivityBinder> {
  String _tvName = CompanionRemoteCopy.demoTvName;
  bool _connected = true;
  Duration _scrubberPosition = Duration.zero;
  Duration _scrubberDuration = Duration.zero;
  StreamSubscription<ConnectivityStatus>? _sub;

  ConnectivityMonitor? get _monitor {
    if (widget.connectivity != null) return widget.connectivity;
    if (AppDependencies.isMounted) {
      return AppDependencies.instance.connectivity;
    }
    return null;
  }

  LinkedTvStatusStore? get _statusStore {
    if (widget.linkedTvStatusStore != null) return widget.linkedTvStatusStore;
    if (AppDependencies.isMounted) {
      return AppDependencies.instance.linkedTvStatusStore;
    }
    return null;
  }

  LocalMediaStore? get _mediaStore {
    if (widget.localMediaStore != null) return widget.localMediaStore;
    if (AppDependencies.isMounted) {
      return AppDependencies.instance.localMediaStore;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    final monitor = _monitor;
    if (monitor != null) {
      _sub = monitor.onStatusChanged.listen((_) {
        unawaited(_refresh());
      });
    }
  }

  @override
  void didUpdateWidget(covariant CompanionRemoteConnectivityBinder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scrubberPosition != oldWidget.scrubberPosition ||
        widget.scrubberDuration != oldWidget.scrubberDuration) {
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel() ?? Future<void>.value());
    super.dispose();
  }

  Future<void> _refresh() async {
    final monitor = _monitor;
    final store = _statusStore;
    LinkedTvSnapshot? snapshot;
    if (store != null) {
      snapshot = await store.load();
    }

    var position = widget.scrubberPosition ?? Duration.zero;
    var duration = widget.scrubberDuration ?? Duration.zero;
    if (widget.scrubberPosition == null || widget.scrubberDuration == null) {
      final media = _mediaStore;
      if (media != null) {
        final all = await media.loadAllPlaybackProgress();
        if (all.isNotEmpty) {
          all.sort(
            (a, b) => b.sync.updatedAtServer.compareTo(a.sync.updatedAtServer),
          );
          final latest = all.first;
          position = widget.scrubberPosition ?? latest.position;
          duration = widget.scrubberDuration ?? latest.duration ?? Duration.zero;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      if (snapshot != null) {
        _tvName = snapshot.displayName;
      }
      final online = monitor?.current == ConnectivityStatus.online;
      // Phone offline or last-known TV offline → remote still usable, marked off.
      _connected = online && (snapshot?.lastKnownOnline ?? true);
      _scrubberPosition = position;
      _scrubberDuration = duration;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CompanionRemotePage(
      tvName: _tvName,
      connected: _connected,
      scrubberPosition: _scrubberPosition,
      scrubberDuration: _scrubberDuration,
      onCommand: _onCommand,
      onScrub: _onScrub,
      onKeyboardSubmit: widget.onKeyboardSubmit,
      onFeedback: widget.onFeedback,
    );
  }

  void _onCommand(CompanionRemoteCommand command) {
    widget.onCommand?.call(command);
    final wireName = CompanionRemoteCopy.wireNameFor(command);
    if (wireName == null) return;

    if (CompanionRemoteCopy.isTransport(command)) {
      final send = widget.sendTransport ?? _mountedSendTransport();
      if (send == null) return;
      final params = _transportParams(command);
      unawaited(send(wireName: wireName, params: params));
      if (command == CompanionRemoteCommand.seekBack ||
          command == CompanionRemoteCommand.seekForward) {
        _applyLocalSeekOffset(command);
      }
      return;
    }

    final send = widget.sendKey ?? _mountedSendKey();
    if (send == null) return;
    unawaited(send(wireName));
  }

  void _onScrub(Duration position) {
    widget.onScrub?.call(position);
    final send = widget.sendTransport ?? _mountedSendTransport();
    if (send == null) return;
    setState(() => _scrubberPosition = position);
    unawaited(
      send(
        wireName: CompanionTransportCommands.seek,
        params: CompanionTransportCommands.seekPosition(position),
      ),
    );
  }

  Map<String, Object?> _transportParams(CompanionRemoteCommand command) {
    switch (command) {
      case CompanionRemoteCommand.seekBack:
        return CompanionTransportCommands.seekOffset(
          -TvRemoteCommandCatalog.seekStep,
        );
      case CompanionRemoteCommand.seekForward:
        return CompanionTransportCommands.seekOffset(
          TvRemoteCommandCatalog.seekStep,
        );
      case CompanionRemoteCommand.play:
      case CompanionRemoteCommand.pause:
      case CompanionRemoteCommand.up:
      case CompanionRemoteCommand.down:
      case CompanionRemoteCommand.left:
      case CompanionRemoteCommand.right:
      case CompanionRemoteCommand.ok:
      case CompanionRemoteCommand.back:
      case CompanionRemoteCommand.home:
      case CompanionRemoteCommand.volumeUp:
      case CompanionRemoteCommand.volumeDown:
      case CompanionRemoteCommand.mute:
        return const {};
    }
  }

  void _applyLocalSeekOffset(CompanionRemoteCommand command) {
    if (_scrubberDuration <= Duration.zero) return;
    final delta = command == CompanionRemoteCommand.seekBack
        ? -TvRemoteCommandCatalog.seekStep
        : TvRemoteCommandCatalog.seekStep;
    final next = _scrubberPosition + delta;
    final clamped = next < Duration.zero
        ? Duration.zero
        : (next > _scrubberDuration ? _scrubberDuration : next);
    setState(() => _scrubberPosition = clamped);
  }

  SendCompanionRemoteKey? _mountedSendKey() {
    if (!AppDependencies.isMounted) return null;
    return AppDependencies.instance.sendCompanionRemoteKey;
  }

  SendCompanionTransportCommand? _mountedSendTransport() {
    if (!AppDependencies.isMounted) return null;
    return AppDependencies.instance.sendCompanionTransportCommand;
  }
}
