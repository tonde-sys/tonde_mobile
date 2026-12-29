import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/core/widgets/tonde_back_button.dart';
import 'package:tonde/features/organizations/data/services/document_checklist_store.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';
import 'package:tonde/features/organizations/domain/service_requirements.dart';
import 'package:tonde/features/organizations/presentation/pages/agency_services_page.dart';
import 'package:tonde/features/rdv/data/slot_explorer_service_provider.dart';
import 'package:tonde/features/rdv/domain/entities/slot_explorer_item.dart';
import 'package:tonde/features/rdv/presentation/pages/new_booking_page.dart';
import 'package:tonde/features/rdv/presentation/pages/service_slot_selector_page.dart';
import 'package:tonde/features/rdv/presentation/widgets/rdv_ui.dart';
import 'package:tonde/features/tickets/presentation/pages/ticket_page.dart';
import 'package:tonde/l10n/generated/app_localizations.dart';

/// Fiche service « Savoir avant de venir » : pièces à apporter en checklist
/// interactive, déroulement du service, file actuelle et accès direct au ticket
/// ou au rendez-vous.
///
/// TONDE ne prétend jamais inventer le fonctionnement interne d'une institution :
/// les pièces viennent de `requirements` et l'explication de `description`
/// (publiés par l'institution). Si ces champs sont vides, on l'indique honnêtement
/// et on rappelle uniquement la marche à suivre générale TONDE.
class ServiceDetailPage extends ConsumerStatefulWidget {
  const ServiceDetailPage({
    super.key,
    required this.organizationId,
    required this.organizationName,
    required this.agencyId,
    required this.agencyName,
    required this.service,
  });

  final String organizationId;
  final String organizationName;
  final String agencyId;
  final String agencyName;
  final AgencyService service;

