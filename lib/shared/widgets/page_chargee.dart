import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/theme/app_theme.dart';

/// Couleurs d'état, celles des pastilles du site (vert payé, rouge en retard, orange à surveiller).
/// Pour une simple information, ne pas donner de couleur : la pastille prend celle de l'école.
const vert = Color(0xFF16A34A), rouge = Color(0xFFDC2626), orange = Color(0xFFD97706), gris = Gris.g500;

void annoncer(ScaffoldMessengerState messages, String texte, {bool erreur = false}) => messages
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Row(children: [
      Icon(erreur ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: erreur ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC), size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(texte)),
    ]),
  ));

Future<bool> confirmer(BuildContext context, String titre, String texte, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text(titre), content: Text(texte), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: rouge, minimumSize: const Size(64, 40)), onPressed: () => Navigator.pop(c, true), child: Text(action)),
      ]),
    ) ??
    false;

/// Page qui charge ses données, affiche l'erreur avec un bouton « Réessayer » et se rafraîchit en tirant.
class PageChargee extends StatefulWidget {
  final String titre;
  final Future<Map<String, dynamic>> Function() charger;
  final List<Widget> Function(BuildContext context, Map<String, dynamic> donnees, Future<void> Function() recharger) contenu;
  final Widget? Function(BuildContext context, Map<String, dynamic> donnees, Future<void> Function() recharger)? bouton;
  final Widget? menu;
  final Widget? tiroir;

  const PageChargee({super.key, required this.titre, required this.charger, required this.contenu, this.bouton, this.menu, this.tiroir});

  @override
  State<PageChargee> createState() => _PageChargeeState();
}

class _PageChargeeState extends State<PageChargee> {
  Map<String, dynamic>? _donnees;
  String? _erreur;
  int _appel = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final appel = ++_appel;
    if (_erreur != null) setState(() => _erreur = null);

    try {
      final donnees = await widget.charger();
      if (mounted && appel == _appel) setState(() => _donnees = donnees);
    } catch (e) {
      if (!mounted || appel != _appel) return;
      if (_donnees == null) {
        setState(() => _erreur = messageErreur(e));
      } else {
        annoncer(ScaffoldMessenger.of(context), messageErreur(e), erreur: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final donnees = _donnees;

    return Scaffold(
      drawer: widget.tiroir,
      appBar: AppBar(
        title: Text(widget.titre),
        actions: [if (widget.menu != null) widget.menu!],
      ),
      floatingActionButton: donnees == null ? null : widget.bouton?.call(context, donnees, _charger),
      body: donnees == null
          ? (_erreur == null ? const Center(child: CircularProgressIndicator()) : _Echec(message: _erreur!, reessayer: _charger))
          : RefreshIndicator(
              onRefresh: _charger,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: widget.contenu(context, donnees, _charger),
              ),
            ),
    );
  }
}

class _Echec extends StatelessWidget {
  final String message;
  final VoidCallback reessayer;
  const _Echec({required this.message, required this.reessayer});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const PastilleIcone(Icons.cloud_off_rounded, taille: 48),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 20),
            OutlinedButton.icon(onPressed: reessayer, icon: const Icon(Icons.refresh_rounded, size: 20), label: const Text('Réessayer')),
          ]),
        ),
      );
}

/// Carte blanche bordée, comme sur le site.
class Carte extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? bord;
  final EdgeInsetsGeometry marge;
  final EdgeInsetsGeometry interieur;
  const Carte({super.key, required this.child, this.onTap, this.bord, this.marge = const EdgeInsets.only(bottom: 12), this.interieur = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: marge,
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: bord ?? theme.colorScheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: interieur, child: child)),
      ),
    );
  }
}

/// Titre de section, avec un lien ou une action à droite.
class Titre extends StatelessWidget {
  final String texte;
  final String? sousTitre;
  final Widget? action;
  const Titre(this.texte, {super.key, this.sousTitre, this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(texte, style: theme.textTheme.titleLarge?.copyWith(fontSize: 17)),
            if (sousTitre != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sousTitre!, style: theme.textTheme.bodySmall)),
          ]),
        ),
        if (action != null) action!,
      ]),
    );
  }
}

/// Icône dans un carré arrondi teinté (couleur de l'école par défaut).
class PastilleIcone extends StatelessWidget {
  final IconData icone;
  final Color? couleur;
  final double taille;
  const PastilleIcone(this.icone, {super.key, this.couleur, this.taille = 40});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = couleur ?? theme.colorScheme.primary;
    final sombre = theme.brightness == Brightness.dark;

    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(color: c.withValues(alpha: sombre ? 0.16 : 0.1), borderRadius: BorderRadius.circular(taille * 0.3)),
      child: Icon(icone, color: c, size: taille * 0.5),
    );
  }
}

/// Message quand une liste est vide.
class Vide extends StatelessWidget {
  final IconData icone;
  final String texte;
  final String? detail;
  const Vide(this.icone, this.texte, {super.key, this.detail});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(children: [
        PastilleIcone(icone, couleur: theme.colorScheme.onSurfaceVariant, taille: 44),
        const SizedBox(height: 12),
        Text(texte, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
        if (detail != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(detail!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium)),
      ]),
    );
  }
}

