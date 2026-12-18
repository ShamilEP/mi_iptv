import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/control_chrome.dart';
import '../../../../core/widgets/mi_button.dart';
import '../../../../core/widgets/mi_icon.dart';
import '../../../../core/widgets/mi_text_field.dart';
import '../../../../core/widgets/tv_on_screen_keyboard.dart';
import '../../../../core/widgets/ui_state.dart';
import '../../domain/usecases/login_account.dart';
import '../../domain/usecases/register_account.dart';
import 'tv_onboarding_auth_step.dart';

/// Email / password register + login with TV OSK (TV-021 / DSN-031).
class TvRegisterLoginPanel extends StatefulWidget {
  const TvRegisterLoginPanel({
    super.key,
    this.registerAccount,
    this.loginAccount,
    required this.onAuthenticated,
  });

  final RegisterAccount? registerAccount;
  final LoginAccount? loginAccount;
  final VoidCallback onAuthenticated;

  @override
  State<TvRegisterLoginPanel> createState() => _TvRegisterLoginPanelState();
}

enum _AuthBusy { none, login, register }

class _TvRegisterLoginPanelState extends State<TvRegisterLoginPanel> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _passwordMode = false;
  _AuthBusy _busy = _AuthBusy.none;
  String? _formError;
  bool _offerLogin = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool register}) async {
    if (_busy != _AuthBusy.none) return;

    final email = MiTextField.sanitize(_email.text).trim();
    final password = MiTextField.sanitize(_password.text);

    setState(() {
      _formError = null;
      _offerLogin = false;
      _busy = register ? _AuthBusy.register : _AuthBusy.login;
    });

    if ((register && widget.registerAccount == null) ||
        (!register && widget.loginAccount == null)) {
      setState(() {
        _busy = _AuthBusy.none;
        _formError = TvOnboardingAuthCopy.authUnavailableMessage;
      });
      return;
    }

    try {
      if (register) {
        await widget.registerAccount!(email: email, password: password);
      } else {
        await widget.loginAccount!(email: email, password: password);
      }
      if (!mounted) return;
      setState(() => _busy = _AuthBusy.none);
      widget.onAuthenticated();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = _AuthBusy.none;
        _formError = failure.message;
        _offerLogin = failure.kind == AuthFailureKind.emailConflict;
        if (_offerLogin) {
          _passwordMode = true;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = _AuthBusy.none;
        _formError = TvOnboardingAuthCopy.networkErrorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    final loginLoading = _busy == _AuthBusy.login;
    final registerLoading = _busy == _AuthBusy.register;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TvOnScreenKeyboard(
          key: ValueKey<bool>(_passwordMode),
          controller: _passwordMode ? _password : _email,
          fieldLabel: _passwordMode
              ? TvOnboardingAuthCopy.passwordLabel
              : TvOnboardingAuthCopy.emailLabel,
          hint: _passwordMode ? null : 'you@example.com',
          obscureText: _passwordMode,
          showTypeFromPhoneHint: true,
          layout:
              _passwordMode ? TvOskLayout.password : TvOskLayout.email,
          // After email conflict, OK prefers login; otherwise register.
          onSubmit: () => _submit(register: !_offerLogin),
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
              label: _passwordMode
                  ? TvOnboardingAuthCopy.editEmailLabel
                  : TvOnboardingAuthCopy.editPasswordLabel,
              emphasis: ControlEmphasis.secondary,
              onPressed: _busy != _AuthBusy.none
                  ? null
                  : () => setState(() => _passwordMode = !_passwordMode),
            ),
            MiButton(
              label: TvOnboardingAuthCopy.loginLabel,
              emphasis: ControlEmphasis.primary,
              state: loginLoading ? UiState.loading : UiState.defaults,
              onPressed: _busy != _AuthBusy.none
                  ? null
                  : () => _submit(register: false),
            ),
            MiButton(
              label: TvOnboardingAuthCopy.registerLabel,
              emphasis: ControlEmphasis.secondary,
              state: registerLoading ? UiState.loading : UiState.defaults,
              onPressed: _busy != _AuthBusy.none
                  ? null
                  : () => _submit(register: true),
            ),
          ],
        ),
      ],
    );
  }
}
