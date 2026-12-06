import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../widgets/widgets.dart';

class CreerUneFormation extends ConsumerStatefulWidget {
  const CreerUneFormation({super.key});

  @override
  ConsumerState<CreerUneFormation> createState() => _CreerUneFormationState();
}

class _CreerUneFormationState extends ConsumerState<CreerUneFormation> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final categoryController = TextEditingController();
  final durationController = TextEditingController();
  String level = 'Débutant';
  bool isSaving = false;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
    durationController.dispose();
    super.dispose();
  }

  Future<void> _save(String status) async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final category = categoryController.text.trim();
    final duration = double.tryParse(durationController.text.trim());
    final token = ref.read(authProvider).token;

    if (title.isEmpty || description.isEmpty || category.isEmpty) {
      _showMessage('Veuillez remplir les champs obligatoires.');
      return;
    }
    if (duration == null || duration <= 0) {
      _showMessage('La durée doit être un nombre d’heures supérieur à zéro.');
      return;
    }
    if (token == null) {
      _showMessage('Reconnectez-vous pour créer une formation.');
      return;
    }

    setState(() => isSaving = true);
    try {
      await ref
          .read(apiClientProvider)
          .createFormation(
            token,
            title: title,
            description: description,
            category: category,
            level: level,
            durationHours: duration,
            status: status,
          );
      if (!mounted) return;
      _showMessage('Formation enregistrée.');
      context.pop(true);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar('Créer une formation'),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            'Publier la formation',
            icon: Icons.publish,
            onPressed: isSaving ? null : () => _save('publiee'),
          ),
          AppButton.secondary(
            'Enregistrer en brouillon',
            icon: Icons.bookmark_border,
            onPressed: isSaving ? null : () => _save('brouillon'),
          ),
        ],
      ),
      children: [
        const Row(
          children: [
            IconBox(Icons.edit_note, size: 44),
            SizedBox(width: 12),
            Expanded(child: Eyebrow('Détails de la formation')),
          ],
        ),
        gap24,
        Field(
          'Titre de la formation',
          hint: 'ex. Architecture Cloud & DevOps',
          controller: titleController,
          required: true,
        ),
        Field(
          'Description',
          hint: 'Décrivez les objectifs et le public visé…',
          controller: descriptionController,
          lines: 4,
          required: true,
        ),
        Field(
          'Catégorie',
          hint: 'ex. Développement Web, Design, IA',
          controller: categoryController,
          required: true,
        ),
        const Eyebrow('Niveau requis'),
        gap8,
        DropdownButtonFormField<String>(
          initialValue: level,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'Débutant', child: Text('Débutant')),
            DropdownMenuItem(
              value: 'Intermédiaire',
              child: Text('Intermédiaire'),
            ),
            DropdownMenuItem(value: 'Avancé', child: Text('Avancé')),
          ],
          onChanged: isSaving
              ? null
              : (value) => setState(() => level = value!),
        ),
        gap16,
        Field(
          'Durée estimée (heures)',
          hint: 'ex. 36',
          prefix: Icons.schedule,
          controller: durationController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          required: true,
        ),
        if (isSaving)
          const Center(child: CircularProgressIndicator())
        else
          const InfoBanner(
            'Les données seront enregistrées dans la base MySQL.',
            icon: Icons.storage_outlined,
            title: 'Enregistrement local',
          ),
      ],
    );
  }
}
