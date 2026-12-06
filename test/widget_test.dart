import 'dart:convert';

import 'package:eduapp/main.dart';
import 'package:eduapp/providers/auth_provider.dart';
import 'package:eduapp/router/app_routes.dart';
import 'package:eduapp/services/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('API login sends credentials and trusts the returned role', () async {
    late http.Request request;
    final client = ApiClient(
      baseUri: Uri.parse('https://example.test/api/'),
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'token': 'server-token',
            'user': {
              'id': 7,
              'first_name': 'Admin',
              'last_name': 'User',
              'email': 'admin@example.com',
              'role': 'administrateur',
            },
          }),
          200,
        );
      }),
    );

    final session = await client.login('admin@example.com', 'password123');

    expect(request.url.path, '/api/auth/login');
    expect(jsonDecode(request.body), {
      'email': 'admin@example.com',
      'password': 'password123',
    });
    expect(session.token, 'server-token');
    expect(session.role, 'administrateur');
    client.close();
  });

  testWidgets('registration and learner sign-in use the API role', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_FakeApiClient())],
        child: const EduApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<UserRole>), findsNothing);

    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    expect(find.text('Inscription'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Fatou');
    await tester.enterText(find.byType(TextField).at(1), 'Diallo');
    await tester.enterText(find.byType(TextField).at(2), 'fatou@example.com');
    await tester.enterText(find.byType(TextField).at(3), 'password123');
    await tester.enterText(find.byType(TextField).at(4), 'password123');
    await tester.ensureVisible(find.text("S'inscrire"));
    await tester.tap(find.text("S'inscrire"));
    await tester.pumpAndSettle();

    expect(find.text('Bonjour, Fatou'), findsOneWidget);

    GoRouter.of(tester.element(find.text('Bonjour, Fatou')))
        .go(AppRoutes.logout);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer la déconnexion'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'fatou@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Bonjour, Fatou'), findsOneWidget);
  });

  testWidgets('administrator role comes from the API and guards admin routes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_FakeApiClient())],
        child: const EduApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'admin@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Statistiques Performance'), findsOneWidget);

    GoRouter.of(tester.element(find.text('Statistiques Performance')))
        .go(AppRoutes.catalogue);
    await tester.pumpAndSettle();

    expect(find.text('Statistiques Performance'), findsOneWidget);
  });
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient()
      : super(
          client: MockClient((_) async => http.Response('{}', 200)),
        );

  @override
  Future<UserSession> login(String email, String password) async {
    if (password.isEmpty) throw const ApiException('Mot de passe requis.');
    return _session(email, email == 'admin@example.com');
  }

  @override
  Future<UserSession> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async => _session(email, false, firstName: firstName, lastName: lastName);

  @override
  Future<void> logout(String token) async {}

  UserSession _session(
    String email,
    bool isAdmin, {
    String firstName = 'Fatou',
    String lastName = 'Diallo',
  }) => UserSession(
    token: 'test-token',
    id: 1,
    firstName: firstName,
    lastName: lastName,
    email: email,
    role: isAdmin ? 'administrateur' : 'apprenant',
  );
}
