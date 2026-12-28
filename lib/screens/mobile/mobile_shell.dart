import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_state.dart';
import '../../app/router.dart';
import '../../models/service_request.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/notifications.dart';
import '../console/console_shell.dart';
import '../console/equipment_view.dart';
import '../console/invoices_view.dart';
import '../console/parts_view.dart';
import '../console/schedule_view.dart';
import '../profile_dialog.dart';
import 'customer/customer_request_detail.dart';
import 'customer/my_requests_view.dart';
import 'customer/report_fault_screen.dart';
import 'technician/close_job_screen.dart';
import 'technician/job_detail_screen.dart';
import 'technician/todays_jobs_view.dart';

/// The Android and iOS app for customers and technicians (PRACFIELD-38).
///
/// A large page title with the account avatar, the page, and a bottom
/// navigation bar with the role's sections. Dispatchers work from the
/// console, which already adapts to a phone, so they get [ConsoleShell].
class MobileShell extends StatelessWidget {
  final Section section;
  final String? requestId;

  const MobileShell({super.key, required this.section, this.requestId});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.role;
    if (role == UserRole.dispatcher) return ConsoleShell(section: section, requestId: requestId);

    void open(String id) => context.go(AppRoutes.request(id));
    final id = requestId;
    if (id != null && app.byId(id) != null) {
      void back() => context.go(AppRoutes.requests);
      return role == UserRole.customer
          ? CustomerRequestDetail(requestId: id, onBack: back)
          : JobDetailScreen(
              requestId: id,
              onBack: back,
              onClose: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (page) => CloseJobScreen(
                    requestId: id,
                    onClosed: () {
                      Navigator.of(page).pop();
                      back();
                    },
                  ),
                ),
              ),
            );
    }

    final nav = role.nav;
    final current = nav.any((n) => n.section == section) ? section : Section.queue;
    final (title, subtitle) = switch (current) {
      Section.queue => role == UserRole.customer
          ? (
              'My requests',
              [
                if (app.companyName.isNotEmpty) app.companyName,
                '${app.visibleRequests.where((r) => r.status.isOpen).length} open'
              ].join(' · ')
            )
          : (
              '${app.visibleRequests.length} jobs today',
              _longDate(DateTime.now()),
            ),
      _ => (nav.firstWhere((n) => n.section == current).label, null),
    };

    final Widget page = switch (current) {
      Section.queue => role == UserRole.customer ? MyRequestsView(onOpen: open) : TodaysJobsView(onOpen: open),
      Section.schedule => ScheduleView(onOpen: open),
      Section.equipment => EquipmentView(onOpen: open, onReport: (equipment) => reportFault(context, equipment)),
      Section.invoices => InvoicesView(onOpen: open),
      Section.parts => PartsView(onOpen: open),
      _ => const SizedBox.shrink(),
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MobileHeader(title: title, subtitle: subtitle),
            Expanded(
              child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), child: page),
            ),
            if (role == UserRole.customer && current == Section.queue)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: ElevatedButton.icon(
                  onPressed: () => reportFault(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Report a fault'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: nav.indexWhere((n) => n.section == current),
        onDestinationSelected: (i) => context.go(AppRoutes.section(nav[i].section)),
        destinations: [
          for (final n in nav) NavigationDestination(icon: Icon(mobileIconFor(n.section)), label: n.shortLabel),
        ],
      ),
    );
  }
}

/// Starts the Report a fault flow, optionally for one piece of equipment.
void reportFault(BuildContext context, [String? equipment]) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReportFaultScreen(equipmentTag: equipment)));
}

IconData mobileIconFor(Section s) => switch (s) {
      Section.queue => Icons.inbox_outlined,
      Section.schedule => Icons.today_outlined,
      Section.equipment => Icons.precision_manufacturing_outlined,
      Section.invoices => Icons.receipt_long_outlined,
      Section.parts => Icons.inventory_2_outlined,
      _ => Icons.circle_outlined,
    };

/// Large page title from the phone designs, with the account avatar on the
/// right. Tapping the avatar opens the account sheet.
class MobileHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const MobileHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final initials = AppScope.of(context).userInitials;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1.15)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                ],
              ],
            ),
          ),
          const NotificationsBell(),
          const SizedBox(width: 4),
          Tooltip(
            message: 'Account',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => showAccountSheet(context),
              child: InitialsAvatar(initials, size: 40),
            ),
          ),
        ],
      ),
    );
  }
}

/// Who is signed in, a demo role switch, and Sign out.
Future<void> showAccountSheet(BuildContext context) {
  final app = AppScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppTheme.surfaceCard,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                InitialsAvatar(app.userInitials, size: 44),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.userName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    Text(app.role == UserRole.customer ? app.companyName : 'Field engineer',
                        style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (app.isDemo) ...[
              const Eyebrow('Demo: view as'),
              const SizedBox(height: 8),
              ChoiceRow<UserRole>(
                values: UserRole.values,
                selected: app.role,
                label: (r) => r.short,
                onSelected: (r) {
                  Navigator.of(sheet).pop();
                  app.switchRole(r);
                  context.go(AppRoutes.requests);
                },
              ),
              const SizedBox(height: 20),
            ],
            OutlinedButton(
              onPressed: () {
                Navigator.of(sheet).pop();
                showMyProfile(context);
              },
              child: const Text('My profile'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.of(sheet).pop();
                app.signOut();
              },
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    ),
  );
}

String _longDate(DateTime d) {
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
}