/// Pastille d'état, comme sur le site. Sans couleur : celle de l'école.
class Etiquette extends StatelessWidget {
  final String texte;
  final Color? couleur;
  const Etiquette(this.texte, [this.couleur]) : super(key: null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sombre = theme.brightness == Brightness.dark;
    final c = couleur ?? theme.colorScheme.primary;
    final texteCouleur = sombre ? Color.lerp(c, Colors.white, 0.3)! : Color.lerp(c, Colors.black, 0.15)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: sombre ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withValues(alpha: sombre ? 0.25 : 0.25)),
      ),
      child: Text(texte, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: texteCouleur, fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }
}

/// Encadré d'information (orange par défaut : à lire avant d'agir).
class Avis extends StatelessWidget {
  final String texte;
  final Color couleur;
  final IconData icone;
  const Avis(this.texte, {super.key, this.couleur = orange, this.icone = Icons.info_outline_rounded});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sombre = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: sombre ? 0.1 : 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: couleur.withValues(alpha: 0.3)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, color: couleur, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(texte, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface, height: 1.4))),
      ]),
    );
  }
}

/// Carte de chiffre, comme sur le site : libellé, grand chiffre, petite aide. [accent] : fond à la couleur de l'école.
class CarteChiffre extends StatelessWidget {
  final String libelle;
  final String valeur;
  final String? aide;
  final IconData? icone;
  final bool accent;
  final Color? ton;
  final VoidCallback? onTap;
  const CarteChiffre({super.key, required this.libelle, required this.valeur, this.aide, this.icone, this.accent = false, this.ton, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bouton = theme.filledButtonTheme.style?.backgroundColor?.resolve({}) ?? theme.colorScheme.primary;
    final clair = accent ? Colors.white : null;

    return Material(
      color: accent ? null : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: accent ? BorderSide.none : BorderSide(color: theme.colorScheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: accent
            ? BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [bouton, Color.lerp(bouton, Colors.black, 0.35)!]))
            : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(
                  child: Text(libelle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: clair?.withValues(alpha: 0.9) ?? theme.colorScheme.onSurface.withValues(alpha: 0.8))),
                ),
                if (icone != null) Icon(icone, size: 18, color: clair?.withValues(alpha: 0.8) ?? theme.colorScheme.onSurfaceVariant),
              ]),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(valeur, style: theme.textTheme.headlineMedium?.copyWith(fontSize: 26, color: clair ?? theme.colorScheme.onSurface)),
              ),
              if (aide != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(aide!, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: clair?.withValues(alpha: 0.8) ?? ton ?? theme.colorScheme.onSurfaceVariant)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Cartes par deux, de même hauteur sur chaque rangée.
class Grille extends StatelessWidget {
  final List<Widget> enfants;
  final int colonnes;
  const Grille(this.enfants, {super.key, this.colonnes = 2});

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < enfants.length; i += colonnes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var j = i; j < i + colonnes; j++) ...[
                  if (j > i) const SizedBox(width: 10),
                  Expanded(child: j < enfants.length ? enfants[j] : const SizedBox()),
                ],
              ]),
            ),
          ),
      ]);
}

/// Raccourci vers un écran : icône teintée, titre, petite description, flèche.
class Raccourci extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String? detail;
  final VoidCallback onTap;
  final Widget? fin;
  const Raccourci({super.key, required this.icone, required this.titre, this.detail, required this.onTap, this.fin});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          PastilleIcone(icone, taille: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: theme.textTheme.titleSmall),
              if (detail != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(detail!, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)),
            ]),
          ),
          if (fin != null) ...[fin!, const SizedBox(width: 8)],
          Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
        ]),
      ),
    );
  }
}

/// Groupe de lignes dans une seule carte, séparées par un trait fin.
class Groupe extends StatelessWidget {
  final List<Widget> lignes;
  const Groupe(this.lignes, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: theme.colorScheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < lignes.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: theme.colorScheme.outlineVariant),
            lignes[i],
          ],
        ]),
      ),
    );
  }
}

/// Paire libellé / valeur sur une ligne.
class Info extends StatelessWidget {
  final String libelle;
  final String valeur;
  const Info(this.libelle, this.valeur, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(libelle, style: theme.textTheme.bodyMedium),
        const SizedBox(width: 16),
        Expanded(child: Text(valeur, textAlign: TextAlign.right, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w500))),
      ]),
    );
  }
}

/// Bouton qui se bloque pendant son action, pour éviter les doubles envois.
class BoutonAction extends StatefulWidget {
  final String texte;
  final IconData icone;
  final Future<void> Function()? action;
  final bool discret;
  const BoutonAction({super.key, required this.texte, required this.icone, required this.action, this.discret = false});

  @override
  State<BoutonAction> createState() => _BoutonActionState();
}

class _BoutonActionState extends State<BoutonAction> {
  bool _enCours = false;

  Future<void> _lancer() async {
    setState(() => _enCours = true);
    try {
      await widget.action!();
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = _enCours || widget.action == null ? null : _lancer;
    final icone = _enCours ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Icon(widget.icone, size: 20);

    return widget.discret
        ? TextButton.icon(onPressed: action, icon: icone, label: Text(widget.texte))
        : FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)), onPressed: action, icon: icone, label: Text(widget.texte));
  }
}
