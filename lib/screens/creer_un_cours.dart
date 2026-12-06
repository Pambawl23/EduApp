import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../widgets/widgets.dart';

class CreerUnCours extends ConsumerStatefulWidget {
  const CreerUnCours({super.key});

  @override
  ConsumerState<CreerUnCours> createState() => _CreerUnCoursState();
}

class _CreerUnCoursState extends ConsumerState<CreerUnCours> {
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  final durationController = TextEditingController(text: '45');
  final positionController = TextEditingController(text: '1');
  late final Future<List<Formation>> formationsFuture;
  int? formationId;
  String contentType = 'article';
  bool isSaving = false;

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
    contentController.dispose();
    durationController.dispose();
    positionController.dispose();
    super.dispose();
  }

  Future<void> _save(String status) async {
    final token = ref.read(authProvider).token;
    final title = titleController.text.trim();
    final content = contentController.text.trim();
    final duration = int.tryParse(durationController.text.trim());
    final position = int.tryParse(positionController.text.trim());

    if (formationId == null || title.isEmpty || content.isEmpty) {
      _showMessage('Choisissez une formation et remplissez les champs requis.');
      return;
    }
    if (duration == null || duration < 0 || position == null || position < 1) {
      _showMessage('Vérifiez la durée et la position du cours.');
      return;
    }
    if (token == null) {
      _showMessage('Reconnectez-vous pour créer un cours.');
      return;
    }

    setState(() => isSaving = true);
    try {
      await ref.read(apiClientProvider).createCourse(
            token,
            formationId: formationId!,
            title: title,
            contentType: contentType,
            content: content,
            durationMinutes: duration,
            position: position,
            status: status,
          );
      if (!mounted) return;
      _showMessage('Cours enregistré.');
      context.pop(true);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar('Créer un cours'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            'Publier le cours',
            icon: Icons.cloud_upload_outlined,
            onPressed: isSaving ? null : () => _save('publie'),
          ),
          AppButton.secondary(
            'Enregistrer en brouillon',
            icon: Icons.drafts_outlined,
            onPressed: isSaving ? null : () => _save('brouillon'),
          ),
        ],
      ),
      children: [
        const Row(
          children: [
            IconBox(Icons.auto_stories_outlined, size: 44),
            SizedBox(width: 12),
            Expanded(child: Eyebrow('Nouveau contenu pédagogique')),
          ],
        ),
        gap24,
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
                'Créez d’abord une formation avant d’ajouter un cours.',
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
              onChanged: isSaving
                  ? null
                  : (value) => setState(() => formationId = value),
            );
          },
        ),
        gap16,
        Field(
          'Titre du cours',
          hint: 'ex. Maîtriser les interfaces et types avancés',
          controller: titleController,
          required: true,
        ),
        const Eyebrow('Type de contenu'),
        gap8,
        DropdownButtonFormField<String>(
          initialValue: contentType,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'video', child: Text('Vidéo')),
            DropdownMenuItem(value: 'pdf', child: Text('Document PDF')),
            DropdownMenuItem(value: 'article', child: Text('Article / Note')),
            DropdownMenuItem(value: 'quiz', child: Text('Quiz')),
          ],
          onChanged: isSaving
              ? null
              : (value) => setState(() => contentType = value!),
        ),
        gap16,
        Field(
          'Contenu et directives',
          hint: 'Décrivez le contenu de la leçon…',
          controller: contentController,
          lines: 4,
          required: true,
        ),
        Row(
          children: [
            Expanded(
              child: Field(
                'Durée (minutes)',
                controller: durationController,
                keyboardType: TextInputType.number,
                prefix: Icons.schedule,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Field(
                'Position',
                controller: positionController,
                keyboardType: TextInputType.number,
                prefix: Icons.reorder,
              ),
            ),
          ],
        ),
        if (isSaving) const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}
