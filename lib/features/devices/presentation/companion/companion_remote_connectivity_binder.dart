import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../core/network/connectivity_monitor.dart';
import '../../../../core/network/connectivity_status.dart';
import '../../domain/entities/linked_tv_snapshot.dart';
import '../../domain/repositories/linked_tv_status_store.dart';
import '../../domain/usecases/send_companion_remote_key.dart';
import 'companion_remote_copy.dart';
import 'companion_remote_page.dart';

/// Applies last-known TV status and sends CMP-030 keys (CMP-006 / CMP-030).
class CompanionRemoteConnectivityBinder extends StatefulWidget {
  const CompanionRemoteConnectivityBinder({
    super.key,
    this.connectivity,
    this.linkedTvStatusStore,
    this.onCommand,
    this.onKeyboardSubmit,
    this.onFeedback,
    this.sendKey,
  });

  final ConnectivityMonitor? connectivity;
  final LinkedTvStatusStore? linkedTvStatusStore;
  final ValueChanged<CompanionRemoteCommand>? onCommand;

  /// Sends CMP-030 keys. Falls back to the mounted composition root.
  final SendCompanionRemoteKey? sendKey;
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
    if (!mounted) return;
    setState(() {
      if (snapshot != null) {
        _tvName = snapshot.displayName;
      }
      final online = monitor?.current == ConnectivityStatus.online;
      // Phone offline or last-known TV offline → remote still usable, marked off.
      _connected = online && (snapshot?.lastKnownOnline ?? true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return CompanionRemotePage(
      tvName: _tvName,
      connected: _connected,
      onCommand: _onCommand,
      onKeyboardSubmit: widget.onKeyboardSubmit,
      onFeedback: widget.onFeedback,
    );
  }

  void _onCommand(CompanionRemoteCommand command) {
    widget.onCommand?.call(command);
    final wireName = CompanionRemoteCopy.wireNameFor(command);
    if (wireName == null) return;
    final send = widget.sendKey ?? _mountedSendKey();
    if (send == null) return;
    unawaited(send(wireName));
  }

  SendCompanionRemoteKey? _mountedSendKey() {
    if (!AppDependencies.isMounted) return null;
    return AppDependencies.instance.sendCompanionRemoteKey;
  }
}
