import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/mi_button.dart';
import '../../../../core/widgets/status_pattern.dart';
import '../../../../core/widgets/status_pattern_copy.dart';
import '../../../sources/domain/usecases/add_and_test_source.dart';
import '../../../sources/presentation/tv/tv_source_setup_panel.dart';
import '../../domain/usecases/login_account.dart';
import '../../domain/usecases/register_account.dart';
import 'tv_onboarding_auth_step.dart';
import 'tv_register_login_panel.dart';

/// Step bodies for [TvOnboardingAuthPage] (DSN-031 / TV-024).
class TvOnboardingAuthPanels extends StatelessWidget {
  const TvOnboardingAuthPanels({
    super.key,
    required this.step,
    required this.sourceValid,
    required this.onContinue,
    required this.onSourceValidated,
    required this.onRetrySource,
    required this.onBackToLogin,
    this.registerAccount,
    this.loginAccount,
    this.addAndTestSource,
  });

  final TvOnboardingAuthStep step;
  final bool sourceValid;
  final VoidCallback onContinue;
  final VoidCallback onSourceValidated;
  final VoidCallback onRetrySource;
  final VoidCallback onBackToLogin;
  final RegisterAccount? registerAccount;
  final LoginAccount? loginAccount;
  final AddAndTestSource? addAndTestSource;

  @override
  Widget build(BuildContext context) {
    switch (step) {
      case TvOnboardingAuthStep.registerLogin:
        return TvRegisterLoginPanel(
          registerAccount: registerAccount,
          loginAccount: loginAccount,
          onAuthenticated: onContinue,
        );
      case TvOnboardingAuthStep.preferences:
        return _PreferencesPanel(onContinue: onContinue);
      case TvOnboardingAuthStep.addSource:
        return TvSourceSetupPanel(
          addAndTestSource: addAndTestSource,
          onSuccess: onSourceValidated,
        );
      case TvOnboardingAuthStep.validationResult:
        return _ValidationResultPanel(
          ok: sourceValid,
          onContinue: onContinue,
          onRetry: onRetrySource,
        );
      case TvOnboardingAuthStep.continueLater:
        return _ContinueLaterPanel(onBackToLogin: onBackToLogin);
    }
  }
}

class _PreferencesPanel extends StatelessWidget {
  const _PreferencesPanel({required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Preferences stay minimal in MVP — continue when ready.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: brand.cloud,
              ),
        ),
        const SizedBox(height: AppSpacing.stack),
        MiButton(
          label: TvOnboardingAuthCopy.continueLabel,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

class _ValidationResultPanel extends StatelessWidget {
  const _ValidationResultPanel({
    required this.ok,
    required this.onContinue,
    required this.onRetry,
  });

  final bool ok;
  final VoidCallback onContinue;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    if (!ok) {
      return ErrorPattern(
        copy: const StatusPatternCopy(
          title: TvOnboardingAuthCopy.validationFailTitle,
          message: 'Check the URL and try again, or continue later.',
          actionLabel: TvOnboardingAuthCopy.retryLabel,
        ),
        onAction: onRetry,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.check_circle_outline, color: brand.success, size: 48),
        const SizedBox(height: AppSpacing.md),
        Text(
          TvOnboardingAuthCopy.validationOkTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: brand.cloud,
              ),
        ),
        const SizedBox(height: AppSpacing.stackTight),
        Text(
          'Your source validated. Continue onboarding.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: brand.mist,
              ),
        ),
        const SizedBox(height: AppSpacing.stack),
        MiButton(
          label: TvOnboardingAuthCopy.continueLabel,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

class _ContinueLaterPanel extends StatelessWidget {
  const _ContinueLaterPanel({required this.onBackToLogin});

  final VoidCallback onBackToLogin;

  @override
  Widget build(BuildContext context) {
    return EmptyPattern(
      copy: const StatusPatternCopy(
        title: TvOnboardingAuthCopy.continueLaterLabel,
        message:
            'You can finish register/login, preferences, and sources anytime.',
        actionLabel: TvOnboardingAuthCopy.loginLabel,
      ),
      onAction: onBackToLogin,
    );
  }
}
