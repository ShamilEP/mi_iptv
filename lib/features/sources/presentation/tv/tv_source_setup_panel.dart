import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/control_chrome.dart';
import '../../../../core/widgets/focusable_surface.dart';
import '../../../../core/widgets/mi_button.dart';
import '../../../../core/widgets/mi_icon.dart';
import '../../../../core/widgets/mi_text_field.dart';
import '../../../../core/widgets/tv_on_screen_keyboard.dart';
import '../../../../core/widgets/ui_state.dart';
import '../../domain/entities/source_kind.dart';
import '../../domain/entities/source_setup_draft.dart';
import '../../domain/entities/source_test_result.dart';
import '../../domain/usecases/add_and_test_source.dart';
import 'tv_source_setup_copy.dart';

/// TV M3U / Xtream source setup with create + `/sources/{id}/test` (TV-024).
///
/// On classified test failure, keeps all field values and shows the reason.
class TvSourceSetupPanel extends StatefulWidget {
  const TvSourceSetupPanel({
    super.key,
    this.addAndTestSource,
    required this.onSuccess,
  });

  final AddAndTestSource? addAndTestSource;

  /// Called only after a successful `/sources/{id}/test` so the form can keep
  /// user input when validation fails.
  final VoidCallback onSuccess;

  @override
  State<TvSourceSetupPanel> createState() => _TvSourceSetupPanelState();
}

enum _FieldFocus { name, url, username, password }

class _TvSourceSetupPanelState extends State<TvSourceSetupPanel> {
  final _name = TextEditingController();
  final _url = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();

  SourceKind _kind = SourceKind.m3u;
  _FieldFocus _field = _FieldFocus.name;
  bool _busy = false;
  String? _formError;
  String? _createdSourceId;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  SourceSetupDraft _draft() {
    return SourceSetupDraft(
      kind: _kind,
      name: MiTextField.sanitize(_name.text).trim(),
      uriRef: MiTextField.sanitize(_url.text).trim(),
      username: _kind == SourceKind.xtream
          ? MiTextField.sanitize(_username.text).trim()
          : null,
      password: _kind == SourceKind.xtream
          ? MiTextField.sanitize(_password.text)
          : null,
    );
  }

  Future<void> _validate() async {
    if (_busy) return;

    setState(() {
      _formError = null;
      _busy = true;
    });

    final useCase = widget.addAndTestSource;
    if (useCase == null) {
      setState(() {
        _busy = false;
        _formError = TvSourceSetupCopy.unavailableMessage;
      });
      return;
    }

    try {
      final SourceTestResult result = await useCase(
        _draft(),
        existingSourceId: _createdSourceId,
      );
      if (!mounted) return;

      _createdSourceId = result.source.id;

      if (result.ok) {
        setState(() => _busy = false);
        widget.onSuccess();
        return;
      }

      final message = TvSourceSetupCopy.messageForReason(
        result.reason,
        result.message,
      );
      setState(() {
        _busy = false;
        _formError = message;
      });
    } on SourceFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formError = failure.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formError = TvSourceSetupCopy.networkErrorMessage;
      });
    }
  }

  void _setKind(SourceKind kind) {
    if (_busy || kind == _kind) return;
    setState(() {
      _kind = kind;
      _formError = null;
      if (kind == SourceKind.m3u &&
          (_field == _FieldFocus.username || _field == _FieldFocus.password)) {
        _field = _FieldFocus.url;
      }
    });
  }

  TextEditingController get _activeController => switch (_field) {
        _FieldFocus.name => _name,
        _FieldFocus.url => _url,
        _FieldFocus.username => _username,
        _FieldFocus.password => _password,
      };

  String get _activeLabel => switch (_field) {
        _FieldFocus.name => TvSourceSetupCopy.nameLabel,
        _FieldFocus.url => TvSourceSetupCopy.urlLabel,
        _FieldFocus.username => TvSourceSetupCopy.usernameLabel,
        _FieldFocus.password => TvSourceSetupCopy.passwordLabel,
      };

  String? get _activeHint => switch (_field) {
        _FieldFocus.name => 'My IPTV',
        _FieldFocus.url => 'https://…',
        _FieldFocus.username => null,
        _FieldFocus.password => null,
      };

  TvOskLayout get _activeLayout => switch (_field) {
        _FieldFocus.name => TvOskLayout.letters,
        _FieldFocus.url => TvOskLayout.email,
        _FieldFocus.username => TvOskLayout.letters,
        _FieldFocus.password => TvOskLayout.password,
      };

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _KindChip(
              label: TvSourceSetupCopy.m3uLabel,
              selected: _kind == SourceKind.m3u,
              onPressed: _busy ? null : () => _setKind(SourceKind.m3u),
            ),
            _KindChip(
              label: TvSourceSetupCopy.xtreamLabel,
              selected: _kind == SourceKind.xtream,
              onPressed: _busy ? null : () => _setKind(SourceKind.xtream),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TvOnScreenKeyboard(
          key: ValueKey<String>('${_kind.name}-${_field.name}'),
          controller: _activeController,
          fieldLabel: _activeLabel,
          hint: _activeHint,
          obscureText: _field == _FieldFocus.password,
          showTypeFromPhoneHint: true,
          layout: _activeLayout,
          onSubmit: _validate,
        ),
        if (_formError != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            label: _formError,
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
                    _formError!,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: brand.cloud,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            MiButton(
              label: TvSourceSetupCopy.editNameLabel,
              emphasis: ControlEmphasis.secondary,
              onPressed: _busy
                  ? null
                  : () => setState(() => _field = _FieldFocus.name),
            ),
            MiButton(
              label: TvSourceSetupCopy.editUrlLabel,
              emphasis: ControlEmphasis.secondary,
              onPressed: _busy
                  ? null
                  : () => setState(() => _field = _FieldFocus.url),
            ),
            if (_kind == SourceKind.xtream) ...[
              MiButton(
                label: TvSourceSetupCopy.editUsernameLabel,
                emphasis: ControlEmphasis.secondary,
                onPressed: _busy
                    ? null
                    : () => setState(() => _field = _FieldFocus.username),
              ),
              MiButton(
                label: TvSourceSetupCopy.editPasswordLabel,
                emphasis: ControlEmphasis.secondary,
                onPressed: _busy
                    ? null
                    : () => setState(() => _field = _FieldFocus.password),
              ),
            ],
            MiButton(
              label: TvSourceSetupCopy.validateLabel,
              emphasis: ControlEmphasis.primary,
              state: _busy ? UiState.loading : UiState.defaults,
              onPressed: _busy ? null : _validate,
            ),
          ],
        ),
      ],
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    return FocusableSurface(
      kind: FocusControlKind.chip,
      fill: selected ? brand.primary.withValues(alpha: 0.18) : brand.surface,
      borderRadius: AppRadius.sm,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      onPressed: onPressed,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: brand.cloud,
            ),
      ),
    );
  }
}
