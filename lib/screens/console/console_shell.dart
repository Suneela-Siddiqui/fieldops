import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_state.dart';
import '../../app/router.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/notifications.dart';
import '../profile_dialog.dart';
import '../create_request_screen.dart';
import 'queue_view.dart';
import 'request_detail_view.dart';
import 'customers_view.dart';
import 'equipment_view.dart';
import 'invoices_view.dart';
import 'parts_view.dart';
import 'reports_view.dart';
import 'schedule_view.dart';
import 'technicians_view.dart';

/// The signed-in app: navigation, header and the current page.
///
/// * Wide (web, tablets in landscape): fixed sidebar with the role's
///   sections, a role switcher and the account card, plus a top bar with
///   search and "New request".
/// * Narrow (Android, iOS): app bar, bottom navigation bar and a floating
///   "New request" button. The pages themselves adapt to the width they get.
///
/// Which page shows comes from the URL (see `app/router.dart`).
class ConsoleShell extends StatefulWidget {
  final Section section;
  final String? requestId;

  const ConsoleShell({super.key, required this.section, this.requestId});

  @override
  State<ConsoleShell> createState() => _ConsoleShellState();
}

class _ConsoleShellState extends State<ConsoleShell> {
  void _select(Section section) => context.go(AppRoutes.section(section));

  void _open(String id) => context.go(AppRoutes.request(id));

  void _closeDetail() => context.go(AppRoutes.requests);

  void _switchRole(UserRole role) {
    AppScope.read(context).switchRole(role);
    context.go(AppRoutes.requests);
  }

  /// Opens the request list already searched for [text] (a customer, a tag…).
  void _showRequestsFor(String text) {
    AppScope.read(context).setQuery(text);
    context.go(AppRoutes.requests);
  }

  void _setQuery(String q) {
    AppScope.read(context).setQuery(q);
    if (widget.section != Section.queue || widget.requestId != null) context.go(AppRoutes.requests);
  }

  void _reportFault(String equipment) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreateRequestScreen(equipment: equipment)));
  }

  void _newRequest() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateRequestScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.role;
    final nav = role.nav;
    final section = nav.any((n) => n.section == widget.section) ? widget.section : Section.queue;
    final openId = widget.requestId;
    final navLabel = nav.firstWhere((n) => n.section == section).label;
    final inDetail = openId != null && app.byId(openId) != null;

    final (title, subtitle) = inDetail
        ? (role == UserRole.technician ? 'Job detail' : 'Request detail', 'Full history and assignment for one request')
        : switch (section) {
            Section.queue => role.queueHeading,
            Section.schedule => (navLabel, 'Booked technician visits, soonest first'),
            Section.technicians => (navLabel, 'Skills, availability and workload for every engineer'),
            Section.customers => (navLabel, 'Accounts, sites and their requests'),
            Section.reports => (navLabel, 'How the service desk is performing right now'),
            Section.equipment => (navLabel, 'Everything registered to your account'),
            Section.invoices => (
                navLabel,
                role == UserRole.dispatcher ? 'Confirm payments and see who still owes' : 'Bills for completed work'
              ),
            Section.parts => (navLabel, 'Parts on hold and parts fitted on your jobs'),
          };

    final Widget page = inDetail
        ? RequestDetailView(requestId: openId, onBack: _closeDetail)
        : switch (section) {
            Section.queue => QueueView(query: app.query, onQueryChanged: _setQuery, onOpen: _open),
            Section.schedule => ScheduleView(onOpen: _open),
            Section.technicians => TechniciansView(onOpen: _open),
            Section.customers => CustomersView(onShowRequests: _showRequestsFor),
            Section.reports => const ReportsView(),
            Section.equipment => EquipmentView(onOpen: _open, onReport: _reportFault),
            Section.invoices => InvoicesView(onOpen: _open),
            Section.parts => PartsView(onOpen: _open),
          };

    final wide = Breakpoints.isWide(context);
    // Requests come from customers and dispatch; the server refuses engineers.
    final canCreate = role != UserRole.technician;

    return wide
        ? _WideLayout(
            title: title,
            subtitle: subtitle,
            nav: nav,
            selected: section,
            counts: {Section.queue: app.visibleRequests.length},
            onSelect: _select,
            onSwitchRole: _switchRole,
            query: app.query,
            onQueryChanged: _setQuery,
            onNewRequest: canCreate ? _newRequest : null,
            child: page,
          )
        : _NarrowLayout(
            title: inDetail ? title : navLabel,
            nav: nav,
            selected: section,
            inDetail: inDetail,
            onBack: _closeDetail,
            onSelect: _select,
            onSwitchRole: _switchRole,
            onNewRequest: canCreate && section == Section.queue && !inDetail ? _newRequest : null,
            child: page,
          );
  }
}

IconData _iconFor(Section s) => switch (s) {
      Section.queue => Icons.inbox_outlined,
      Section.schedule => Icons.calendar_today_outlined,
      Section.technicians => Icons.engineering_outlined,
      Section.customers => Icons.apartment_outlined,
      Section.reports => Icons.insights_outlined,
      Section.equipment => Icons.precision_manufacturing_outlined,
      Section.invoices => Icons.receipt_long_outlined,
      Section.parts => Icons.inventory_2_outlined,
    };