  @override
  ConsumerState<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends ConsumerState<ServiceDetailPage> {
  late final List<String> _documents = parseRequiredDocuments(
    widget.service.requirements,
  );
  Set<String> _checked = const <String>{};
  SlotExplorerItem? _explorerMatch;

  @override
  void initState() {
    super.initState();
    _loadChecklist();
    _loadNextSlot();
  }

  Future<void> _loadChecklist() async {
    final store = ref.read(documentChecklistStoreProvider);
    final stored = await store.read(widget.service.id);
    if (!mounted) return;
    setState(() {
      _checked = stored.where(_documents.contains).toSet();
    });
  }

  Future<void> _loadNextSlot() async {
    try {
      final items = await ref
          .read(slotExplorerServiceProvider)
          .explore(organizationIds: [widget.organizationId]);
      if (!mounted) return;
      final matches = items.where((e) => e.serviceId == widget.service.id);
      if (matches.isNotEmpty) {
        setState(() => _explorerMatch = matches.first);
      }
    } on Object {
      // Aperçu créneau optionnel : la fiche service reste entièrement utile.
    }
  }

  void _toggleDocument(String doc, bool checked) {
    final next = Set<String>.of(_checked);
    if (checked) {
      next.add(doc);
    } else {
      next.remove(doc);
    }
    setState(() => _checked = next);
    final store = ref.read(documentChecklistStoreProvider);
    unawaited(store.setChecked(widget.service.id, next));
  }

  void _openTicket() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TicketPage(
          organizationId: widget.organizationId,
          agencyId: widget.agencyId,
          serviceId: widget.service.id,
        ),
      ),
    );
  }

  void _openBooking() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewBookingPage(
          organizationId: widget.organizationId,
          agencyId: widget.agencyId,
          serviceId: widget.service.id,
          initialService: widget.service,
        ),
      ),
    );
  }

  void _openSlotSelector(SlotExplorerItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceSlotSelectorPage.fromItem(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final steps = widget.service.description
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    final doneCount = _documents.where(_checked.contains).length;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: const TondeBackButton(
          key: ValueKey('service-detail-back'),
        ),
        title: Text(
          widget.service.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          RdvCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RdvIconChip(
                      icon: serviceIconFor(widget.service.name),
                      size: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.service.name,
                            style: text.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.organizationName} · ${widget.agencyName}',
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetaPill(
                      icon: CupertinoIcons.clock,
                      label: l10n.queueNowCount(widget.service.waitingCount),
                    ),
                    if (widget.service.estimatedWaitMinutes != null)
                      _MetaPill(
                        icon: CupertinoIcons.hourglass,
                        label: l10n.serviceEstimatedWait(
                          widget.service.estimatedWaitMinutes!,
                        ),
                        highlighted: true,
                      )
                    else
                      _MetaPill(
                        icon: CupertinoIcons.hourglass,
                        label: l10n.serviceEstimatedWaitUnavailable,
                      ),
                    if (widget.service.avgDurationMinutes != null)
                      _MetaPill(
                        icon: CupertinoIcons.stopwatch,
                        label:
                            '${l10n.rdvAvgDurationLabel} : ${widget.service.avgDurationMinutes} min',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          RdvCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.servicePrepareTitle,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_documents.isNotEmpty)
                      Container(
                        key: const ValueKey('service-docs-progress'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: doneCount == _documents.length
                              ? TondeColors.openBackground(scheme.brightness)
                              : scheme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(TondeRadius.pill),
                        ),
                        child: Text(
                          l10n.serviceDocsReady(doneCount, _documents.length),
                          style: text.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: doneCount == _documents.length
                                ? TondeColors.openForeground(scheme.brightness)
                                : scheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_documents.isEmpty)
                  Text(
                    l10n.serviceDocsEmptyHint,
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  )
                else
                  for (var i = 0; i < _documents.length; i++)
                    _DocumentCheckRow(
                      key: ValueKey('service-doc-$i'),
                      label: _documents[i],
                      checked: _checked.contains(_documents[i]),
                      onChanged: (value) =>
                          _toggleDocument(_documents[i], value),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          RdvCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.serviceHowItWorksTitle,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (steps.isEmpty)
                  Text(
                    l10n.serviceGeneralFlowNote,
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  )
                else if (steps.length == 1)
                  Text(
                    steps.first,
                    style: text.bodyMedium?.copyWith(height: 1.5),
                  )
                else
                  for (var i = 0; i < steps.length; i++) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: text.labelSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              steps[i],
                              style: text.bodyMedium?.copyWith(height: 1.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (i < steps.length - 1) const SizedBox(height: 10),
                  ],
                if (steps.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(TondeRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.info_circle,
                          size: 16,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.serviceGeneralFlowNote,
                            style: text.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (_explorerMatch?.nextAvailable != null) ...[
            const SizedBox(height: 14),
            RdvCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.calendar_badge_plus,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.nextSlotShortLabel,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _nextSlotLine(_explorerMatch!, locale),
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey('service-detail-slots-cta'),
                      onPressed: () => _openSlotSelector(_explorerMatch!),
                      icon: const Icon(CupertinoIcons.calendar, size: 18),
                      label: Text(l10n.serviceChooseSlotCta),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: SizedBox(
              height: 54,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('service-detail-ticket-cta'),
                      onPressed: _openTicket,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.ticket, size: 16),
                      label: Text(
                        l10n.rdvTakeTicketCta,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('service-detail-rdv-cta'),
                      onPressed: _openBooking,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TondeRadius.lg),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.calendar, size: 16),
                      label: Text(
                        l10n.rdvFlowTitle,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _nextSlotLine(SlotExplorerItem item, Locale locale) {
    final next = item.nextAvailable!;
    final parts = next.date.split('-');
    if (parts.length != 3) return next.startTime;
    final day = DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final l10n = AppLocalizations.of(context);
    if (day == today) return '${l10n.rdvToday} · ${next.startTime}';
    if (day == tomorrow) return '${l10n.rdvTomorrow} · ${next.startTime}';
    return '${RdvFormats.day(day, locale)} · ${next.startTime}';
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = highlighted ? scheme.primary : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: highlighted ? 0.0 : 0.25,
        ),
        borderRadius: BorderRadius.circular(TondeRadius.md),
        border: Border.all(
          color: highlighted
              ? scheme.primary.withValues(alpha: 0.28)
              : scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentCheckRow extends StatelessWidget {
  const _DocumentCheckRow({
    super.key,
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final openGreen = TondeColors.openForeground(scheme.brightness);

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: checked
            ? TondeColors.openBackground(scheme.brightness)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(TondeRadius.md),
        child: InkWell(
          onTap: () => onChanged(!checked),
          borderRadius: BorderRadius.circular(TondeRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: checked ? openGreen : scheme.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: checked ? openGreen : scheme.outlineVariant,
                      width: 1.4,
                    ),
                  ),
                  child: checked
                      ? const Icon(
                          CupertinoIcons.checkmark,
                          size: 14,
                          color: Colors.white,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: checked ? FontWeight.w600 : FontWeight.w400,
                      color: checked ? openGreen : scheme.onSurface,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
