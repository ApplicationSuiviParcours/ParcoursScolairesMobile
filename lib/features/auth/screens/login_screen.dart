import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/core/config/application.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/auth/screens/scanner_carte_screen.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _credentialController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  String? _errorMessage;

  /// Date de naissance choisie par l'élève (sans la carte).
  DateTime? _naissance;

  bool get _parent => Application.actuelle == Application.parent;

  /// Lien lu sur la carte scolaire, et l'élève à qui elle appartient.
  String? _carte;
  Map<String, dynamic>? _eleveCarte;
  bool _identification = false;

  @override
  void initState() {
    super.initState();
    final savedMatricule = context.read<AuthProvider>().savedMatricule;
    if (savedMatricule != null) {
      _credentialController.text = savedMatricule;
      _rememberMe = true;
    }
  }

  @override
  void dispose() {
    _credentialController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _errorMessage = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      if (_parent) {
        await authProvider.connexionParent(_credentialController.text.trim(), _passwordController.text, remember: _rememberMe);
      } else {
        await authProvider.connexionEleve(_credentialController.text.trim(), dateApi(_naissance!), remember: _rememberMe);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  /// La carte reconnue : l'élève confirme que c'est bien la sienne, et entre.
  Future<void> _entrerAvecCarte() async {
    setState(() => _errorMessage = null);
    try {
      await context.read<AuthProvider>().connexionCarte(_carte!);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _choisirNaissance() async {
    final maintenant = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _naissance ?? DateTime(maintenant.year - 12),
      firstDate: DateTime(maintenant.year - 40),
      lastDate: maintenant,
      initialEntryMode: DatePickerEntryMode.input,
      helpText: 'Date de naissance',
      fieldHintText: 'jj/mm/aaaa',
    );
    if (date != null) setState(() => _naissance = date);
  }

  /// Ouvre l'appareil photo, lit la carte, puis affiche à qui elle appartient.
  Future<void> _scannerCarte() async {
    final lien = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const ScannerCarteScreen()));
    if (lien == null || !mounted) return;

    setState(() { _identification = true; _errorMessage = null; });
    try {
      final reponse = await context.read<AuthProvider>().identifierCarte(lien);
      if (!mounted) return;
      setState(() {
        _carte = lien;
        _eleveCarte = Map<String, dynamic>.from(reponse['eleve'] as Map)..['ecole'] = reponse['ecole'];
      });
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _identification = false);
    }
  }

  void _oublierCarte() => setState(() { _carte = null; _eleveCarte = null; _errorMessage = null; });

  Widget _carteReconnue() {
    final e = _eleveCarte!;
    final theme = Theme.of(context);
    final details = [e['classe'], e['ecole']].whereType<String>().where((t) => t.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(12), border: Border.all(color: theme.colorScheme.outlineVariant)),
      child: Row(
        children: [
          const PastilleIcone(Icons.badge_outlined, couleur: vert, taille: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${e['prenom'] ?? ''} ${e['nom'] ?? ''}'.trim(), style: theme.textTheme.titleSmall),
                if (details.isNotEmpty) Text(details, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          TextButton(onPressed: _oublierCarte, child: const Text('Ce n’est pas moi')),
        ],
      ),
    );
  }

  /// Envoie le lien de réinitialisation à l'adresse e-mail du compte.
  Future<void> _motDePasseOublie() async {
    final email = TextEditingController();
    final api = context.read<Api>();
    String? message;
    String? erreur;
    var envoi = false;

    await showDialog<void>(
      context: context,
      builder: (dialogue) => StatefulBuilder(
        builder: (dialogue, majEtat) => AlertDialog(
          title: const Text('Mot de passe oublié'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message != null)
                  Text(message!)
                else ...[
                  const Text("Indiquez l'adresse e-mail de votre compte : vous recevrez un lien pour choisir un nouveau mot de passe."),
                  const SizedBox(height: 12),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: InputDecoration(labelText: 'Adresse e-mail', errorText: erreur),
                  ),
                  const SizedBox(height: 12),
                  Text("Pas d'adresse e-mail ? Demandez un nouveau mot de passe à votre établissement.", style: Theme.of(dialogue).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogue).pop(), child: Text(message != null ? 'Fermer' : 'Annuler')),
            if (message == null)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
                onPressed: envoi
                    ? null
                    : () async {
                        majEtat(() { envoi = true; erreur = null; });
                        try {
                          final r = await api.post('mot-de-passe-oublie', {'email': email.text.trim()});
                          majEtat(() => message = r['message'] as String? ?? 'Demande envoyée.');
                        } on ApiException catch (e) {
                          majEtat(() => erreur = e.message);
                        } finally {
                          majEtat(() => envoi = false);
                        }
                      },
                child: const Text('Envoyer'),
              ),
          ],
        ),
      ),
    );
    email.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authStatus = context.watch<AuthProvider>().status;
    final isLoading = authStatus == AuthState.authenticating;
    final theme = Theme.of(context);
    final app = Application.actuelle;

    final souvenir = InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _rememberMe = !_rememberMe),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Checkbox(value: _rememberMe, onChanged: (val) => setState(() => _rememberMe = val!)),
        Flexible(child: Text('Se souvenir de moi', style: theme.textTheme.bodyMedium)),
        const SizedBox(width: 8),
      ]),
    );

    final boutonConnexion = FilledButton(
      onPressed: isLoading ? null : _handleLogin,
      style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
      child: isLoading
          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Text('Se connecter'),
    );

    final formulaire = _parent
        ? <Widget>[
            Text('Votre numéro de téléphone, celui donné à l’école, et votre mot de passe.', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            if (_errorMessage != null) Avis(_errorMessage!, couleur: rouge, icone: Icons.error_outline_rounded),
            TextFormField(
              controller: _credentialController,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              decoration: const InputDecoration(labelText: 'Numéro de téléphone', prefixIcon: Icon(Icons.phone_outlined)),
              validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 8 ? 'Numéro de téléphone requis' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Mot de passe',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Afficher' : 'Masquer',
                  icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
                helperText: "Première connexion ? Le mot de passe vous est donné par l'école.",
                helperMaxLines: 2,
              ),
              validator: (value) => value == null || value.isEmpty ? 'Mot de passe requis' : null,
              onFieldSubmitted: (_) => _handleLogin(),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [souvenir, TextButton(onPressed: _motDePasseOublie, child: const Text('Mot de passe oublié ?'))],
            ),
            const SizedBox(height: 12),
            boutonConnexion,
          ]
        : <Widget>[
            if (_errorMessage != null) ...[const SizedBox(height: 8), Avis(_errorMessage!, couleur: rouge, icone: Icons.error_outline_rounded)],
            if (_carte != null) ...[
              const SizedBox(height: 8),
              _carteReconnue(),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: isLoading ? null : _entrerAvecCarte,
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                icon: isLoading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.login_rounded, size: 20),
                label: const Text("C'est moi : entrer"),
              ),
            ] else ...[
              Text('Scanne le QR code de ta carte scolaire.', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: isLoading || _identification ? null : _scannerCarte,
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                icon: _identification
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.qr_code_scanner_rounded, size: 22),
                label: const Text('Scanner ma carte'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Row(children: [
                  const Expanded(child: Divider()),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('ou, sans la carte', style: theme.textTheme.bodySmall)),
                  const Expanded(child: Divider()),
                ]),
              ),
              TextFormField(
                controller: _credentialController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Matricule', prefixIcon: Icon(Icons.badge_outlined)),
                validator: (value) => value == null || value.trim().isEmpty ? 'Matricule requis' : null,
              ),
              const SizedBox(height: 16),
              FormField<DateTime>(
                validator: (_) => _naissance == null ? 'Date de naissance requise' : null,
                builder: (champ) => InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () async {
                    await _choisirNaissance();
                    champ.didChange(_naissance);
                  },
                  child: InputDecorator(
                    isEmpty: _naissance == null,
                    decoration: InputDecoration(labelText: 'Date de naissance', prefixIcon: const Icon(Icons.cake_outlined), errorText: champ.errorText),
                    child: Text(_naissance == null ? '' : dateCourte(dateApi(_naissance!)), style: theme.textTheme.bodyLarge),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: souvenir),
              const SizedBox(height: 12),
              boutonConnexion,
            ],
          ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  // Emblème et nom de l'application
                  Image.asset('assets/images/logo_embleme.png', height: 72, width: 72, fit: BoxFit.contain),
                  const SizedBox(height: 12),
                  Text(app.nom, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 0.5)),
                  Text(app.devise, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 28),
                  Carte(
                    marge: EdgeInsets.zero,
                    interieur: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Connexion', style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 4),
                          ...formulaire,
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('© ${DateTime.now().year} GEST’PARC', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
