/// Mise en forme des montants, dates et tailles, à la française.
double nombre(Object? valeur) => valeur is num ? valeur.toDouble() : double.tryParse('${valeur ?? ''}') ?? 0;

String montant(Object? valeur, String monnaie) {
  final n = nombre(valeur).round();
  final chiffres = n.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '\u202f');
  return '${n < 0 ? '-' : ''}$chiffres $monnaie'.trim();
}

/// 12.0 → « 12 », 12.5 → « 12,5 »
String note(Object? valeur) {
  final n = nombre(valeur);
  return (n == n.roundToDouble() ? n.toInt().toString() : n.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '')).replaceFirst('.', ',');
}

String _deux(int n) => n.toString().padLeft(2, '0');

DateTime? lireDate(Object? valeur) => valeur == null ? null : DateTime.tryParse(valeur.toString())?.toLocal();

String dateCourte(Object? valeur) {
  final d = valeur is DateTime ? valeur : lireDate(valeur);
  return d == null ? '' : '${_deux(d.day)}/${_deux(d.month)}/${d.year}';
}

/// Format attendu par le serveur.
String dateApi(DateTime d) => '${d.year}-${_deux(d.month)}-${_deux(d.day)}';

String heureApi(int heure, int minute) => '${_deux(heure)}:${_deux(minute)}';

String taille(Object? octets) {
  final n = nombre(octets);
  return n >= 1048576 ? '${(n / 1048576).toStringAsFixed(1).replaceFirst('.', ',')} Mo' : '${(n / 1024).ceil()} Ko';
}
