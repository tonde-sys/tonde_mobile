import 'package:flutter/material.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Présentation en quatre écrans, affichée au tout premier lancement.
///
/// Chaque écran a son illustration — le ticket numérique, le compte à
/// rebours, l'appel au guichet et le scan du ticket papier — avec le texte
/// qui l'explique. Aucune permission n'est demandée ici : la caméra ne sera
/// demandée qu'au moment du scan, les notifications après le premier ticket.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onFinished});

  /// Appelé par « Passer » et par « Commencer ».
  final VoidCallback onFinished;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();
  int _index = 0;

  static const int _pageCount = 4;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index >= _pageCount - 1) {
      widget.onFinished();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _back() {
    _controller.previousPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final slides = <_SlideData>[
      _SlideData(
        title: l10n.onboardingTitle1,
        body: l10n.onboardingBody1,
        image: 'assets/images/onboarding/1.png',
      ),
      _SlideData(
        title: l10n.onboardingTitle2,
        body: l10n.onboardingBody2,
        image: 'assets/images/onboarding/2.png',
      ),
      _SlideData(
        title: l10n.onboardingTitleCall,
        body: l10n.onboardingBodyCall,
        image: 'assets/images/onboarding/3.png',
      ),
      _SlideData(
        title: l10n.onboardingTitle3,
        body: l10n.onboardingBody3,
        image: 'assets/images/onboarding/4.png',
      ),
    ];

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerRight,
                child: AnimatedOpacity(
                  opacity: _index < _pageCount - 1 ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: IgnorePointer(
                    ignoring: _index >= _pageCount - 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextButton(
                        onPressed: widget.onFinished,
                        child: Text(l10n.onboardingSkip),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (value) => setState(() => _index = value),
                children: [
                  for (final slide in slides) _Slide(data: slide),
                ],
              ),
            ),
            _Pagination(index: _index, count: _pageCount),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: _index == _pageCount - 1
                  ? SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: widget.onFinished,
                        child: Text(l10n.onboardingStart),
                      ),
                    )
                  : Row(
                      children: [
                        if (_index > 0)
                          TextButton(
                            onPressed: _back,
                            child: Text(l10n.onboardingBack),
                          ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _next,
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: Text(l10n.onboardingNext),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.title,
    required this.body,
    required this.image,
  });

  final String title;
  final String body;
  final String image;
}

class _Slide extends StatelessWidget {
  const _Slide({required this.data});

  final _SlideData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration sur fond teinté : elle ressemble à un bloc de
          // marque sans empiéter sur la lecture du texte.
          Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(TondeRadius.xxl),
              color: scheme.primary.withValues(alpha: 0.06),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(TondeRadius.xxl),
              child: Image.asset(
                data.image,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const _FallbackIllustration(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            data.body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Remplace l'illustration si l'image manque : la présentation reste lisible.
class _FallbackIllustration extends StatelessWidget {
  const _FallbackIllustration();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Icon(
        Icons.confirmation_number,
        size: 96,
        color: scheme.primary.withValues(alpha: 0.5),
      ),
    );
  }
}

/// Points dont le point actif s'allonge en pilule.
class _Pagination extends StatelessWidget {
  const _Pagination({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index
                  ? scheme.primary
                  : scheme.onSurfaceVariant.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
