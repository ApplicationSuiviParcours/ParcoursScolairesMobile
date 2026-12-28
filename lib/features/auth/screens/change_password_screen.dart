import 'package:flutter/material.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:provider/provider.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';

/// Affiché après connexion tant que le mot de passe est provisoire.
class ChangePasswordScreen extends StatefulWidget {
  /// Vrai quand le parent change son mot de passe de lui-même, depuis « Mon compte ».
  final bool volontaire;
  const ChangePasswordScreen({super.key, this.volontaire = false});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      // Mot de passe provisoire : le routeur redirige vers l'accueil dès qu'il est changé.
      await context.read<AuthProvider>().changePassword(_current.text, _password.text);
      if (widget.volontaire && mounted) {
        annoncer(ScaffoldMessenger.of(context), 'Mot de passe changé.');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String? Function(String?) validator,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: true,
        decoration: InputDecoration(labelText: label),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau mot de passe'),
        automaticallyImplyLeading: widget.volontaire,
        actions: [
          if (!widget.volontaire)
          TextButton(
            onPressed: () => context.read<AuthProvider>().logout(),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Carte(
            interieur: const EdgeInsets.all(20),
            child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Avis(
                  widget.volontaire
                      ? 'Choisissez un nouveau mot de passe, d’au moins 8 caractères.'
                      : 'Votre mot de passe est provisoire. Choisissez le vôtre (au moins 8 caractères) pour accéder à votre espace.',
                  icone: Icons.lock_outline_rounded,
                  couleur: widget.volontaire ? gris : orange,
                ),
                const SizedBox(height: 8),
                if (_errorMessage != null) Avis(_errorMessage!, couleur: rouge, icone: Icons.error_outline_rounded),
                _field(
                  _current,
                  widget.volontaire ? 'Mot de passe actuel' : 'Mot de passe provisoire',
                  (v) => v == null || v.isEmpty ? 'Champ requis' : null,
                ),
                _field(
                  _password,
                  'Nouveau mot de passe',
                  (v) => v == null || v.length < 8 ? 'Au moins 8 caractères' : null,
                ),
                _field(
                  _confirmation,
                  'Confirmer le nouveau mot de passe',
                  (v) => v != _password.text ? 'Les deux mots de passe ne correspondent pas' : null,
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                  child: Text(_isSaving ? 'Enregistrement…' : 'Enregistrer'),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }
}
