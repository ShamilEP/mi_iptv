import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/error/failures.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/core/widgets/type_from_phone_hint.dart';
import 'package:mi_iptv/core/l10n/app_locale.dart';
import 'package:mi_iptv/features/auth/domain/entities/session_tokens.dart';
import 'package:mi_iptv/features/auth/domain/repositories/auth_repository.dart';
import 'package:mi_iptv/features/auth/domain/repositories/session_token_store.dart';
import 'package:mi_iptv/features/auth/domain/usecases/login_account.dart';
import 'package:mi_iptv/features/auth/domain/usecases/register_account.dart';
import 'package:mi_iptv/features/auth/presentation/tv/tv_onboarding_auth_page.dart';
import 'package:mi_iptv/features/auth/presentation/tv/tv_onboarding_auth_step.dart';
import 'package:mi_iptv/features/profiles/domain/entities/mvp_country.dart';
import 'package:mi_iptv/features/profiles/domain/entities/onboarding_preferences.dart';
import 'package:mi_iptv/features/profiles/domain/entities/user_profile.dart';
import 'package:mi_iptv/features/profiles/domain/repositories/profiles_repository.dart';
import 'package:mi_iptv/features/profiles/domain/usecases/save_onboarding_preferences.dart';

final class _ScriptedAuthRepository implements AuthRepository {
  _ScriptedAuthRepository({this.registerFailure, this.loginFailure});

  AuthFailure? registerFailure;
  AuthFailure? loginFailure;
  int registerCalls = 0;
  int loginCalls = 0;

  @override
  Future<SessionTokens> register({
    required String email,
    required String password,
  }) async {
    registerCalls += 1;
    final failure = registerFailure;
    if (failure != null) throw failure;
    return const SessionTokens(accessToken: 'a', refreshToken: 'r');
  }

  @override
  Future<SessionTokens> login({
    required String email,
    required String password,
  }) async {
    loginCalls += 1;
    final failure = loginFailure;
    if (failure != null) throw failure;
    return const SessionTokens(accessToken: 'a2', refreshToken: 'r2');
  }
}

final class _MemorySessionStore implements SessionTokenStore {
  SessionTokens? saved;

  @override
  Future<void> save(SessionTokens tokens) async => saved = tokens;

  @override
  Future<SessionTokens?> read() async => saved;

  @override
  Future<void> clear() async => saved = null;
}

final class _FakeProfiles implements ProfilesRepository {
  OnboardingPreferences? saved;
  int createCalls = 0;

  @override
  Future<List<UserProfile>> listProfiles() async => const <UserProfile>[];

  @override
  Future<UserProfile> createProfile(OnboardingPreferences prefs) async {
    createCalls += 1;
    saved = prefs;
    return UserProfile(
      id: 'p-1',
      name: prefs.profileName,
      language: prefs.language,
      region: prefs.region,
      isDefault: true,
      autoplay: prefs.autoplayNext,
      subtitlesEnabled: prefs.subtitlesEnabled,
      defaultAudioLanguage: prefs.defaultAudioLanguage,
    );
  }

  @override
  Future<UserProfile> updateProfile({
    required String id,
    required OnboardingPreferences prefs,
  }) async {
    saved = prefs;
    return UserProfile(
      id: id,
      name: prefs.profileName,
      language: prefs.language,
      region: prefs.region,
      isDefault: true,
      autoplay: prefs.autoplayNext,
      subtitlesEnabled: prefs.subtitlesEnabled,
      defaultAudioLanguage: prefs.defaultAudioLanguage,
    );
  }
}

