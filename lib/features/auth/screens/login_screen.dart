import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gestparc/features/auth/providers/auth_provider.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/features/auth/screens/scanner_carte_screen.dart';
import 'package:google_fonts/google_fonts.dart';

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
      if (_carte != null) {
        await authProvider.loginAvecCarte(_carte!, _passwordController.text);
      } else {
        await authProvider.login(
          _credentialController.text.trim(),
          _passwordController.text,
          role: 'user',
          remember: _rememberMe,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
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
    final details = [e['classe'], e['ecole']].whereType<String>().where((t) => t.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.badge_rounded, color: Color(0xFF16A34A)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${e['prenom'] ?? ''} ${e['nom'] ?? ''}'.trim(),
                    style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A))),
                if (details.isNotEmpty)
                  Text(details, style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF64748B))),
              ],
            ),
          ),
          TextButton(onPressed: _oublierCarte, child: const Text('Changer')),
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
                    decoration: InputDecoration(labelText: 'Adresse e-mail', errorText: erreur, border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  const Text("Pas d'adresse e-mail ? Demandez un nouveau mot de passe à votre établissement.", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogue).pop(), child: Text(message != null ? 'Fermer' : 'Annuler')),
            if (message == null)
              FilledButton(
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

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withOpacity(0.8),
                  theme.colorScheme.primary.withOpacity(0.6),
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60), // Space above logo
                    // Logo and Branding
                    // Emblème du logo GEST'PARC, détouré, sur un disque blanc pour rester lisible sur le dégradé
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 30,
                            offset: const Offset(0, 15),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/logo_embleme.png',
                        height: 100,
                        width: 100,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'GEST’PARC',
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      'Scolarité Connectée',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Login Form Container
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 40,
                            offset: const Offset(0, 20),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Connexion',
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _carte != null
                                  ? 'Carte reconnue. Saisissez votre mot de passe.'
                                  : 'Saisissez votre matricule et votre mot de passe.',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: const Color(0xFF64748B),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),

                            if (_errorMessage != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 24),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                                ),
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ),

                            if (_carte != null)
                              _carteReconnue()
                            else ...[
                              TextFormField(
                                controller: _credentialController,
                                textCapitalization: TextCapitalization.characters,
                                style: const TextStyle(color: Color(0xFF0F172A)),
                                decoration: InputDecoration(
                                  labelText: 'Numéro Matricule',
                                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                                  prefixIcon: const Icon(Icons.badge_rounded, color: Color(0xFF64748B)),
                                  hintText: 'EX: PAR-2024-001',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                validator: (value) => 
                                  value == null || value.isEmpty ? 'Matricule requis' : null,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: isLoading || _identification ? null : _scannerCarte,
                                icon: _identification
                                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(Icons.qr_code_scanner_rounded),
                                label: const Text('Élève : scanner ma carte scolaire'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),

                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(color: Color(0xFF0F172A)),
                              decoration: InputDecoration(
                                labelText: 'Mot de passe',
                                labelStyle: const TextStyle(color: Color(0xFF64748B)),
                                prefixIcon: const Icon(Icons.lock_rounded, color: Color(0xFF64748B)),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword ? 'Afficher' : 'Masquer',
                                  icon: Icon(
                                    _obscurePassword ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                    color: const Color(0xFF64748B),
                                  ),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                                helperText: 'Première connexion ? Demandez votre mot de passe à l\'établissement.',
                                helperMaxLines: 2,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              validator: (value) =>
                                value == null || value.isEmpty ? 'Mot de passe requis' : null,
                              onFieldSubmitted: (_) => _handleLogin(),
                            ),
                            const SizedBox(height: 16),

                            if (_carte == null) Row(
                              children: [
                                Checkbox(
                                  value: _rememberMe,
                                  onChanged: (val) => setState(() => _rememberMe = val!),
                                  activeColor: theme.colorScheme.primary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                ),
                                Flexible(
                                  child: Text(
                                    'Se souvenir de moi',
                                    style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF64748B)),
                                  ),
                                ),
                              ],
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _motDePasseOublie,
                                child: Text('Mot de passe oublié ?', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(height: 32),

                            ElevatedButton(
                              onPressed: isLoading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 20),
                                backgroundColor: theme.colorScheme.primary,
                                foregroundColor: Colors.white,
                                elevation: 8,
                                shadowColor: theme.colorScheme.primary.withOpacity(0.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: isLoading
                                ? const SizedBox(
                                    height: 20, 
                                    width: 20, 
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
                                  )
                                : Text(
                                    'SE CONNECTER',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    Text(
                      '© 2026 GEST\'PARC. Tous droits réservés.',
                      style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
