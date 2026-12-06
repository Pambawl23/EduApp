import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class ModifierLeCours extends ConsumerStatefulWidget {
  const ModifierLeCours({super.key, this.course});

  final Course? course;

  @override
  ConsumerState<ModifierLeCours> createState() => _ModifierLeCoursState();
}

class _ModifierLeCoursState extends ConsumerState<ModifierLeCours> {
  late final TextEditingController titleController;
  late final TextEditingController contentController;
  late final TextEditingController durationController;
  late final TextEditingController positionController;
  late String contentType;
  late String status;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    titleController = TextEditingController(text: course?.title ?? '');
    contentController = TextEditingController(text: course?.content ?? '');
    durationController = TextEditingController(
      text: course?.durationMinutes.toString() ?? '',
    );
    positionController = TextEditingController(
      text: course?.position.toString() ?? '',
    );
    contentType = course?.contentType ?? 'article';
    status = course?.status ?? 'brouillon';
  }

  @override
  void dispose() {
    titleController.dispose();
    contentController.dispose();
    durationController.dispose();
    positionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final course = widget.course;
    final token = ref.read(authProvider).token;
    final duration = int.tryParse(durationController.text.trim());
    final position = int.tryParse(positionController.text.trim());
    final title = titleController.text.trim();
    final content = contentController.text.trim();

    if (course == null || token == null) {
      _showMessage('Impossible de charger le cours ou la session.');
      return;
    }
    if (title.isEmpty || content.isEmpty) {
      _showMessage('Le titre et le contenu sont obligatoires.');
      return;
    }
    if (duration == null || duration < 0 || position == null || position < 1) {
      _showMessage('Vérifiez la durée et la position du cours.');
      return;
    }

    setState(() => isSaving = true);
    try {
      await ref.read(apiClientProvider).updateCourse(
            token,
            Course(
              id: course.id,
              formationId: course.formationId,
              formationTitle: course.formationTitle,
              title: title,
              contentType: contentType,
              content: content,
              durationMinutes: duration,
              position: position,
              status: status,
            ),
          );
      if (!mounted) return;
      _showMessage('Cours modifié.');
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
    final course = widget.course;
    return AdminPage(
      bar: const AdminBar('Modifier le cours'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            'Enregistrer les modifications',
            icon: Icons.save_outlined,
            onPressed: course == null || isSaving ? null : _save,
          ),
          AppButton.text(
            'Annuler',
            onPressed: () => context.pop(false),
          ),
        ],
      ),
      children: [
        if (course == null)
          const InfoBanner(
            'Aucun cours sélectionné. Revenez à la liste et choisissez un cours.',
            icon: Icons.error_outline,
            kind: Kind.danger,
          )
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('#CRS-${course.id}', color: C.primary),
                const SizedBox(height: 8),
                Text(course.formationTitle, style: T.h3),
              ],
            ),
          ),
          gap16,
          Field(
            'Titre du cours',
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
            'Contenu et description',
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
          const Eyebrow('Statut de publication'),
          gap8,
          DropdownButtonFormField<String>(
            initialValue: status,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'brouillon', child: Text('Brouillon')),
              DropdownMenuItem(value: 'publie', child: Text('Publié')),
              DropdownMenuItem(value: 'archive', child: Text('Archivé')),
            ],
            onChanged: isSaving
                ? null
                : (value) => setState(() => status = value!),
          ),
          if (isSaving) const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }
}
