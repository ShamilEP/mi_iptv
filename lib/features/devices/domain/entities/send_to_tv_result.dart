import 'linked_tv.dart';

/// Outcome of Companion send-to-TV (CMP-043 / FR-037 / BE-080).
enum SendToTvOutcome {
  /// TV received the play command.
  delivered,

  /// TV was offline; backend queued play (≈5 minutes).
  queued,

  /// Companion has no network — do not call the API.
  companionOffline,

  /// No linked TV on the account.
  noTarget,

  /// Several TVs linked and no explicit / active target — UI must pick.
  needsSelection,

  /// Catalog item has no usable [sourceId].
  missingSource,

  /// Sender device id is unavailable.
  noSender,

  /// API or unexpected failure (safe message only).
  error,
}

/// Result of [SendContentToTv].
final class SendToTvResult {
  const SendToTvResult({
    required this.outcome,
    this.commandId,
    this.target,
    this.candidates = const <LinkedTv>[],
  });

  final SendToTvOutcome outcome;

  /// Set when [outcome] is [SendToTvOutcome.delivered] or [queued].
  final String? commandId;

  /// TV that received (or would receive) the command.
  final LinkedTv? target;

  /// Linked TVs when [outcome] is [SendToTvOutcome.needsSelection].
  final List<LinkedTv> candidates;

  bool get isSuccess =>
      outcome == SendToTvOutcome.delivered || outcome == SendToTvOutcome.queued;
}
