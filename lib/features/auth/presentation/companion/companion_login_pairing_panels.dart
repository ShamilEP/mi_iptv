import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/control_chrome.dart';
import '../../../../core/widgets/mi_button.dart';
import '../../../../core/widgets/mi_icon.dart';
import '../../../../core/widgets/mi_list_row.dart';
import '../../../../core/widgets/mi_text_field.dart';
import '../../../../core/widgets/ui_state.dart';
import 'companion_linked_tv.dart';
import 'companion_login_pairing_copy.dart';

/// Email and password sign-in for the companion account (DSN-050).
class CompanionLoginPanel extends StatelessWidget {
  const CompanionLoginPanel({
    super.key,
    required this.email,
    required this.password,
    required this.onSignIn,
    this.formError,
  });

  final TextEditingController email;
  final TextEditingController password;
  final VoidCallback onSignIn;
  final String? formError;

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          CompanionLoginPairingCopy.signInTitle,
          style: textTheme.headlineMedium?.copyWith(color: brand.ink),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          CompanionLoginPairingCopy.signInBody,
          style: textTheme.bodyLarge?.copyWith(color: brand.muted),
        ),
        const SizedBox(height: AppSpacing.lg),
        MiTextField(
          controller: email,
          label: CompanionLoginPairingCopy.emailLabel,
          hint: CompanionLoginPairingCopy.demoAccountEmail,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: AppSpacing.md),
        MiTextField(
          controller: password,
          label: CompanionLoginPairingCopy.passwordLabel,
          obscureText: true,
        ),
        if (formError != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            label: formError,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MiIcon(
                  role: IconRole.error,
                  color: brand.error,
                  size: AppSpacing.lg,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    formError!,
                    style: textTheme.bodyLarge?.copyWith(color: brand.ink),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        MiButton(
          label: CompanionLoginPairingCopy.logInLabel,
          emphasis: ControlEmphasis.primary,
          onPressed: onSignIn,
        ),
      ],
    );
  }
}

/// Linked TVs for the signed-in account — status, active choice, rename (CMP-022).
class CompanionLinkedTvList extends StatelessWidget {
  const CompanionLinkedTvList({
    super.key,
    required this.accountEmail,
    required this.tvs,
    this.loading = false,
    this.errorMessage,
    this.onSelectTv,
    this.onRenameTv,
    this.onRetry,
  });

  final String accountEmail;
  final List<CompanionLinkedTv> tvs;
  final bool loading;
  final String? errorMessage;
  final ValueChanged<CompanionLinkedTv>? onSelectTv;
  final ValueChanged<CompanionLinkedTv>? onRenameTv;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          CompanionLoginPairingCopy.linkedTvsTitle,
          style: textTheme.headlineMedium?.copyWith(color: brand.ink),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          CompanionLoginPairingCopy.linkedTvsBody,
          style: textTheme.bodyLarge?.copyWith(color: brand.muted),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          CompanionLoginPairingCopy.accountLabel,
          style: textTheme.labelLarge?.copyWith(color: brand.muted),
        ),
        Text(
          accountEmail,
          style: textTheme.titleLarge?.copyWith(color: brand.ink),
        ),
        const SizedBox(height: AppSpacing.lg),
        MiIcon(role: IconRole.devices, color: brand.ink, size: AppSpacing.lg),
        const SizedBox(height: AppSpacing.sm),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (errorMessage != null) ...[
          Semantics(
            liveRegion: true,
            label: errorMessage,
            child: Text(
              errorMessage!,
              style: textTheme.bodyLarge?.copyWith(color: brand.ink),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            MiButton(
              label: 'Retry',
              emphasis: ControlEmphasis.secondary,
              onPressed: onRetry,
            ),
          ],
        ] else if (tvs.isEmpty)
          Text(
            CompanionLoginPairingCopy.emptyTvsMessage,
            style: textTheme.bodyLarge?.copyWith(color: brand.ink),
          )
        else
          for (final tv in tvs) ...[
            MiListRow(
              title: tv.name,
              subtitle: _subtitle(tv),
              state: tv.isActive ? UiState.selected : UiState.defaults,
              leading: MiIcon(
                role: IconRole.liveTv,
                color: brand.ink,
                size: AppSpacing.lg,
              ),
              trailing: ExcludeSemantics(
                child: Icon(
                  Iconography.of(_connectionRole(tv.connection)).icon,
                  color: brand.ink,
                  size: AppSpacing.lg,
                ),
              ),
              onPressed: onSelectTv == null ? null : () => onSelectTv!(tv),
            ),
            if (onRenameTv != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => onRenameTv!(tv),
                  child: Text(
                    CompanionLoginPairingCopy.renameLabel,
                    style: textTheme.labelLarge?.copyWith(
                      color: brand.primary,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }

  String _subtitle(CompanionLinkedTv tv) {
    final connection = _connectionLabel(tv.connection);
    if (!tv.isActive) return connection;
    return '$connection · ${CompanionLoginPairingCopy.activeLabel}';
  }

  String _connectionLabel(CompanionTvConnection connection) {
    switch (connection) {
      case CompanionTvConnection.connected:
        return CompanionLoginPairingCopy.connectedLabel;
      case CompanionTvConnection.offline:
        return CompanionLoginPairingCopy.offlineLabel;
    }
  }

  IconRole _connectionRole(CompanionTvConnection connection) {
    switch (connection) {
      case CompanionTvConnection.connected:
        return IconRole.connected;
      case CompanionTvConnection.offline:
        return IconRole.offline;
    }
  }
}

/// Modal rename form for a linked TV.
Future<String?> showCompanionRenameTvDialog(
  BuildContext context, {
  required String currentName,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _RenameTvDialog(currentName: currentName),
  );
}

class _RenameTvDialog extends StatefulWidget {
  const _RenameTvDialog({required this.currentName});

  final String currentName;

  @override
  State<_RenameTvDialog> createState() => _RenameTvDialogState();
}

class _RenameTvDialogState extends State<_RenameTvDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.currentName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    return AlertDialog(
      backgroundColor: brand.cloud,
      title: Text(
        CompanionLoginPairingCopy.renameTitle,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: brand.ink,
            ),
      ),
      content: MiTextField(
        controller: _controller,
        label: CompanionLoginPairingCopy.renameTitle,
        hint: CompanionLoginPairingCopy.renameHint,
      ),
      actions: [
        MiButton(
          label: CompanionLoginPairingCopy.cancelLabel,
          emphasis: ControlEmphasis.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        MiButton(
          label: CompanionLoginPairingCopy.saveNameLabel,
          emphasis: ControlEmphasis.primary,
          onPressed: () {
            final name = MiTextField.sanitize(_controller.text).trim();
            Navigator.of(context).pop(name);
          },
        ),
      ],
    );
  }
}
