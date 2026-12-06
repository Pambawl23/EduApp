import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../router/app_routes.dart';
import '../services/api_client.dart';

class PageInscription extends ConsumerStatefulWidget {
  const PageInscription({super.key});

  @override
  ConsumerState<PageInscription> createState() => _PageInscriptionState();
}

class _PageInscriptionState extends ConsumerState<PageInscription> {
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool isSubmitting = false;

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> register() async {
    final firstName = firstNameController.text.trim();
    final lastName = lastNameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if ([firstName, lastName, email, password].any((value) => value.isEmpty)) {
      _showMessage('Veuillez remplir tous les champs.');
      return;
    }
    if (password != confirmPasswordController.text) {
      _showMessage('Les mots de passe ne correspondent pas.');
      return;
    }

    setState(() => isSubmitting = true);
    try {
      await ref.read(authProvider.notifier).register(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password,
          );
      if (mounted) context.go(AppRoutes.learnerDashboard);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inscription')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field('NOM', 'Votre nom', lastNameController),
              _field('PRÉNOM', 'Votre prénom', firstNameController),
              _field(
                'E-MAIL',
                'votre.email@domaine.com',
                emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              _field(
                'MOT DE PASSE',
                '8 caractères minimum',
                passwordController,
                obscureText: true,
              ),
              _field(
                'CONFIRMER LE MOT DE PASSE',
                'Répétez le mot de passe',
                confirmPasswordController,
                obscureText: true,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: isSubmitting ? null : register,
                child: isSubmitting
                    ? const CircularProgressIndicator()
                    : const Text("S'inscrire"),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.go(AppRoutes.login),
                child: const Text('Retour à la connexion'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    TextEditingController controller, {
    bool obscureText = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
