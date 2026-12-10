import 'dart:convert';

import 'package:tonde/l10n/generated/app_localizations.dart';

/// Jeton de réinitialisation tiré de ce que l'utilisateur a collé.
///
/// L'e-mail du serveur contient un LIEN (`…/reset-password?token=…`), pas un
/// code à recopier. Sur téléphone, le plus simple est de copier ce lien et de
/// le coller dans l'application : on accepte donc le lien entier comme le
/// jeton seul, espaces et retours à la ligne compris.
///
/// Le serveur produit `secrets.token_urlsafe(32)` (43 caractères
/// `[A-Za-z0-9_-]`) et refuse tout jeton de moins de 20 caractères : en deçà,
/// inutile de faire un aller-retour réseau pour un refus certain.
String? extractResetToken(String? input) {
  final text = input?.trim() ?? '';
  if (text.isEmpty) {
    return null;
  }
  var candidate = text;
  final match = RegExp(r'[?&#]token=([^&#\s]+)').firstMatch(text);
  if (match != null) {
    try {
      candidate = Uri.decodeQueryComponent(match.group(1)!);
    } on FormatException {
      return null;
    }
  }
  return RegExp(r'^[A-Za-z0-9_\-]{20,256}$').hasMatch(candidate)
      ? candidate
      : null;
}

/// Contraintes du serveur sur un nouveau mot de passe : 8 caractères au
/// moins, 72 octets au plus (limite de bcrypt — au-delà, les octets en trop
/// seraient ignorés en silence, et le serveur refuse donc).
String? validateNewPassword(AppLocalizations l10n, String? value) {
  final text = value ?? '';
  if (text.isEmpty) {
    return l10n.fieldRequired;
  }
  if (text.length < 8) {
    return l10n.passwordTooShort;
  }
  if (utf8.encode(text).length > 72) {
    return l10n.passwordTooLong;
  }
  return null;
}
