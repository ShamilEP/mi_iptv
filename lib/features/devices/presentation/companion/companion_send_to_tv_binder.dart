import 'package:flutter/material.dart';

import '../../../../app/di/app_dependencies.dart';
import '../../../../core/l10n/app_locale.dart';
import '../../../../core/l10n/app_locale_scope.dart';
import '../../../../core/l10n/app_string_key.dart';
import '../../../../core/network/connectivity_monitor.dart';
import '../../../../core/network/connectivity_status.dart';
import '../../../catalog/presentation/companion/companion_explore_connectivity_binder.dart';
import '../../../catalog/presentation/companion/companion_explore_copy.dart';
import '../../../catalog/presentation/companion/companion_explore_item.dart';
import '../../domain/entities/send_to_tv_result.dart';
import '../../domain/usecases/select_active_tv.dart';
import '../../domain/usecases/send_content_to_tv.dart';
import 'companion_select_tv_dialog.dart';

/// Wires Explore Send-to-TV to devices API + multi-TV picker (CMP-043 / FR-037).
class CompanionSendToTvBinder extends StatelessWidget {
  const CompanionSendToTvBinder({
    super.key,
    this.sendContentToTv,
    this.selectActiveTv,
    this.connectivity,
    this.initialItemId,
    this.onFavoriteChanged,
    this.onRetry,
    this.onResolveConflict,
    this.onDeepLinkMiss,
  });

  final SendContentToTv? sendContentToTv;
  final SelectActiveTv? selectActiveTv;
  final ConnectivityMonitor? connectivity;
  final String? initialItemId;
  final ValueChanged<CompanionExploreItem>? onFavoriteChanged;
  final VoidCallback? onRetry;
  final VoidCallback? onResolveConflict;
  final VoidCallback? onDeepLinkMiss;

  @override
  Widget build(BuildContext context) {
    final locale = _localeOf(context);
    return CompanionExploreConnectivityBinder(
      initialItemId: initialItemId,
      onFavoriteChanged: onFavoriteChanged,
      onRetry: onRetry,
      onResolveConflict: onResolveConflict,
      onDeepLinkMiss: onDeepLinkMiss,
      onSendToTv: (item) => _handleSend(context, item, locale),
    );
  }

  SendContentToTv get _send {
    return sendContentToTv ??
        (AppDependencies.isMounted
            ? AppDependencies.instance.sendContentToTv
            : null) ??
        (throw StateError('SendContentToTv required'));
  }

  SelectActiveTv get _select {
    return selectActiveTv ??
        (AppDependencies.isMounted
            ? AppDependencies.instance.selectActiveTv
            : null) ??
        (throw StateError('SelectActiveTv required'));
  }

  ConnectivityMonitor? get _monitor {
    if (connectivity != null) return connectivity;
    if (AppDependencies.isMounted) {
      return AppDependencies.instance.connectivity;
    }
    return null;
  }

  AppLocale _localeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    return scope?.notifier?.locale ?? AppLocale.en;
  }

  Future<String?> _handleSend(
    BuildContext context,
    CompanionExploreItem item,
    AppLocale locale,
  ) async {
    final online = _monitor?.current != ConnectivityStatus.offline;
    var result = await _send(
      contentId: item.id,
      sourceId: item.sourceId,
      companionOnline: online,
    );

    if (result.outcome == SendToTvOutcome.needsSelection) {
      if (!context.mounted) return null;
      final picked = await showCompanionSelectTvDialog(
        context,
        candidates: result.candidates,
      );
      if (picked == null) return null;
      await _select(picked);
      result = await _send(
        contentId: item.id,
        sourceId: item.sourceId,
        targetDeviceId: picked.id,
        companionOnline: online,
      );
    }

    return _feedback(locale, result);
  }

  String _feedback(AppLocale locale, SendToTvResult result) {
    String t(AppStringKey key) => CompanionExploreCopy.forLocale(locale, key);
    final tvName = result.target?.name ?? CompanionExploreCopy.demoTvName;
    return switch (result.outcome) {
      SendToTvOutcome.delivered => CompanionExploreCopy.withTv(
          t(AppStringKey.exploreSendDelivered),
          tvName,
        ),
      SendToTvOutcome.queued => CompanionExploreCopy.withTv(
          t(AppStringKey.exploreSendQueued),
          tvName,
        ),
      SendToTvOutcome.companionOffline => t(AppStringKey.exploreSendOffline),
      SendToTvOutcome.noTarget || SendToTvOutcome.noSender =>
        t(AppStringKey.exploreSendNoTv),
      SendToTvOutcome.missingSource ||
      SendToTvOutcome.error ||
      SendToTvOutcome.needsSelection =>
        t(AppStringKey.exploreSendError),
    };
  }
}
