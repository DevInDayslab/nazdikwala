import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../domain/onboarding_state.dart';

/// Public entry routes that do not require an authenticated session.
const authEntryRoutes = <String>{
  AppRoutes.splash,
  AppRoutes.accountDisabled,
  AppRoutes.welcome,
  AppRoutes.otp,
  AppRoutes.name,
  AppRoutes.location,
  AppRoutes.locationDenied,
  AppRoutes.address,
  AppRoutes.notifications,
};

bool isAuthEntryRoute(String path) {
  if (authEntryRoutes.contains(path)) return true;
  return path.startsWith('/onboarding/');
}

bool hasUsableAuthSession({
  required OnboardingState onboarding,
  required String? accessToken,
  bool useApi = AppConfig.defaultUseApi,
}) {
  if (useApi) {
    return accessToken != null && accessToken.isNotEmpty;
  }
  return onboarding.isAuthenticated;
}

String resumeOnboardingRoute(OnboardingState onboarding) {
  if (onboarding.fullName.trim().isEmpty) {
    return AppRoutes.name;
  }
  if (!onboarding.hasUserChosenLocation) {
    return AppRoutes.location;
  }
  return AppRoutes.notifications;
}

/// Destination after splash (and for auth redirects).
String resolvePostSplashLocation({
  required OnboardingState onboarding,
  required String? accessToken,
  bool useApi = AppConfig.defaultUseApi,
}) {
  if (!hasUsableAuthSession(
    onboarding: onboarding,
    accessToken: accessToken,
    useApi: useApi,
  )) {
    return AppRoutes.welcome;
  }

  if (onboarding.fullName.trim().isEmpty) {
    return AppRoutes.name;
  }

  if (!onboarding.hasUserChosenLocation) {
    return AppRoutes.location;
  }

  if (!onboarding.isOnboardingComplete) {
    return resumeOnboardingRoute(onboarding);
  }

  return AppRoutes.home;
}

/// Redirect for protected app surfaces when session/onboarding is incomplete.
String? redirectForAuthGuard({
  required String path,
  required OnboardingState onboarding,
  required String? accessToken,
  bool useApi = AppConfig.defaultUseApi,
}) {
  if (path == AppRoutes.splash) {
    return null;
  }

  final authenticated = hasUsableAuthSession(
    onboarding: onboarding,
    accessToken: accessToken,
    useApi: useApi,
  );

  if (!authenticated) {
    if (path == AppRoutes.welcome ||
        path == AppRoutes.otp ||
        path == AppRoutes.accountDisabled) {
      return null;
    }
    if (isAuthEntryRoute(path)) {
      return AppRoutes.welcome;
    }
    return AppRoutes.welcome;
  }

  // The token is saved a moment before the sign-in is recorded. Until then the
  // login screen owns navigation: redirecting here flashed the name screen at
  // returning users and disposed the screen before it recorded the sign-in.
  if (!onboarding.isAuthenticated &&
      (path == AppRoutes.welcome || path == AppRoutes.otp)) {
    return null;
  }

  if (onboarding.fullName.trim().isEmpty) {
    if (path == AppRoutes.name) return null;
    if (path == AppRoutes.welcome || path == AppRoutes.otp) {
      return AppRoutes.name;
    }
    return AppRoutes.name;
  }

  if (!onboarding.hasUserChosenLocation) {
    if (path == AppRoutes.location ||
        path == AppRoutes.locationDenied ||
        path == AppRoutes.name) {
      return null;
    }
    if (path == AppRoutes.welcome || path == AppRoutes.otp) {
      return AppRoutes.location;
    }
    return AppRoutes.location;
  }

  if (!onboarding.isOnboardingComplete) {
    if (isAuthEntryRoute(path) && path != AppRoutes.welcome) {
      return null;
    }
    return resumeOnboardingRoute(onboarding);
  }

  if (isAuthEntryRoute(path) && path != AppRoutes.splash) {
    return AppRoutes.home;
  }

  return null;
}
