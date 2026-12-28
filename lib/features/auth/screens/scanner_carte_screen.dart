import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Lit le QR code au dos de la carte scolaire et renvoie son lien.
/// La carte ne connecte pas seule : le mot de passe est ensuite demandé.
class ScannerCarteScreen extends StatefulWidget {
  const ScannerCarteScreen({super.key});

  @override
  State<ScannerCarteScreen> createState() => _ScannerCarteScreenState();
}

class _ScannerCarteScreenState extends State<ScannerCarteScreen> {
  final _controleur = MobileScannerController(formats: const [BarcodeFormat.qrCode], detectionSpeed: DetectionSpeed.noDuplicates);
  bool _lu = false;
  String? _avertissement;

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _detecte(BarcodeCapture capture) {
    if (_lu) return;
    for (final code in capture.barcodes) {
      final lien = code.rawValue ?? '';
      if (RegExp(r'/carte/\d+/\d+/[0-9a-f]{16}').hasMatch(lien)) {
        _lu = true;
        Navigator.of(context).pop(lien);
        return;
      }
    }
    setState(() => _avertissement = "Ce QR code n'est pas celui d'une carte scolaire GEST'PARC.");
  }

  @override
  Widget build(BuildContext context) {
    final cadre = MediaQuery.sizeOf(context).width * 0.68;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scanner ma carte'),
        actions: [
          IconButton(
            tooltip: 'Lampe',
            icon: const Icon(Icons.flashlight_on_rounded),
            onPressed: () => _controleur.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controleur,
            onDetect: _detecte,
            errorBuilder: (context, erreur) => _Erreur(
              erreur.errorCode == MobileScannerErrorCode.permissionDenied
                  ? "GEST'PARC n'a pas accès à l'appareil photo. Autorisez-le dans les réglages du téléphone, ou connectez-vous avec votre matricule."
                  : "L'appareil photo n'a pas pu démarrer. Connectez-vous avec votre matricule.",
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: cadre,
                height: cadre,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Column(
              children: [
                if (_avertissement != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(color: Colors.red.shade700, borderRadius: BorderRadius.circular(12)),
                    child: Text(_avertissement!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                  ),
                Text(
                  'Placez le QR code au dos de votre carte scolaire dans le cadre.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Erreur extends StatelessWidget {
  final String message;
  const _Erreur(this.message);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_rounded, color: Colors.white70, size: 48),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15)),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
