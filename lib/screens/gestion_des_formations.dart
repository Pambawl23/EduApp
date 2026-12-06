import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../router/app_routes.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class GestionDesFormations extends ConsumerStatefulWidget {
  const GestionDesFormations({super.key});

  @override
  ConsumerState<GestionDesFormations> createState() =>
      _GestionDesFormationsState();
}

class _GestionDesFormationsState extends ConsumerState<GestionDesFormations> {
  late Future<List<Formation>> formationsFuture;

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

  Future<void> _createFormation() async {
    final created = await context.push<bool>(AppRoutes.createFormation);
    if (created == true && mounted) {
      setState(() => formationsFuture = _loadFormations());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      bar: const AdminBar('Gestion des formations', leading: Icons.menu),
      tabs: const AdminTabs(current: 1, items: AdminTabs.standard),
      bottom: AppButton(
        'Créer une formation',
        icon: Icons.add_circle_outline,
        onPressed: _createFormation,
      ),
      children: [
        const SearchBox('Rechercher une formation...'),
        gap16,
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
                'Aucune formation enregistrée. Créez votre première formation.',
                icon: Icons.info_outline,
              );
            }
            return Column(
              children: [
                for (final formation in formations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const IconBox(Icons.school_outlined),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(formation.category, style: T.caption),
                              ),
                              StatusBadge(
                                formation.status == 'publiee'
                                    ? 'Publiée'
                                    : 'Brouillon',
                                formation.status == 'publiee'
                                    ? Kind.published
                                    : Kind.draft,
                              ),
                            ],
                          ),
                          gap12,
                          Text(formation.title, style: T.h3),
                          if (formation.description.isNotEmpty) ...[
                            gap8,
                            Text(formation.description, style: T.bodySm),
                          ],
                          const Divider(height: 24, color: C.divider),
                          Row(
                            children: [
                              Tag(formation.level),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.schedule,
                                size: 14,
                                color: C.meta,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${formation.durationHours} h',
                                style: T.caption,
                              ),
                              const Spacer(),
                              Text('#${formation.id}', style: T.caption),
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
}