void main() {
  Future<void> pump(
    WidgetTester tester, {
    TvOnboardingAuthStep? step,
    RegisterAccount? registerAccount,
    LoginAccount? loginAccount,
    SaveOnboardingPreferences? saveOnboardingPreferences,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.tvDark(),
        home: TvOnboardingAuthPage(
          initialStep: step ?? TvOnboardingAuthStep.registerLogin,
          registerAccount: registerAccount,
          loginAccount: loginAccount,
          saveOnboardingPreferences: saveOnboardingPreferences,
        ),
      ),
    );
  }

  (RegisterAccount, LoginAccount, _ScriptedAuthRepository, _MemorySessionStore)
      wiredUseCases({
    AuthFailure? registerFailure,
    AuthFailure? loginFailure,
  }) {
    final auth = _ScriptedAuthRepository(
      registerFailure: registerFailure,
      loginFailure: loginFailure,
    );
    final store = _MemorySessionStore();
    return (
      RegisterAccount(auth: auth, sessionTokenStore: store),
      LoginAccount(auth: auth, sessionTokenStore: store),
      auth,
      store,
    );
  }

  Future<void> fillValidCredentials(WidgetTester tester) async {
    // Email field is active first — type via OSK keys where possible, then
    // set controllers through the fields for speed / reliability.
    final fields = find.byType(TextField);
    expect(fields, findsOneWidget);
    await tester.enterText(fields, 'user@example.com');
    await tester.pump();

    await tester.tap(find.text(TvOnboardingAuthCopy.editPasswordLabel));
    await tester.pumpAndSettle();

    final passwordField = find.byType(TextField);
    expect(passwordField, findsOneWidget);
    await tester.enterText(passwordField, 'Secret1!');
    await tester.pump();
  }

  test('DSN-031 step copy locks DoD titles', () {
    expect(
      TvOnboardingAuthCopy.titleFor(TvOnboardingAuthStep.registerLogin),
      'Register / Login',
    );
    expect(
      TvOnboardingAuthCopy.titleFor(TvOnboardingAuthStep.preferences),
      'Preferences',
    );
    expect(
      TvOnboardingAuthCopy.titleFor(TvOnboardingAuthStep.addSource),
      'Add source',
    );
    expect(
      TvOnboardingAuthCopy.titleFor(TvOnboardingAuthStep.validationResult),
      'Validation result',
    );
    expect(
      TvOnboardingAuthCopy.titleFor(TvOnboardingAuthStep.continueLater),
      'Continue later',
    );
  });

  testWidgets('register/login shows Companion text hint and auth actions', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Register / Login'), findsOneWidget);
    expect(find.text(TypeFromPhoneHint.defaultLabel), findsWidgets);
    expect(find.text(TvOnboardingAuthCopy.loginLabel), findsOneWidget);
    expect(find.text(TvOnboardingAuthCopy.registerLabel), findsOneWidget);
    expect(find.text(TvOnboardingAuthCopy.continueLaterLabel), findsOneWidget);
  });

  testWidgets('password field is masked', (tester) async {
    await pump(tester);
    await tester.tap(find.text(TvOnboardingAuthCopy.editPasswordLabel));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
  });

  testWidgets('empty submit shows validation and skips repository', (
    tester,
  ) async {
    final wired = wiredUseCases();
    await pump(
      tester,
      registerAccount: wired.$1,
      loginAccount: wired.$2,
    );

    await tester.tap(find.text(TvOnboardingAuthCopy.registerLabel));
    await tester.pumpAndSettle();

    expect(find.text(TvOnboardingAuthCopy.emptyFieldsMessage), findsOneWidget);
    expect(wired.$3.registerCalls, 0);
    expect(find.text('Preferences'), findsNothing);
  });

  testWidgets('register success advances to Preferences', (tester) async {
    final wired = wiredUseCases();
    await pump(
      tester,
      registerAccount: wired.$1,
      loginAccount: wired.$2,
    );
    await fillValidCredentials(tester);

    await tester.tap(find.text(TvOnboardingAuthCopy.registerLabel));
    await tester.pumpAndSettle();

    expect(wired.$3.registerCalls, 1);
    expect(wired.$4.saved?.accessToken, 'a');
    expect(find.text('Preferences'), findsOneWidget);
  });

  testWidgets('email conflict offers login and second submit logs in', (
    tester,
  ) async {
    final auth = _ScriptedAuthRepository(
      registerFailure: const AuthFailure(
        TvOnboardingAuthCopy.emailConflictMessage,
        AuthFailureKind.emailConflict,
      ),
    );
    final store = _MemorySessionStore();
    final register = RegisterAccount(auth: auth, sessionTokenStore: store);
    final login = LoginAccount(auth: auth, sessionTokenStore: store);

    await pump(tester, registerAccount: register, loginAccount: login);
    await fillValidCredentials(tester);

    await tester.tap(find.text(TvOnboardingAuthCopy.registerLabel));
    await tester.pumpAndSettle();

    expect(
      find.text(TvOnboardingAuthCopy.emailConflictMessage),
      findsOneWidget,
    );
    expect(auth.registerCalls, 1);
    expect(auth.loginCalls, 0);
    expect(find.text('Preferences'), findsNothing);

    await tester.tap(find.text(TvOnboardingAuthCopy.loginLabel));
    await tester.pumpAndSettle();

    expect(auth.loginCalls, 1);
    expect(store.saved?.accessToken, 'a2');
    expect(find.text('Preferences'), findsOneWidget);
  });

  testWidgets('Continue later navigates to continue-later step', (tester) async {
    await pump(tester);

    await tester.tap(find.text(TvOnboardingAuthCopy.continueLaterLabel));
    await tester.pumpAndSettle();

    expect(find.text('Continue later'), findsWidgets);
    expect(
      find.text(
        'You can finish register/login, preferences, and sources anytime.',
      ),
      findsOneWidget,
    );
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('preferences require country and profile name', (tester) async {
    final profiles = _FakeProfiles();
    await pump(
      tester,
      step: TvOnboardingAuthStep.preferences,
      saveOnboardingPreferences: SaveOnboardingPreferences(profiles: profiles),
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey<String>('onboard-prefs-continue')),
    );

    expect(find.text(TvOnboardingAuthCopy.profileNameRequired), findsOneWidget);
    expect(profiles.createCalls, 0);
    expect(find.text('Add source'), findsNothing);
  });

  testWidgets('preferences save advances to add source', (tester) async {
    final profiles = _FakeProfiles();
    await pump(
      tester,
      step: TvOnboardingAuthStep.preferences,
      saveOnboardingPreferences: SaveOnboardingPreferences(profiles: profiles),
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey<String>('onboard-lang-es')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey<String>('onboard-region-DO')),
    );

    await tester.enterText(find.byType(TextField), 'Alex');
    await tester.pump();

    await tapVisible(
      tester,
      find.byKey(const ValueKey<String>('onboard-prefs-continue')),
    );

    expect(profiles.createCalls, 1);
    expect(profiles.saved?.profileName, 'Alex');
    expect(profiles.saved?.language, AppLocale.es);
    expect(profiles.saved?.region, MvpCountry.do_);
    expect(profiles.saved?.subtitlesEnabled, isFalse);
    expect(profiles.saved?.autoplayNext, isFalse);
    expect(find.text('Add source'), findsOneWidget);
    expect(find.text(TvOnboardingAuthCopy.validateLabel), findsOneWidget);
    expect(find.text('M3U'), findsOneWidget);
    expect(find.text('Xtream'), findsOneWidget);
  });
}
