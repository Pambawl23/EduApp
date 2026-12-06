import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../router/app_routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class CreerUnExamenEtape1 extends ConsumerStatefulWidget {
  const CreerUnExamenEtape1({super.key});

  @override
  ConsumerState<CreerUnExamenEtape1> createState() =>
      _CreerUnExamenEtape1State();
}

class _CreerUnExamenEtape1State extends ConsumerState<CreerUnExamenEtape1> {
  final titleController = TextEditingController();
  final scoreController = TextEditingController(text: '75');
  final durationController = TextEditingController(text: '45');
  final attemptsController = TextEditingController(text: '1');
  late final Future<List<Formation>> formationsFuture;
  int? formationId;

  @override
  void initState() {
    super.initState();
    formationsFuture = _loadFormations();
  }

  Future<List<Formation>> _loadFormations() {
    final token = ref.read(authProvider).token;
    if (token == null) {
      throw const ApiException('Reconnectez-vous pour charger les formations.');
    }
    return ref.read(apiClientProvider).listFormations(token);
  }

  @override
  void dispose() {
    titleController.dispose();
    scoreController.dispose();
    durationController.dispose();
    attemptsController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final title = titleController.text.trim();
    final score = double.tryParse(scoreController.text.trim());
    final duration = int.tryParse(durationController.text.trim());
    final attempts = int.tryParse(attemptsController.text.trim());

    if (title.isEmpty || formationId == null) {
      _showMessage('Ajoutez un titre et sélectionnez une formation.');
      return;
    }
    if (score == null ||
        score < 0 ||
        score > 100 ||
        duration == null ||
        duration < 1 ||
        attempts == null ||
        attempts < 1) {
      _showMessage('Vérifiez le seuil, la durée et le nombre de tentatives.');
      return;
    }

    final result = await context.push<bool>(
      AppRoutes.createExamQuestions,
      extra: <String, Object>{
        'title': title,
        'formation_id': formationId!,
        'passing_score': score,
        'duration_minutes': duration,
        'max_attempts': attempts,
      },
    );
    if (result == true && mounted) context.pop(true);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar('Créer un examen'),
      bottom: AppButton(
        'Continuer vers les questions',
        icon: Icons.arrow_forward,
        onPressed: _continue,
      ),
      children: [
        const Text('Paramètres généraux', style: T.h2),
        gap8,
        const ProgressBar(0.5),
        gap24,
        Field(
          'Titre de l’examen',
          hint: 'ex. Évaluation finale',
          controller: titleController,
          required: true,
        ),
        const Eyebrow('Formation liée *'),
        gap8,
        FutureBuilder<List<Formation>>(
          future: formationsFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return InfoBanner(
                snapshot.error.toString(),
                icon: Icons.error_outline,
                kind: Kind.danger,
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final formations = snapshot.data!;
            if (formations.isEmpty) {
              return const InfoBanner(
                'Créez d’abord une formation avant de créer un examen.',
                icon: Icons.info_outline,
              );
            }
            return DropdownButtonFormField<int>(
              initialValue: formationId,
              decoration: const InputDecoration(
                hintText: 'Sélectionner une formation',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final formation in formations)
                  DropdownMenuItem(
                    value: formation.id,
                    child: Text(formation.title),
                  ),
              ],
              onChanged: (value) => setState(() => formationId = value),
            );
          },
        ),
        gap16,
        Row(
          children: [
            Expanded(
              child: Field(
                'Seuil de réussite (%)',
                controller: scoreController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                required: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Field(
                'Durée (minutes)',
                controller: durationController,
                keyboardType: TextInputType.number,
                required: true,
              ),
            ),
          ],
        ),
        Field(
          'Tentatives maximales',
          controller: attemptsController,
          keyboardType: TextInputType.number,
          required: true,
        ),
        const InfoBanner(
          'Les questions sont ajoutées à l’étape suivante.',
          icon: Icons.info_outline,
        ),
      ],
    );
  }
}
