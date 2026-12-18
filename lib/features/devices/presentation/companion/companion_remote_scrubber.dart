import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'companion_remote_copy.dart';

/// Absolute-position scrubber for CMP-031 transport seek.
class CompanionRemoteScrubber extends StatefulWidget {
  const CompanionRemoteScrubber({
    super.key,
    required this.position,
    required this.duration,
    required this.onScrubEnd,
    required this.onFeedback,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onScrubEnd;
  final Future<void> Function() onFeedback;

  @override
  State<CompanionRemoteScrubber> createState() =>
      _CompanionRemoteScrubberState();
}

class _CompanionRemoteScrubberState extends State<CompanionRemoteScrubber> {
  double? _dragging;

  bool get _enabled => widget.duration > Duration.zero;

  @override
  void didUpdateWidget(covariant CompanionRemoteScrubber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.position != widget.position && _dragging == null) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    final textTheme = Theme.of(context).textTheme;
    final maxMs = widget.duration.inMilliseconds.toDouble();
    final value = _dragging ??
        (_enabled
            ? widget.position.inMilliseconds
                .clamp(0, widget.duration.inMilliseconds)
                .toDouble()
            : 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          CompanionRemoteCopy.scrubberLabel,
          style: textTheme.labelLarge?.copyWith(color: brand.muted),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (!_enabled)
          Text(
            CompanionRemoteCopy.scrubberUnavailable,
            style: textTheme.bodyLarge?.copyWith(color: brand.ink),
          )
        else
          Semantics(
            label: CompanionRemoteCopy.scrubberLabel,
            slider: true,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: brand.primary,
                inactiveTrackColor: brand.border,
                thumbColor: brand.primary,
                overlayColor: brand.primary.withValues(alpha: 0.12),
              ),
              child: Slider(
                key: const ValueKey<String>('remote-scrubber'),
                value: value,
                max: maxMs <= 0 ? 1 : maxMs,
                onChangeStart: (_) {
                  widget.onFeedback();
                },
                onChanged: (ms) {
                  setState(() => _dragging = ms);
                },
                onChangeEnd: (ms) {
                  setState(() => _dragging = null);
                  widget.onScrubEnd(Duration(milliseconds: ms.round()));
                },
              ),
            ),
          ),
      ],
    );
  }
}
