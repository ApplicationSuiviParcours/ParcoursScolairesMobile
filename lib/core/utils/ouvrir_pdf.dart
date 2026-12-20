import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gestparc/core/network/api.dart';
import 'package:gestparc/shared/widgets/page_chargee.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

/// Télécharge un PDF du serveur puis l'ouvre dans le lecteur du téléphone.
Future<void> ouvrirPdf(BuildContext context, String chemin, String nom) async {
  final api = context.read<Api>();
  final messages = ScaffoldMessenger.of(context);

  try {
    final octets = await api.fichier(chemin);
    final dossier = Directory('${(await getTemporaryDirectory()).path}/documents');
    await dossier.create(recursive: true);
    final propre = nom.replaceAll(RegExp(r'[^\w\-. ]+', unicode: true), '_').replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '');
    final fichier = File('${dossier.path}/$propre.pdf');
    await fichier.writeAsBytes(octets, flush: true);
    final resultat = await OpenFilex.open(fichier.path, type: 'application/pdf');

    if (resultat.type != ResultType.done) {
      annoncer(messages, resultat.type == ResultType.noAppToOpen ? "Installez un lecteur de PDF pour ouvrir ce document." : "Le document n'a pas pu être ouvert.", erreur: true);
    }
  } on ApiException catch (e) {
    annoncer(messages, e.message, erreur: true);
  } catch (_) {
    annoncer(messages, "Le document n'a pas pu être enregistré sur le téléphone.", erreur: true);
  }
}
