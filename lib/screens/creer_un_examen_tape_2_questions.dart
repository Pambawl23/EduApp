import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class CreerUnExamenEtape2 extends ConsumerStatefulWidget {
  const CreerUnExamenEtape2({super.key});

  @override
  ConsumerState<CreerUnExamenEtape2> createState() =>
      _CreerUnExamenEtape2State();
}

class _CreerUnExamenEtape2State extends ConsumerState<CreerUnExamenEtape2> {
  final List<_QuestionFields> questions = [_QuestionFields()];
  bool isSaving = false;

  @override
  void dispose() {
    for (final question in questions) {
      question.dispose();
    }
    super.dispose();
  }

  Future<void> _publish() async {
    final extra = GoRouterState.of(context).extra;
    if (extra is! Map<String, Object>) {
      _showMessage('Les paramètres de l’examen sont manquants.');
      return;
    }
    final token = ref.read(authProvider).token;
    if (token == null) {
      _showMessage('Reconnectez-vous pour créer un examen.');
      return;
    }

    final payload = <Map<String, Object>>[];
    for (final question in questions) {
      final text = question.textController.text.trim();
      final answer = question.answerController.text.trim();
      final points = double.tryParse(question.pointsController.text.trim());
      if (text.isEmpty || answer.isEmpty || points == null || points <= 0) {
        _showMessage('Chaque question doit avoir un énoncé, une réponse et un barème valide.');
        return;
      }
      payload.add({
        'question': text,
        'answer': answer,
        'points': points,
        'type': 'reponse_libre',
      });
    }

    setState(() => isSaving = true);
    try {
      await ref.read(apiClientProvider).createExam(
            token,
            formationId: int.parse(extra['formation_id'].toString()),
            title: extra['title'] as String,
            passingScore: double.parse(extra['passing_score'].toString()),
            durationMinutes: int.parse(extra['duration_minutes'].toString()),
            maxAttempts: int.parse(extra['max_attempts'].toString()),
            questions: payload,
            status: 'publie',
          );
      if (!mounted) return;
      _showMessage('Examen enregistré.');
      context.pop(true);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } on FormatException {
      _showMessage('Les paramètres de l’examen sont invalides.');
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _addQuestion() => setState(() => questions.add(_QuestionFields()));

  void _removeQuestion(int index) {
    setState(() {
      questions.removeAt(index).dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar('Questions de l’examen'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            isSaving ? 'Enregistrement…' : 'Enregistrer l’examen',
            icon: Icons.verified_outlined,
            onPressed: isSaving ? null : _publish,
          ),
          AppButton.secondary(
            'Ajouter une question',
            icon: Icons.add,
            onPressed: isSaving ? null : _addQuestion,
          ),
        ],
      ),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Questions', style: T.h2)),
            Text('${questions.length} au total', style: T.caption),
          ],
        ),
        gap8,
        const ProgressBar(1),
        gap16,
        for (var index = 0; index < questions.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Eyebrow(
                          'Question ${index + 1}',
                          color: C.primary,
                        ),
                      ),
                      if (questions.length > 1)
                        IconButton(
                          tooltip: 'Supprimer la question',
                          onPressed: isSaving ? null : () => _removeQuestion(index),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: C.danger,
                          ),
                        ),
                    ],
                  ),
                  Field(
                    'Énoncé',
                    hint: 'Saisissez la question',
                    controller: questions[index].textController,
                    lines: 3,
                    required: true,
                  ),
                  Field(
                    'Réponse attendue',
                    hint: 'Saisissez la réponse correcte',
                    controller: questions[index].answerController,
                    lines: 2,
                    required: true,
                  ),
                  Field(
                    'Points',
                    hint: '1',
                    controller: questions[index].pointsController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    required: true,
                  ),
                ],
              ),
            ),
          ),
        if (isSaving) const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}

class _QuestionFields {
  final textController = TextEditingController();
  final answerController = TextEditingController();
  final pointsController = TextEditingController(text: '1');

  void dispose() {
    textController.dispose();
    answerController.dispose();
    pointsController.dispose();
  }
}
