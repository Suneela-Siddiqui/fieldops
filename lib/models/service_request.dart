import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Lifecycle for a customer's service request (PRACFIELD-9 through -12).
enum RequestStatus { newRequest, inProgress, completed }

extension RequestStatusX on RequestStatus {
  String get label {
    switch (this) {
      case RequestStatus.newRequest:
        return 'New';
      case RequestStatus.inProgress:
        return 'In progress';
      case RequestStatus.completed:
        return 'Completed';
    }
  }

  Color get color {
    switch (this) {
      case RequestStatus.newRequest:
        return AppTheme.accent;
      case RequestStatus.inProgress:
        return AppTheme.dispatcher;
      case RequestStatus.completed:
        return AppTheme.success;
    }
  }
}

enum RequestCategory { hvac, plumbing, electrical }

extension RequestCategoryX on RequestCategory {
  String get label {
    switch (this) {
      case RequestCategory.hvac:
        return 'HVAC';
      case RequestCategory.plumbing:
        return 'Plumbing';
      case RequestCategory.electrical:
        return 'Electrical';
    }
  }

  IconData get icon {
    switch (this) {
      case RequestCategory.hvac:
        return Icons.ac_unit;
      case RequestCategory.plumbing:
        return Icons.water_drop_outlined;
      case RequestCategory.electrical:
        return Icons.bolt_outlined;
    }
  }

  Color get tint {
    switch (this) {
      case RequestCategory.hvac:
        return AppTheme.accentTint;
      case RequestCategory.plumbing:
        return const Color(0xFFFFEFD6);
      case RequestCategory.electrical:
        return const Color(0xFFFFF7C2);
    }
  }

  Color get onTint {
    switch (this) {
      case RequestCategory.hvac:
        return AppTheme.accentHover;
      case RequestCategory.plumbing:
        return AppTheme.dispatcher;
      case RequestCategory.electrical:
        return const Color(0xFFB8860B);
    }
  }
}

/// A customer service request. `technicianName`/`eta` are null until a
/// dispatcher assigns someone (PRACFIELD-11's "assigned technician when
/// available" acceptance criterion).
class ServiceRequest {
  final String id;
  final String equipment;
  final RequestCategory category;
  final String problemDescription;
  final RequestStatus status;
  final DateTime createdAt;
  final int photoCount;
  final String? technicianName;
  final String? eta;

  const ServiceRequest({
    required this.id,
    required this.equipment,
    required this.category,
    required this.problemDescription,
    required this.status,
    required this.createdAt,
    this.photoCount = 0,
    this.technicianName,
    this.eta,
  });

  /// Sample data standing in for a backend, sorted most-recent first
  /// (PRACFIELD-10's acceptance criterion).
  static final List<ServiceRequest> sample = [
    ServiceRequest(
      id: '#REQ-1049',
      equipment: 'HVAC unit',
      category: RequestCategory.hvac,
      problemDescription: "Unit is running but not cooling below 78°F. Started two days ago.",
      status: RequestStatus.newRequest,
      createdAt: DateTime.now(),
      photoCount: 2,
    ),
    ServiceRequest(
      id: '#REQ-1042',
      equipment: 'Water heater',
      category: RequestCategory.plumbing,
      problemDescription: "No hot water since this morning. Pilot light won't stay lit — checked twice already.",
      status: RequestStatus.inProgress,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      photoCount: 2,
      technicianName: 'Musa Khan',
      eta: 'Today, 2:30 PM',
    ),
    ServiceRequest(
      id: '#REQ-1031',
      equipment: 'Kitchen wiring',
      category: RequestCategory.electrical,
      problemDescription: 'Breaker trips whenever the microwave and kettle run together.',
      status: RequestStatus.inProgress,
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
      technicianName: 'Hina Farooq',
      eta: 'Tomorrow, 10:00 AM',
    ),
    ServiceRequest(
      id: '#REQ-1008',
      equipment: 'AC compressor',
      category: RequestCategory.hvac,
      problemDescription: 'Compressor was cycling on and off rapidly; replaced under warranty.',
      status: RequestStatus.completed,
      createdAt: DateTime.now().subtract(const Duration(days: 19)),
      technicianName: 'Daniyal Raza',
    ),
  ];
}
