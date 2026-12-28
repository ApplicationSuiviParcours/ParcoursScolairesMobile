import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/parent/providers/parent_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Fiche d'un enfant pour le parent : chiffres clés, accès à chaque rubrique, dernières notes.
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
    final notes = (s['dernieres_notes'] as List?) ?? const [];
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
              libelle: 'Absences',
              valeur: '${s['total_absences'] ?? 0}',
              aide: aJustifier > 0 ? '$aJustifier à justifier' : 'Toutes justifiées',
              ton: aJustifier > 0 ? orange : vert,
              onTap: () => context.push('$base/absences'),
            ),
            CarteChiffre(
              libelle: 'Dernier bulletin',
              valeur: bulletin?['moyenne'] != null ? '${note(bulletin['moyenne'])} / 20' : '—',
              aide: bulletin != null ? [bulletin['periode'], if (bulletin['rang'] != null) '${bulletin['rang'] == 1 ? '1er' : '${bulletin['rang']}e'}'].whereType<Object>().join(' · ') : 'Aucun bulletin',
              onTap: () => context.push('$base/bulletins'),
            ),
            CarteChiffre(libelle: 'Notes reçues', valeur: '${s['total_notes'] ?? 0}', onTap: () => context.push('$base/notes')),
          ]),
          const Titre('Suivre sa scolarité'),
          Groupe([
            Raccourci(icone: Icons.assignment_outlined, titre: 'Notes', detail: 'Toutes les évaluations, par matière', onTap: () => context.push('$base/notes')),
            Raccourci(icone: Icons.event_busy_outlined, titre: 'Absences', detail: 'Les justifier depuis le téléphone', onTap: () => context.push('$base/absences')),
            Raccourci(icone: Icons.description_outlined, titre: 'Bulletins', detail: 'À consulter ou télécharger en PDF', onTap: () => context.push('$base/bulletins')),
            Raccourci(icone: Icons.timeline_rounded, titre: 'Parcours', detail: 'Année par année, certificats', onTap: () => context.push('$base/parcours')),
            Raccourci(icone: Icons.calendar_month_outlined, titre: 'Emploi du temps', detail: 'Les cours de la semaine', onTap: () => context.push('$base/emploi')),
            Raccourci(icone: Icons.menu_book_outlined, titre: 'Cours', detail: 'Documents déposés par les enseignants', onTap: () => context.push('$base/cours')),
            Raccourci(icone: Icons.payments_outlined, titre: 'Frais et paiements', detail: 'Ce qui est payé, ce qui reste, les reçus', onTap: () => context.push('$base/paiements')),
          ]),
          if (notes.isNotEmpty) ...[
            Titre('Dernières notes', action: TextButton(onPressed: () => context.push('$base/notes'), child: const Text('Tout voir'))),
            Groupe([
              for (final n in notes.take(4))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${n['evaluation']?['matiere']?['nom'] ?? ''}', style: theme.textTheme.titleSmall),
                        Text('${n['evaluation']?['nom'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Text('${note(n['note'])} / ${note(n['bareme'] ?? 20)}', style: theme.textTheme.titleSmall),
                  ]),
                ),
            ]),
          ],
        ],
      ),
    );
  }
}
