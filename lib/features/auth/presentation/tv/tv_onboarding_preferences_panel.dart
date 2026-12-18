import 'package:flutter/material.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/l10n/app_locale.dart';
import '../../../../core/l10n/app_locale_scope.dart';
import '../../../../core/l10n/locale_controller.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/control_chrome.dart';
import '../../../../core/widgets/mi_button.dart';
import '../../../../core/widgets/mi_text_field.dart';
import '../../../../core/widgets/tv_on_screen_keyboard.dart';
import '../../../../core/widgets/ui_state.dart';
import '../../../profiles/domain/entities/mvp_country.dart';
import '../../../profiles/domain/entities/onboarding_preferences.dart';
import '../../../profiles/domain/usecases/save_onboarding_preferences.dart';
import 'tv_onboarding_auth_step.dart';

/// Language / region / playback prefs + profile name (TV-023 / US-09).
class TvOnboardingPreferencesPanel extends StatefulWidget {
  const TvOnboardingPreferencesPanel({
    super.key,
    required this.onContinue,
    this.saveOnboardingPreferences,
    this.localeController,
  });

  final VoidCallback onContinue;
  final SaveOnboardingPreferences? saveOnboardingPreferences;
  final LocaleController? localeController;

  @override
  State<TvOnboardingPreferencesPanel> createState() =>
      _TvOnboardingPreferencesPanelState();
}

class _TvOnboardingPreferencesPanelState
    extends State<TvOnboardingPreferencesPanel> {
  final _name = TextEditingController();
  AppLocale _language = AppLocale.fallback;
  MvpCountry? _region;
  AppLocale _audioLanguage = AppLocale.fallback;
  bool _subtitlesEnabled = false;
  bool _autoplayNext = false;
  bool _busy = false;
  bool _seededLocale = false;
  String? _formError;

  LocaleController? get _localeController =>
      widget.localeController ?? AppLocaleScope.maybeControllerOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seededLocale) return;
    final locale = _localeController?.locale;
    if (locale != null) {
      _language = locale;
      _audioLanguage = locale;
    }
    _seededLocale = true;
  }

  Future<void> _setLanguage(AppLocale locale) async {
    setState(() {
      _language = locale;
      _audioLanguage = locale;
      _formError = null;
    });
    await _localeController?.setLocale(locale);
  }

  Future<void> _submit() async {
    if (_busy) return;

    final name = MiTextField.sanitize(_name.text).trim();
    final region = _region;
    setState(() => _formError = null);

    if (name.isEmpty) {
      setState(() => _formError = TvOnboardingAuthCopy.profileNameRequired);
      return;
    }
    if (region == null) {
      setState(() => _formError = TvOnboardingAuthCopy.regionRequired);
      return;
    }

    final useCase = widget.saveOnboardingPreferences;
    if (useCase == null) {
      setState(() => _formError = TvOnboardingAuthCopy.prefsUnavailableMessage);
      return;
    }

    setState(() => _busy = true);
    try {
      await useCase(
        OnboardingPreferences(
          profileName: name,
          language: _language,
          region: region,
          defaultAudioLanguage: _audioLanguage,
          subtitlesEnabled: _subtitlesEnabled,
          autoplayNext: _autoplayNext,
        ),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onContinue();
    } on ProfileFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formError = failure.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formError = TvOnboardingAuthCopy.networkErrorMessage;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brandColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          TvOnboardingAuthCopy.languageSection,
          style: textTheme.titleLarge?.copyWith(color: brand.cloud),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final option in AppLocale.supported)
              MiButton(
                key: ValueKey<String>('onboard-lang-${option.languageTag}'),
                label: option.displayName,
                emphasis: option == _language
                    ? ControlEmphasis.primary
                    : ControlEmphasis.secondary,
                onPressed: _busy ? null : () => _setLanguage(option),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.stack),
        Text(
          TvOnboardingAuthCopy.regionSection,
          style: textTheme.titleLarge?.copyWith(color: brand.cloud),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final country in MvpCountry.supported)
              MiButton(
                key: ValueKey<String>('onboard-region-${country.isoCode}'),
                label: '${country.displayName} (${country.isoCode})',
                emphasis: country == _region
                    ? ControlEmphasis.primary
                    : ControlEmphasis.secondary,
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _region = country;
                          _formError = null;
                        }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.stack),
        Text(
          TvOnboardingAuthCopy.audioLanguageSection,
          style: textTheme.titleLarge?.copyWith(color: brand.cloud),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final option in AppLocale.supported)
              MiButton(
                key: ValueKey<String>('onboard-audio-${option.languageTag}'),
                label: option.displayName,
                emphasis: option == _audioLanguage
                    ? ControlEmphasis.primary
                    : ControlEmphasis.secondary,
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _audioLanguage = option;
                          _formError = null;
                        }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.stack),
        Text(
          TvOnboardingAuthCopy.playbackDefaultsSection,
          style: textTheme.titleLarge?.copyWith(color: brand.cloud),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          TvOnboardingAuthCopy.playbackDefaultsHint,
          style: textTheme.bodyLarge?.copyWith(color: brand.mist),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            MiButton(
              key: const ValueKey<String>('onboard-subtitles-off'),
              label: TvOnboardingAuthCopy.subtitlesOffLabel,
              emphasis: !_subtitlesEnabled
                  ? ControlEmphasis.primary
                  : ControlEmphasis.secondary,
              onPressed: _busy
                  ? null
                  : () => setState(() => _subtitlesEnabled = false),
            ),
            MiButton(
              key: const ValueKey<String>('onboard-subtitles-on'),
              label: TvOnboardingAuthCopy.subtitlesOnLabel,
              emphasis: _subtitlesEnabled
                  ? ControlEmphasis.primary
                  : ControlEmphasis.secondary,
              onPressed: _busy
                  ? null
                  : () => setState(() => _subtitlesEnabled = true),
            ),
            MiButton(
              key: const ValueKey<String>('onboard-autoplay-off'),
              label: TvOnboardingAuthCopy.autoplayOffLabel,
              emphasis: !_autoplayNext
                  ? ControlEmphasis.primary
                  : ControlEmphasis.secondary,
              onPressed: _busy
                  ? null
                  : () => setState(() => _autoplayNext = false),
            ),
            MiButton(
              key: const ValueKey<String>('onboard-autoplay-on'),
              label: TvOnboardingAuthCopy.autoplayOnLabel,
              emphasis: _autoplayNext
                  ? ControlEmphasis.primary
                  : ControlEmphasis.secondary,
              onPressed: _busy
                  ? null
                  : () => setState(() => _autoplayNext = true),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.stack),
        Text(
          TvOnboardingAuthCopy.profileNameSection,
          style: textTheme.titleLarge?.copyWith(color: brand.cloud),
        ),
        const SizedBox(height: AppSpacing.xs),
        TvOnScreenKeyboard(
          controller: _name,
          fieldLabel: TvOnboardingAuthCopy.profileNameLabel,
          hint: TvOnboardingAuthCopy.profileNameHint,
          showTypeFromPhoneHint: true,
          layout: TvOskLayout.letters,
          onChanged: (_) => setState(() => _formError = null),
          onSubmit: _busy ? null : _submit,
        ),
        if (_formError != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _formError!,
            key: const ValueKey<String>('onboard-prefs-error'),
            style: textTheme.bodyLarge?.copyWith(color: brand.error),
          ),
        ],
        const SizedBox(height: AppSpacing.stack),
        MiButton(
          key: const ValueKey<String>('onboard-prefs-continue'),
          label: TvOnboardingAuthCopy.continueLabel,
          state: _busy ? UiState.loading : UiState.defaults,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}
