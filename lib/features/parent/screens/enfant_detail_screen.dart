import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/parent/providers/parent_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:gestparc/shared/widgets/tableau_de_bord.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Fiche d'un enfant pour le parent : identité, chiffres clés et tableau de bord de sa scolarité.
class EnfantDetailScreen extends StatelessWidget {
  final int? enfantId;
  const EnfantDetailScreen({super.key, this.enfantId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ParentProvider>();
    final theme = Theme.of(context);
    final enfant = provider.selectedEnfant ?? provider.enfants.cast<dynamic>().firstWhere((e) => e['id'] == enfantId, orElse: () => null);

    if (enfant == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Enfant')),
        body: const Padding(padding: EdgeInsets.all(16), child: Carte(child: Vide(Icons.person_search_outlined, 'Enfant introuvable', detail: "Revenez à l'accueil et choisissez-le à nouveau."))),
      );
    }

    final id = enfant['id'];
    final s = enfant['stats'] ?? const {};
    final nom = '${enfant['nom_complet'] ?? '${enfant['prenom']} ${enfant['nom']}'}';
    final classe = enfant['classe_actuelle']?['nom_complet'] ?? enfant['inscription_active']?['classe']?['nom_complet'];
    final moyenne = nombre(s['moyenne_generale'] ?? s['moyenne']);
    final aJustifier = (s['absences_non_justifiees'] as num?)?.toInt() ?? 0;
    final bulletin = s['dernier_bulletin'];
    final base = '/parent/enfant/$id';

    return Scaffold(
      appBar: AppBar(title: Text('${enfant['prenom'] ?? 'Enfant'}'), actions: const [BoutonNotifications()]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Carte(
            child: Row(children: [
              Avatar(photo: '${enfant['photo'] ?? ''}', nom: nom, rayon: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nom, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    Etiquette(classe != null ? '$classe' : 'Non inscrit', classe != null ? null : gris),
                    if (enfant['matricule'] != null) Etiquette('${enfant['matricule']}', gris),
                  ]),
                ]),
              ),
            ]),
          ),
          Grille([
            CarteChiffre(accent: true, libelle: "Moyenne de l'année", valeur: moyenne > 0 ? '${note(moyenne)} / 20' : '—', aide: moyenne > 0 ? null : 'Pas encore de note', onTap: () => context.push('$base/notes')),
            CarteChiffre(
              libelle: 'Dernier bulletin',
              valeur: bulletin?['moyenne'] != null ? '${note(bulletin['moyenne'])} / 20' : '—',
              aide: bulletin != null ? [bulletin['periode'], if (bulletin['rang'] != null) '${bulletin['rang'] == 1 ? '1er' : '${bulletin['rang']}e'}'].whereType<Object>().join(' · ') : 'Aucun bulletin',
              onTap: () => context.push('$base/bulletins'),
            ),
          ]),
          const Titre('Tableau de bord'),
          TableauDeBord(base: base, parent: true, aJustifier: aJustifier),
        ],
      ),
    );
  }
}
