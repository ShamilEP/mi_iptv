import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/control_chrome.dart';
import '../../../../core/widgets/mi_button.dart';
import '../../../../core/widgets/mi_list_row.dart';
import '../../../auth/presentation/companion/companion_login_pairing_copy.dart';
import '../../../catalog/presentation/companion/companion_explore_copy.dart';
import '../../domain/entities/linked_tv.dart';

/// Picks a linked TV when several are available for send-to-TV (CMP-043).
Future<LinkedTv?> showCompanionSelectTvDialog(
  BuildContext context, {
  required List<LinkedTv> candidates,
}) {
  return showDialog<LinkedTv>(
    context: context,
    builder: (dialogContext) => _SelectTvDialog(candidates: candidates),
  );
}

class _SelectTvDialog extends StatelessWidget {
  const _SelectTvDialog({required this.candidates});

  final List<LinkedTv> candidates;

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: brand.cloud,
      title: Text(
        CompanionExploreCopy.pickTvTitle,
        key: const ValueKey<String>('send-to-tv-pick-title'),
        style: textTheme.titleLarge?.copyWith(color: brand.ink),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              CompanionExploreCopy.pickTvBody,
              style: textTheme.bodyLarge?.copyWith(color: brand.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final tv in candidates)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: MiListRow(
                  key: ValueKey<String>('send-to-tv-pick-${tv.id}'),
                  title: tv.name,
                  subtitle: tv.online
                      ? CompanionLoginPairingCopy.connectedLabel
                      : CompanionLoginPairingCopy.offlineLabel,
                  onPressed: () => Navigator.of(context).pop(tv),
                ),
              ),
          ],
        ),
      ),
      actions: [
        MiButton(
          key: const ValueKey<String>('send-to-tv-pick-cancel'),
          label: CompanionLoginPairingCopy.cancelLabel,
          emphasis: ControlEmphasis.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
