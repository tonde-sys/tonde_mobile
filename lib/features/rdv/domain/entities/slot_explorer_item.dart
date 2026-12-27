/// Entrée de l'explorateur groupé de créneaux publiés (Parcours B1 « Créneaux »)
/// et alerte de libération (« Me prévenir si un créneau se libère »).
library;

import 'dart:math' as math;

import 'package:tonde/features/organizations/domain/entities/agency.dart';
import 'package:tonde/features/organizations/domain/entities/agency_service.dart';

/// Prochain créneau libre affiché sur une carte de l'explorateur.
final class NextSlotInfo {
  const NextSlotInfo({
    required this.slotId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.startAt,
    required this.remaining,
  });

  factory NextSlotInfo.fromJson(Map<String, dynamic> json) {
    return NextSlotInfo(
      slotId: json['slot_id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      startTime: json['start_time'] as String? ?? '',
      endTime: json['end_time'] as String? ?? '',
      startAt: json['start_at'] as String? ?? '',
      remaining: (json['remaining'] as num?)?.toInt() ?? 0,
    );
  }

  final String slotId;
  final String date;
  final String startTime;
  final String endTime;
  final String startAt;
  final int remaining;
}

/// Ligne `(organisation, agence, service)` de `GET /slots/explorer`.
final class SlotExplorerItem {
  const SlotExplorerItem({
    required this.orgId,
    required this.organizationName,
    required this.sector,
    required this.branchId,
    required this.branchName,
    required this.serviceId,
    required this.serviceName,
    required this.todayCount,
    required this.tomorrowCount,
    required this.weekCount,
    required this.badge,
    required this.badgeLabel,
    this.address,
    this.city,
    this.latitude,
    this.longitude,
    this.avgDurationMinutes,
    this.requirements,
    this.nextAvailable,
    this.distanceKm,
    this.organizationLogoUrl,
    this.branchLogoUrl,
    this.organizationDescription,
    this.branchDescription,
    this.serviceDescription,
    this.opensAt,
    this.closesAt,
    this.operatingHours,
    this.isOpen,
  });

