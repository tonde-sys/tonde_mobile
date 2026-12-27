import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/organizations/domain/entities/organization.dart';
import 'package:tonde/features/organizations/presentation/organization_type_style.dart';

/// Logo carré arrondi d'une institution (ou de sa branche).
///
/// Charge `logo_url` quand il est valide ; sinon (ou en cas d'erreur réseau)
/// affiche un monogramme sur fond teinté, avec l'icône du secteur en dernier
/// recours. Aucune image vide ni erreur de décodage ne casse la carte.
class OrganizationLogo extends StatelessWidget {
  const OrganizationLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.type = OrganizationType.other,
    this.size = 48,
  });

  final String name;
  final String? logoUrl;
  final OrganizationType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = logoUrl?.trim() ?? '';
    final uri = url.isEmpty ? null : Uri.tryParse(url);
    final radius = BorderRadius.circular(TondeRadius.md);

    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.network(
          uri.toString(),
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => _fallback(context),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return _fallback(context);
          },
        ),
      );
    }
    return _fallback(context);
  }

  Widget _fallback(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initials = _initialsOf(name);
    return Container(
      key: const ValueKey('org-logo-fallback'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(TondeRadius.md),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.14)),
      ),
      alignment: Alignment.center,
      child: initials.isNotEmpty
          ? Text(
              initials,
              maxLines: 1,
              style: TextStyle(
                color: scheme.primary,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            )
          : Icon(type.icon, color: scheme.primary, size: size * 0.5),
    );
  }
}

String _initialsOf(String rawName) {
  const stopWords = {
    'de',
    'du',
    'des',
    'la',
    'le',
    'les',
    'of',
    'the',
    'and',
    'et',
  };
  final words = rawName
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !stopWords.contains(w.toLowerCase()))
      .toList();
  if (words.isEmpty) return '';
  if (words.length == 1) {
    final w = words.first;
    return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
  }
  return '${words[0][0]}${words[1][0]}'.toUpperCase();
}
