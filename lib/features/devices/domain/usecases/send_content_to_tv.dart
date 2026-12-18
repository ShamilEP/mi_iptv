import '../entities/linked_tv.dart';
import '../entities/send_to_tv_command.dart';
import '../entities/send_to_tv_result.dart';
import '../repositories/devices_repository.dart';
import '../repositories/linked_tv_status_store.dart';
import '../repositories/self_device_id_store.dart';

/// Sends catalog content to a linked TV via `POST …/send-to-tv` (CMP-043 / FR-037).
///
/// Resolves the target TV from [targetDeviceId], the active preference, or a
/// single linked TV. When several TVs are linked and none is preferred, returns
/// [SendToTvOutcome.needsSelection] so the UI can pick.
final class SendContentToTv {
  const SendContentToTv({
    required DevicesRepository devices,
    required LinkedTvStatusStore activeTvStore,
    required SelfDeviceIdStore selfDeviceIdStore,
  })  : _devices = devices,
        _activeTvStore = activeTvStore,
        _selfDeviceIdStore = selfDeviceIdStore;

  final DevicesRepository _devices;
  final LinkedTvStatusStore _activeTvStore;
  final SelfDeviceIdStore _selfDeviceIdStore;

  Future<SendToTvResult> call({
    required String contentId,
    required String sourceId,
    String? targetDeviceId,
    int? startPositionSec,
    bool companionOnline = true,
  }) async {
    if (!companionOnline) {
      return const SendToTvResult(outcome: SendToTvOutcome.companionOffline);
    }

    final trimmedSource = sourceId.trim();
    if (trimmedSource.isEmpty) {
      return const SendToTvResult(outcome: SendToTvOutcome.missingSource);
    }

    final tvs = await _devices.listLinkedTvs();
    if (tvs.isEmpty) {
      return const SendToTvResult(outcome: SendToTvOutcome.noTarget);
    }

    final resolved = _resolveTarget(
      tvs: tvs,
      targetDeviceId: targetDeviceId,
      activeId: (await _activeTvStore.load())?.deviceId,
    );
    if (resolved.outcome != null) {
      return SendToTvResult(
        outcome: resolved.outcome!,
        candidates: resolved.candidates,
      );
    }

    final target = resolved.target!;
    final senderId = (await _selfDeviceIdStore.readOrCreate()).trim();
    if (senderId.isEmpty) {
      return const SendToTvResult(outcome: SendToTvOutcome.noSender);
    }

    try {
      final response = await _devices.sendToTv(
        senderDeviceId: senderId,
        targetDeviceId: target.id,
        contentId: contentId,
        sourceId: trimmedSource,
        startPositionSec: startPositionSec,
      );
      return SendToTvResult(
        outcome: response.status == SendToTvDeliveryStatus.queued
            ? SendToTvOutcome.queued
            : SendToTvOutcome.delivered,
        commandId: response.commandId,
        target: target,
      );
    } on Object {
      return SendToTvResult(outcome: SendToTvOutcome.error, target: target);
    }
  }

  _ResolvedTarget _resolveTarget({
    required List<LinkedTv> tvs,
    required String? targetDeviceId,
    required String? activeId,
  }) {
    final explicit = targetDeviceId?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      for (final tv in tvs) {
        if (tv.id == explicit) {
          return _ResolvedTarget(target: tv);
        }
      }
      return const _ResolvedTarget(outcome: SendToTvOutcome.noTarget);
    }

    if (tvs.length == 1) {
      return _ResolvedTarget(target: tvs.single);
    }

    if (activeId != null && activeId.isNotEmpty) {
      for (final tv in tvs) {
        if (tv.id == activeId) {
          return _ResolvedTarget(target: tv);
        }
      }
    }

    return _ResolvedTarget(
      outcome: SendToTvOutcome.needsSelection,
      candidates: tvs,
    );
  }
}

final class _ResolvedTarget {
  const _ResolvedTarget({
    this.target,
    this.outcome,
    this.candidates = const <LinkedTv>[],
  });

  final LinkedTv? target;
  final SendToTvOutcome? outcome;
  final List<LinkedTv> candidates;
}
