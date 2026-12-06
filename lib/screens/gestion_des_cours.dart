import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../router/app_routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class GestionDesCours extends ConsumerStatefulWidget {
  const GestionDesCours({super.key});

  @override
  ConsumerState<GestionDesCours> createState() => _GestionDesCoursState();
}

class _GestionDesCoursState extends ConsumerState<GestionDesCours> {
  late Future<List<Course>> coursesFuture;

  @override
  void initState() {
    super.initState();
    coursesFuture = _loadCourses();
  }

  Future<List<Course>> _loadCourses() {
    final token = ref.read(authProvider).token;
    if (token == null) {
      throw const ApiException('Reconnectez-vous pour charger les cours.');
    }
    return ref.read(apiClientProvider).listCourses(token);
  }

  Future<void> _openCourse(String route, Course course) async {
    final changed = await context.push<bool>(route, extra: course);
    if (changed == true && mounted) {
      setState(() => coursesFuture = _loadCourses());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar('Gestion des cours', leading: Icons.school_outlined),
      tabs: const AdminTabs(current: 1, items: AdminTabs.standard),
      bottom: AppButton(
        'Ajouter un cours',
        icon: Icons.add,
        onPressed: () async {
          final changed =
              await context.push<bool>(AppRoutes.createCourse);
          if (changed == true && mounted) {
            setState(() => coursesFuture = _loadCourses());
          }
        },
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Eyebrow('Contenu pédagogique', color: C.primary),
              SizedBox(height: 8),
              Text('Cours enregistrés', style: T.h2),
              SizedBox(height: 4),
              Text(
                'Les cours et leurs formations sont chargés depuis MySQL.',
                style: T.caption,
              ),
            ],
          ),
        ),
        gap16,
        FutureBuilder<List<Course>>(
          future: coursesFuture,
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
            final courses = snapshot.data!;
            if (courses.isEmpty) {
              return const InfoBanner(
                'Aucun cours enregistré. Utilisez « Ajouter un cours » pour commencer.',
                icon: Icons.info_outline,
              );
            }
            return Column(
              children: [
                for (final course in courses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Tag('#${course.id}'),
                              const SizedBox(width: 8),
                              const IconBox(Icons.auto_stories_outlined, size: 36),
                              const Spacer(),
                              StatusBadge(
                                _statusLabel(course.status),
                                _statusKind(course.status),
                              ),
                            ],
                          ),
                          gap12,
                          Text(course.title, style: T.title),
                          const SizedBox(height: 4),
                          Text(course.formationTitle, style: T.caption),
                          gap8,
                          Row(
                            children: [
                              const Icon(
                                Icons.description_outlined,
                                size: 14,
                                color: C.meta,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${course.contentType.toUpperCase()} • '
                                '${course.durationMinutes} min • Position ${course.position}',
                                style: T.caption,
                              ),
                            ],
                          ),
                          const Divider(height: 24, color: C.divider),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: 'Modifier le cours',
                                onPressed: () =>
                                    _openCourse(AppRoutes.editCourse, course),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Supprimer le cours',
                                onPressed: () =>
                                    _openCourse(AppRoutes.deleteCourse, course),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: C.danger,
                                ),
                              ),
                            ],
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

  String _statusLabel(String status) => switch (status) {
        'publie' => 'Publié',
        'archive' => 'Archivé',
        _ => 'Brouillon',
      };

  Kind _statusKind(String status) => switch (status) {
        'publie' => Kind.published,
        'archive' => Kind.archived,
        _ => Kind.draft,
      };
}
