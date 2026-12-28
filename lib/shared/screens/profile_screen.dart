import 'package:flutter/material.dart';
import 'package:gestparc/core/theme/theme_provider.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/etablissement/etablissement_provider.dart';
import 'package:gestparc/shared/widgets/accueil.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// « Mon compte » : identité, coordonnées, scolarité, mode sombre et déconnexion.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _roles = {'eleve': 'Élève', 'parent': 'Parent', 'enseignant': 'Enseignant'};

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final ecole = context.watch<EtablissementProvider>();
    final user = auth.user;
    final profil = (user?['profile'] as Map?) ?? const {};
    final role = auth.role ?? '';
    String texte(Object? v) => v == null || '$v'.trim().isEmpty || '$v' == 'null' ? 'Non renseigné' : '$v';

    return Scaffold(
      appBar: AppBar(title: const Text('Mon compte')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Carte(
            child: Row(children: [
              Avatar.utilisateur(user, rayon: 30),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${profil['nom_complet'] ?? user?['name'] ?? ''}', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Etiquette(_roles[role] ?? role),
                    if (ecole.nom != null) Etiquette(ecole.nom!, gris),
                  ]),
                ]),
              ),
            ]),
          ),
          const Titre('Coordonnées'),
          Groupe([
            Info('E-mail', texte(user?['email'] ?? profil['email'])),
            Info('Téléphone', texte(profil['telephone'])),
            Info('Adresse', texte(profil['adresse'])),
          ]),
          if (role == 'eleve' || profil['matricule'] != null) ...[
            const Titre('Scolarité'),
            Groupe([
              if (profil['matricule'] != null) Info('Matricule', texte(profil['matricule'])),
              if (role == 'eleve') Info('Classe', texte(profil['classe_actuelle']?['nom_complet'] ?? profil['classe_actuelle']?['nom'])),
              if (profil['date_naissance'] != null) Info('Date de naissance', dateCourte(profil['date_naissance'])),
            ]),
          ],
          if (role == 'parent') ...[
            const Titre('Sécurité'),
            Groupe([
              Raccourci(icone: Icons.lock_outline_rounded, titre: 'Changer mon mot de passe', onTap: () => context.push('/mot-de-passe')),
            ]),
          ],
          const Titre('Préférences'),
          Groupe([
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text('Mode sombre', style: theme.textTheme.titleSmall),
              subtitle: Text('Plus reposant le soir', style: theme.textTheme.bodySmall),
              value: themeProvider.isDarkMode,
              onChanged: (_) => themeProvider.toggleTheme(),
            ),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error, side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.4))),
            onPressed: () async {
              if (await confirmer(context, 'Se déconnecter ?', role == 'eleve' ? 'Pour revenir, il faudra scanner à nouveau ta carte.' : 'Vous devrez saisir à nouveau votre numéro et votre mot de passe.', 'Se déconnecter')) {
                auth.logout();
              }
            },
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}
