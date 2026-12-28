import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:gestparc/core/utils/image_utils.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/features/etablissement/etablissement_provider.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Photo d'une personne (adresse, image intégrée ou rien) ; à défaut, ses initiales sur la couleur de l'école.
class Avatar extends StatelessWidget {
  final String? photo;
  final String nom;
  final double rayon;
  const Avatar({super.key, this.photo, required this.nom, this.rayon = 20});

  /// Photo de l'utilisateur connecté.
  factory Avatar.utilisateur(Map<String, dynamic>? user, {double rayon = 20}) =>
      Avatar(photo: '${user?['photo_url'] ?? user?['photo'] ?? ''}', nom: '${user?['profile']?['nom_complet'] ?? user?['name'] ?? ''}', rayon: rayon);

  static String initiales(String nom) {
    final mots = nom.trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
    if (mots.isEmpty) return '?';
    return (mots.length > 1 ? mots[0][0] + mots[1][0] : mots[0].substring(0, mots[0].length > 1 ? 2 : 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taille = rayon * 2;
    final repli = Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      color: theme.colorScheme.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.2 : 0.12),
      child: Text(initiales(nom), style: TextStyle(color: theme.colorScheme.primary, fontSize: rayon * 0.75, fontWeight: FontWeight.w600)),
    );

    Widget image = repli;
    final p = photo ?? '';
    // L'avatar dessiné par le serveur (/avatar/…) ne montre que des initiales : on les dessine ici, sans réseau.
    if (p.startsWith('data:image') || (p.length > 500 && !p.startsWith('http'))) {
      try {
        image = Image.memory(base64Decode((p.contains(',') ? p.split(',').last : p).replaceAll(RegExp(r'\s+'), '')),
            width: taille, height: taille, fit: BoxFit.cover, errorBuilder: (_, __, ___) => repli);
      } catch (_) {}
    } else if (p.isNotEmpty && !p.contains('/avatar/')) {
      image = Image.network(ImageUtils.getAbsoluteUrl(p), width: taille, height: taille, fit: BoxFit.cover, errorBuilder: (_, __, ___) => repli);
    }

    return ClipOval(child: SizedBox(width: taille, height: taille, child: image));
  }
}

/// Cloche des notifications, avec le nombre de non lues.
class BoutonNotifications extends StatelessWidget {
  const BoutonNotifications({super.key});

  @override
  Widget build(BuildContext context) {
    final nombre = context.watch<NotificationProvider>().unreadCount;

    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: nombre > 0,
        label: Text(nombre > 9 ? '9+' : '$nombre'),
        backgroundColor: const Color(0xFFDC2626),
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}

/// Photo de l'utilisateur, qui ouvre « Mon compte ».
class BoutonProfil extends StatelessWidget {
  const BoutonProfil({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, right: 12),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push('/profile'),
          child: Avatar.utilisateur(context.watch<AuthProvider>().user, rayon: 17),
        ),
      );
}

/// Haut des écrans d'accueil : nom de l'école, salutation, phrase d'aide.
class Salutation extends StatelessWidget {
  final String prenom;
  final String texte;
  const Salutation({super.key, required this.prenom, required this.texte});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ecole = context.watch<EtablissementProvider>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (ecole.nom != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              if (ecole.logo != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.memory(ecole.logo!, width: 22, height: 22, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox())),
                ),
              Expanded(child: Text(ecole.nom!, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelMedium?.copyWith(fontSize: 13))),
            ]),
          ),
        Text('Bonjour, $prenom', style: theme.textTheme.headlineLarge?.copyWith(fontSize: 26)),
        const SizedBox(height: 4),
        Text(texte, style: theme.textTheme.bodyMedium),
      ]),
    );
  }
}
