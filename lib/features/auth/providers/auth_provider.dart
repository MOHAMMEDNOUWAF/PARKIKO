import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../services/firebase_auth_service.dart';

/// State of the active authenticated user profile.
final currentUserProfileProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<UserProfile?>>((ref) {
  final authService = ref.watch(firebaseAuthServiceProvider);
  return AuthNotifier(authService);
});

class AuthNotifier extends StateNotifier<AsyncValue<UserProfile?>> {
  final FirebaseAuthService _authService;

  AuthNotifier(this._authService) : super(const AsyncLoading()) {
    checkInitialSession();
  }

  /// Checks if an active authenticated Firebase session exists on app boot.
  Future<void> checkInitialSession() async {
    try {
      final profile = await _authService.getCurrentUserProfile().timeout(
            const Duration(seconds: 3),
            onTimeout: () => null,
          );
      if (profile != null && profile.isAuthorized && profile.isActive) {
        state = AsyncData(profile);
      } else {
        if (profile != null && (!profile.isAuthorized || !profile.isActive)) {
          await _authService.signOut();
        }
        state = const AsyncData(null);
      }
    } catch (_) {
      state = const AsyncData(null);
    }
  }

  /// Signs in using the Parkiko User ID and password.
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    final result = await _authService.signInWithIdentifier(
      identifier: identifier,
      password: password,
      rememberMe: rememberMe,
    );

    if (result.isSuccess && result.profile != null) {
      state = AsyncData(result.profile);
    }
    return result;
  }

  /// Terminates the Firebase Authentication session.
  Future<void> signOut() async {
    await _authService.signOut();
    state = const AsyncData(null);
  }
}

