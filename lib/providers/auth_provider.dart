
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';

enum UserRole {
  apprenant,
  administrateur,
}

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final UserRole? role;
  final String? email;
  final String? firstName;
  final String? token;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.role,
    this.email,
    this.firstName,
    this.token,
  });
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState();
  }

  Future<void> login(String email, String password) async {
    state = const AuthState(isLoading: true);
    try {
      final session = await ref.read(apiClientProvider).login(email, password);
      state = _authenticatedState(session);
    } finally {
      if (state.isLoading) state = const AuthState();
    }
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    state = const AuthState(isLoading: true);
    try {
      final session = await ref.read(apiClientProvider).register(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password,
          );
      state = _authenticatedState(session);
    } finally {
      if (state.isLoading) state = const AuthState();
    }
  }

  AuthState _authenticatedState(UserSession session) => AuthState(
        isAuthenticated: true,
        role: session.role == 'administrateur'
            ? UserRole.administrateur
            : UserRole.apprenant,
        email: session.email,
        firstName: session.firstName,
        token: session.token,
      );

  Future<void> logout() async {
    final token = state.token;
    state = const AuthState();
    if (token != null) await ref.read(apiClientProvider).logout(token);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
