import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class SupprimerLeCours extends ConsumerStatefulWidget {
  const SupprimerLeCours({super.key, this.course});

  final Course? course;

  @override
  ConsumerState<SupprimerLeCours> createState() => _SupprimerLeCoursState();
}

class _SupprimerLeCoursState extends ConsumerState<SupprimerLeCours> {
  bool isDeleting = false;

  Future<void> _delete() async {
    final course = widget.course;
    final token = ref.read(authProvider).token;
    if (course == null || token == null) {
      _showMessage('Impossible de charger le cours ou la session.');
      return;
    }

    setState(() => isDeleting = true);
    try {
      await ref.read(apiClientProvider).deleteCourse(token, course.id);
      if (!mounted) return;
      _showMessage('Cours supprimé.');
      context.pop(true);
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => isDeleting = false);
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
    return DialogPage(
      bar: const AdminBar('Supprimer le cours'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WarningHeader(
            'Supprimer ce cours ?',
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Attention : ',
                    style: TextStyle(
                      color: C.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: course == null
                        ? 'Cette action est irréversible.'
                        : 'Le cours « ${course.title} » sera supprimé définitivement.',
                  ),
                ],
              ),
            ),
          ),
          if (course != null)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: C.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_outlined, color: C.meta),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow('Élément ciblé'),
                        Text(course.title, style: T.title),
                        Text(course.formationTitle, style: T.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          AppButton.danger(
            isDeleting ? 'Suppression…' : 'Confirmer la suppression',
            icon: Icons.delete_outline,
            onPressed: course == null || isDeleting ? null : _delete,
          ),
          AppButton.text(
            'Conserver le cours',
            onPressed: () => context.pop(false),
          ),
        ],
      ),
    );
  }
}
