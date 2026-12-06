import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../router/app_routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class GestionDesExamens extends ConsumerStatefulWidget {
  const GestionDesExamens({super.key});

  @override
  ConsumerState<GestionDesExamens> createState() => _GestionDesExamensState();
}

class _GestionDesExamensState extends ConsumerState<GestionDesExamens> {
  late Future<List<Exam>> examsFuture;

  @override
  void initState() {
    super.initState();
    examsFuture = _loadExams();
  }

  Future<List<Exam>> _loadExams() {
    final token = ref.read(authProvider).token;
    if (token == null) {
      throw const ApiException('Reconnectez-vous pour charger les examens.');
    }
    return ref.read(apiClientProvider).listExams(token);
  }

  Future<void> _createExam() async {
    final created = await context.push<bool>(AppRoutes.createExam);
    if (created == true && mounted) {
      setState(() => examsFuture = _loadExams());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar(
        'Gestion des examens',
        leading: Icons.school_outlined,
      ),
      tabs: const AdminTabs(current: 2, items: AdminTabs.standard),
      bottom: AppButton(
        'Créer un examen',
        icon: Icons.add,
        onPressed: _createExam,
      ),
      children: [
        const SearchBox('Rechercher un examen...'),
        gap16,
        FutureBuilder<List<Exam>>(
          future: examsFuture,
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
            final exams = snapshot.data!;
            if (exams.isEmpty) {
              return const InfoBanner(
                'Aucun examen enregistré. Créez le premier examen.',
                icon: Icons.info_outline,
              );
            }
            return Column(
              children: [
                for (final exam in exams)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.assignment_outlined,
                                size: 18,
                                color: C.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  exam.formationTitle,
                                  style: T.caption,
                                ),
                              ),
                              StatusBadge(
                                _statusLabel(exam.status),
                                exam.status == 'publie'
                                    ? Kind.published
                                    : Kind.draft,
                              ),
                            ],
                          ),
                          gap12,
                          Text(exam.title, style: T.h3),
                          const Divider(height: 24, color: C.divider),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _meta(
                                Icons.quiz_outlined,
                                '${exam.questionCount} questions',
                              ),
                              _meta(
                                Icons.check_circle_outline,
                                'Réussite : ${exam.passingScore}%',
                              ),
                              _meta(
                                Icons.schedule,
                                '${exam.durationMinutes} min',
                              ),
                              _meta(
                                Icons.replay,
                                '${exam.maxAttempts} tentative(s)',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text('#${exam.id}', style: T.caption),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: C.meta),
      const SizedBox(width: 4),
      Text(text, style: T.caption),
    ],
  );

  String _statusLabel(String status) => switch (status) {
    'publie' => 'Publié',
    'archive' => 'Archivé',
    _ => 'Brouillon',
  };
}