  factory SlotExplorerItem.fromJson(Map<String, dynamic> json) {
    final next = json['next_available'];
    return SlotExplorerItem(
      orgId: json['org_id'] as String? ?? '',
      organizationName: json['organization_name'] as String? ?? '',
      sector:
          json['sector'] as String? ??
          json['organization_sector'] as String? ??
          '',
      branchId: json['branch_id'] as String? ?? '',
      branchName: json['branch_name'] as String? ?? '',
      serviceId: json['service_id'] as String? ?? '',
      serviceName: json['service_name'] as String? ?? '',
      todayCount: (json['today_count'] as num?)?.toInt() ?? 0,
      tomorrowCount: (json['tomorrow_count'] as num?)?.toInt() ?? 0,
      weekCount: (json['week_count'] as num?)?.toInt() ?? 0,
      badge: json['badge'] as String? ?? 'full_week',
      badgeLabel: json['badge_label'] as String? ?? '',
      address: json['address'] as String?,
      city: json['city'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      avgDurationMinutes: (json['avg_duration_minutes'] as num?)?.toInt(),
      requirements: json['requirements'] as String?,
      nextAvailable: next is Map<String, dynamic>
          ? NextSlotInfo.fromJson(next)
          : next is Map
          ? NextSlotInfo.fromJson(Map<String, dynamic>.from(next))
          : null,
      organizationLogoUrl: json['organization_logo_url'] as String?,
      branchLogoUrl: json['branch_logo_url'] as String?,
      organizationDescription: json['organization_description'] as String?,
      branchDescription: json['branch_description'] as String?,
      serviceDescription: json['service_description'] as String?,
      opensAt: json['opens_at'] as String?,
      closesAt: json['closes_at'] as String?,
      operatingHours: json['operating_hours'] is Map
          ? Map<String, dynamic>.from(json['operating_hours'] as Map)
          : null,
      isOpen: json['is_open'] is bool ? json['is_open'] as bool : null,
    );
  }

  final String orgId;
  final String organizationName;
  final String sector;
  final String branchId;
  final String branchName;
  final String serviceId;
  final String serviceName;
  final int todayCount;
  final int tomorrowCount;
  final int weekCount;
  final String badge;
  final String badgeLabel;
  final String? address;
  final String? city;
  final double? latitude;
  final double? longitude;
  final int? avgDurationMinutes;
  final String? requirements;
  final NextSlotInfo? nextAvailable;

  final String? organizationLogoUrl;
  final String? branchLogoUrl;
  final String? organizationDescription;
  final String? branchDescription;
  final String? serviceDescription;
  final String? opensAt;
  final String? closesAt;
  final Map<String, dynamic>? operatingHours;
  final bool? isOpen;

  /// Logo à afficher : celui de l'agence s'il existe, sinon celui de l'institution.
  String? get logoUrl {
    final b = branchLogoUrl?.trim() ?? '';
    if (b.isNotEmpty) return b;
    final o = organizationLogoUrl?.trim() ?? '';
    return o.isNotEmpty ? o : null;
  }

  /// Vue agence pour réutiliser `agencyOpeningAt` et `AgencyOpeningBadge` sur les
  /// données de l'explorateur. `isOpen` du serveur est l'instantané de chargement ;
  /// si absent, on part de `true` pour laisser les horaires décider.
  Agency toAgency() => Agency(
    id: branchId,
    name: branchName,
    address: address ?? '',
    city: city,
    waitingCount: 0,
    isOpen: isOpen ?? true,
    opensAt: opensAt,
    closesAt: closesAt,
    latitude: latitude,
    longitude: longitude,
    operatingHours: operatingHours,
  );

  /// Vue service pour ouvrir la fiche service depuis une ligne de l'explorateur.
  AgencyService toAgencyService() => AgencyService(
    id: serviceId,
    name: serviceName,
    waitingCount: 0,
    description: serviceDescription ?? '',
    avgDurationMinutes: avgDurationMinutes,
    requirements: requirements,
  );

  bool get hasOpenWeek => badge != 'full_week' && weekCount > 0;

  /// Copie avec une distance calculée côté client (`distanceKm`).
  SlotExplorerItem withDistance(double? km) {
    return SlotExplorerItem(
      orgId: orgId,
      organizationName: organizationName,
      sector: sector,
      branchId: branchId,
      branchName: branchName,
      serviceId: serviceId,
      serviceName: serviceName,
      todayCount: todayCount,
      tomorrowCount: tomorrowCount,
      weekCount: weekCount,
      badge: badge,
      badgeLabel: badgeLabel,
      address: address,
      city: city,
      latitude: latitude,
      longitude: longitude,
      avgDurationMinutes: avgDurationMinutes,
      requirements: requirements,
      nextAvailable: nextAvailable,
      distanceKm: km,
      organizationLogoUrl: organizationLogoUrl,
      branchLogoUrl: branchLogoUrl,
      organizationDescription: organizationDescription,
      branchDescription: branchDescription,
      serviceDescription: serviceDescription,
      opensAt: opensAt,
      closesAt: closesAt,
      operatingHours: operatingHours,
      isOpen: isOpen,
    );
  }

  final double? distanceKm;
}

/// Distance haversine en kilomètres entre deux points GPS (pure, testable).
double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const earthRadiusKm = 6371.0;
  double toRad(double deg) => deg * math.pi / 180.0;
  final dLat = toRad(lat2 - lat1);
  final dLon = toRad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(toRad(lat1)) *
          math.cos(toRad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// Alerte de libération enregistrée pour un service (`slot_alerts`).
final class SlotAlert {
  const SlotAlert({
    required this.id,
    required this.orgId,
    required this.branchId,
    required this.serviceId,
    required this.active,
    this.targetDate,
    this.serviceName,
    this.branchName,
    this.organizationName,
    this.availableNow = false,
  });

  final String id;
  final String orgId;
  final String branchId;
  final String serviceId;
  final bool active;
  final String? targetDate;
  final String? serviceName;
  final String? branchName;
  final String? organizationName;
  final bool availableNow;

  factory SlotAlert.fromJson(Map<String, dynamic> json) {
    return SlotAlert(
      id: json['id'] as String? ?? '',
      orgId: json['org_id'] as String? ?? '',
      branchId: json['branch_id'] as String? ?? '',
      serviceId: json['service_id'] as String? ?? '',
      active: json['active'] as bool? ?? true,
      targetDate: json['target_date'] as String?,
      serviceName: json['service_name'] as String?,
      branchName: json['branch_name'] as String?,
      organizationName: json['organization_name'] as String?,
      availableNow: json['available_now'] as bool? ?? false,
    );
  }
}
