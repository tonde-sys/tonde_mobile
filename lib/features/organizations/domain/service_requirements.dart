/// Transforme le texte libre `requirements` d'un service en liste de pièces à
/// apporter, prête pour une checklist interactive.
///
/// Le backend stocke aujourd'hui une chaîne de 1000 caractères maximum : un admin
/// peut saisir une liste par lignes, séparée par des points-virgules, ou avec
/// des puces (`•`, `-`, `*`, `1.`). Sans découpage propre, le client voyait un
/// bloc de texte dense difficile à vérifier avant son déplacement.
///
/// Renvoie une liste ordonnée sans doublons (comparaison insensible à la casse)
/// et sans lignes vides. Vide si [raw] est null ou vide.
List<String> parseRequiredDocuments(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return const <String>[];
  }
  final seen = <String>{};
  final result = <String>[];
  final segments = raw.split(RegExp(r'[\n;•\u2022]+'));
  for (final segment in segments) {
    var item = segment.trim();
    if (item.isEmpty) continue;
    item = item
        .replaceFirst(RegExp(r'^[-*–—]\s*'), '')
        .replaceFirst(RegExp(r'^\d{1,2}[.)]\s*'), '')
        .trim();
    if (item.isEmpty) continue;
    final key = item.toLowerCase();
    if (seen.add(key)) {
      result.add(item);
    }
  }
  return List<String>.unmodifiable(result);
}
