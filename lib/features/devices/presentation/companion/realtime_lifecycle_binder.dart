import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../core/network/realtime/realtime_client.dart';

/// Reconnects the companion realtime socket when the OS resumes the app
/// (CMP-033). Mobile platforms suspend sockets in the background.
///
/// Mount once under the Companion root when a [RealtimeClient] is available.
/// Does not render UI.
final class RealtimeLifecycleBinder extends StatefulWidget {
  const RealtimeLifecycleBinder({
    super.key,
    required this.client,
    required this.child,
  });

  final RealtimeClient client;
  final Widget child;

  @override
  State<RealtimeLifecycleBinder> createState() =>
      _RealtimeLifecycleBinderState();
}

class _RealtimeLifecycleBinderState extends State<RealtimeLifecycleBinder>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final client = widget.client;
      if (client.connectionState == RealtimeConnectionState.disconnected) {
        unawaited(_reconnectQuietly(client));
      }
    }
  }

  Future<void> _reconnectQuietly(RealtimeClient client) async {
    try {
      await client.reconnect();
    } on Object {
      // Errors surface via connectionStates; avoid uncaught async.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