class _WideLayout extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<NavItem> nav;
  final Section selected;
  final Map<Section, int> counts;
  final ValueChanged<Section> onSelect;
  final ValueChanged<UserRole> onSwitchRole;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback? onNewRequest;
  final Widget child;

  const _WideLayout({
    required this.title,
    required this.subtitle,
    required this.nav,
    required this.selected,
    required this.counts,
    required this.onSelect,
    required this.onSwitchRole,
    required this.query,
    required this.onQueryChanged,
    required this.onNewRequest,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Sidebar(nav: nav, selected: selected, counts: counts, onSelect: onSelect, onSwitchRole: onSwitchRole),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                  decoration: const BoxDecoration(
                    color: AppTheme.surfaceCard,
                    border: Border(bottom: BorderSide(color: AppTheme.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                            const SizedBox(height: 2),
                            Text(subtitle,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      SizedBox(width: 260, child: SearchField(value: query, onChanged: onQueryChanged)),
                      const SizedBox(width: 6),
                      const NotificationsBell(),
                      const SizedBox(width: 6),
                      if (onNewRequest != null) FilledButton(onPressed: onNewRequest, child: const Text('New request')),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 44),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final List<NavItem> nav;
  final Section selected;
  final Map<Section, int> counts;
  final ValueChanged<Section> onSelect;
  final ValueChanged<UserRole> onSwitchRole;

  const _Sidebar({
    required this.nav,
    required this.selected,
    required this.counts,
    required this.onSelect,
    required this.onSwitchRole,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Container(
      width: 248,
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 20),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border(right: BorderSide(color: AppTheme.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4), child: BrandMark()),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
            child: Text(app.role.label.toUpperCase(),
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: AppTheme.textMuted)),
          ),
          for (final item in nav)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: _NavTile(
                label: item.label,
                count: counts[item.section],
                selected: item.section == selected,
                onTap: () => onSelect(item.section),
              ),
            ),
          const Spacer(),
          const Divider(color: AppTheme.borderSubtle),
          const SizedBox(height: 16),
          if (app.isDemo) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text('SWITCH ROLE · DEMO',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: AppTheme.textMuted)),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: ChoiceRow<UserRole>(
                values: UserRole.values,
                selected: app.role,
                label: (r) => r.short,
                onSelected: onSwitchRole,
                height: 34,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration:
                BoxDecoration(color: AppTheme.surfacePage, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
            child: Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: 'My profile',
                    child: InkWell(
                      onTap: () => showMyProfile(context),
                      child: Row(
                        children: [
                          InitialsAvatar(app.userInitials, size: 30),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(app.userName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text('${app.role.label} · Edit profile',
                                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                LinkText('Exit', onTap: app.signOut, fontSize: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _NavTile({required this.label, required this.count, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.surfaceSelected : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: selected ? AppTheme.accent : AppTheme.borderInput,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? AppTheme.textPrimary : AppTheme.textSecondary,
                    )),
              ),
              if (count != null) Text('$count', style: AppTheme.mono.copyWith(fontSize: 11, color: AppTheme.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NarrowLayout extends StatelessWidget {
  final String title;
  final List<NavItem> nav;
  final Section selected;
  final bool inDetail;
  final VoidCallback onBack;
  final ValueChanged<Section> onSelect;
  final ValueChanged<UserRole> onSwitchRole;
  final VoidCallback? onNewRequest;
  final Widget child;

  const _NarrowLayout({
    required this.title,
    required this.nav,
    required this.selected,
    required this.inDetail,
    required this.onBack,
    required this.onSelect,
    required this.onSwitchRole,
    required this.onNewRequest,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: inDetail ? null : 48,
        leading: inDetail
            ? IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Back', onPressed: onBack)
            : const Padding(padding: EdgeInsets.fromLTRB(16, 14, 4, 14), child: LogoMark()),
        title: Text(title),
        actions: [
          const NotificationsBell(),
          PopupMenuButton<Object>(
            tooltip: 'Account',
            icon: InitialsAvatar(app.userInitials, size: 32),
            onSelected: (v) => switch (v) {
              UserRole() => onSwitchRole(v),
              'profile' => showMyProfile(context),
              _ => app.signOut(),
            },
            itemBuilder: (_) => [
              PopupMenuItem<Object>(
                enabled: false,
                child: Text('${app.userName} · ${app.role.label}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              const PopupMenuDivider(),
              if (app.isDemo) ...[
                for (final r in UserRole.values)
                  CheckedPopupMenuItem<Object>(value: r, checked: r == app.role, child: Text('View as ${r.label}')),
                const PopupMenuDivider(),
              ],
              const PopupMenuItem<Object>(value: 'profile', child: Text('My profile')),
              const PopupMenuItem<Object>(value: 'signout', child: Text('Sign out')),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), child: child),
      ),
      floatingActionButton: onNewRequest == null
          ? null
          : FloatingActionButton.extended(
              onPressed: onNewRequest,
              backgroundColor: AppTheme.accent,
              foregroundColor: AppTheme.accentInk,
              icon: const Icon(Icons.add),
              label: const Text('New request', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: nav.indexWhere((n) => n.section == selected),
        onDestinationSelected: (i) => onSelect(nav[i].section),
        destinations: [
          for (final n in nav) NavigationDestination(icon: Icon(_iconFor(n.section)), label: n.shortLabel),
        ],
      ),
    );
  }
}

/// Search box from the web design's top bar; also shown above the list on phones.
class SearchField extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const SearchField({super.key, required this.value, required this.onChanged});

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(SearchField old) {
    super.didUpdateWidget(old);
    if (widget.value != _controller.text) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search requests, customers…',
        prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textMuted),
        prefixIconConstraints: const BoxConstraints(minWidth: 38),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          borderSide: const BorderSide(color: AppTheme.borderInput),
        ),
      ),
    );
  }
}
