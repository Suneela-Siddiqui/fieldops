import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The four roles that run through the whole product (PRACFIELD-16).
enum UserRole { admin, dispatcher, technician, customer }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.dispatcher:
        return 'Dispatcher';
      case UserRole.technician:
        return 'Technician';
      case UserRole.customer:
        return 'Customer';
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.admin:
        return Icons.shield_outlined;
      case UserRole.dispatcher:
        return Icons.route_outlined;
      case UserRole.technician:
        return Icons.build_outlined;
      case UserRole.customer:
        return Icons.person_outline;
    }
  }

  Color get color {
    switch (this) {
      case UserRole.admin:
        return AppTheme.admin;
      case UserRole.dispatcher:
        return AppTheme.dispatcher;
      case UserRole.technician:
        return AppTheme.technician;
      case UserRole.customer:
        return AppTheme.customer;
    }
  }

  /// Text/icon color that goes ON the solid role fill above.
  Color get ink {
    switch (this) {
      case UserRole.admin:
        return AppTheme.adminInk;
      case UserRole.dispatcher:
        return AppTheme.dispatcherInk;
      case UserRole.technician:
        return AppTheme.technicianInk;
      case UserRole.customer:
        return AppTheme.customerInk;
    }
  }

  List<String> get permissions {
    switch (this) {
      case UserRole.admin:
        return const ['Manage team', 'Manage roles', 'View all requests', 'View reports'];
      case UserRole.dispatcher:
        return const ['Assign technicians', 'View all requests', 'Update job status'];
      case UserRole.technician:
        return const ['View assigned jobs', 'Update job status', 'Add job notes'];
      case UserRole.customer:
        return const ['Create requests', 'View own requests', 'Attach photos'];
    }
  }
}

class TeamMember {
  final String name;
  final String email;
  final UserRole role;

  const TeamMember({required this.name, required this.email, required this.role});

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}
