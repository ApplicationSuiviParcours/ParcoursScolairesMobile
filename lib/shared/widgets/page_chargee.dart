import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';

const vert = Color(0xFF059669), rouge = Color(0xFFDC2626), orange = Color(0xFFD97706), bleu = Color(0xFF3B82F6);

void annoncer(ScaffoldMessengerState messages, String texte, {bool erreur = false}) => messages
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(texte), backgroundColor: erreur ? rouge : vert, behavior: SnackBarBehavior.floating));

Future<bool> confirmer(BuildContext context, String titre, String texte, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text(titre), content: Text(texte), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: rouge), onPressed: () => Navigator.pop(c, true), child: Text(action)),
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
        title: Text(widget.titre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: [if (widget.menu != null) widget.menu!],
      ),
      floatingActionButton: donnees == null ? null : widget.bouton?.call(context, donnees, _charger),
      body: donnees == null
          ? (_erreur == null ? const Center(child: CircularProgressIndicator()) : _Echec(message: _erreur!, reessayer: _charger))
          : RefreshIndicator(
              onRefresh: _charger,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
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
            const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: reessayer, icon: const Icon(Icons.refresh_rounded), label: const Text('Réessayer')),
          ]),
        ),
      );
}

class Carte extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? bord;
  const Carte({super.key, required this.child, this.onTap, this.bord});

  @override
  Widget build(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: sombre ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: bord ?? (sombre ? Colors.white10 : const Color(0xFFE2E8F0)))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(16), child: child)),
      ),
    );
  }
}

class Titre extends StatelessWidget {
  final String texte;
  const Titre(this.texte, {super.key});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 10), child: Text(texte, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700)));
}

class Vide extends StatelessWidget {
  final IconData icone;
  final String texte;
  const Vide(this.icone, this.texte, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(children: [
          Icon(icone, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(texte, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        ]),
      );
}

class Etiquette extends StatelessWidget {
  final String texte;
  final Color couleur;
  const Etiquette(this.texte, this.couleur, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: couleur.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(texte, style: TextStyle(color: couleur, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}

class Avis extends StatelessWidget {
  final String texte;
  final Color couleur;
  const Avis(this.texte, {super.key, this.couleur = orange});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: couleur.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: couleur.withValues(alpha: 0.35))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, color: couleur, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface))),
        ]),
      );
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
    final icone = _enCours ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(widget.icone, size: 20);

    return widget.discret
        ? TextButton.icon(onPressed: action, icon: icone, label: Text(widget.texte))
        : FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: action,
            icon: icone,
            label: Text(widget.texte));
  }
}
