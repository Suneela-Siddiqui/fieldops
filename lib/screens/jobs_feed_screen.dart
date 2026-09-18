import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'request_details_screen.dart';
import 'request_list_screen.dart';
import 'role_access_screen.dart';

/// Home / "Today's jobs" — the technician-facing landing screen reached
/// after login, role access, or the splash screen.
class JobsFeedScreen extends StatelessWidget {
  const JobsFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Today's jobs",
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                            SizedBox(height: 2),
                            Text('4 scheduled', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const RoleAccessScreen())),
                        child: const CircleAvatar(
                          radius: 19,
                          backgroundColor: AppTheme.accent,
                          child: Text('MK', style: TextStyle(color: AppTheme.accentInk, fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView(
                      children: [
                        _JobCard(
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const RequestDetailsScreen())),
                        ),
                        const SizedBox(height: 20),
                        const Text('Up next', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                        const SizedBox(height: 10),
                        _UpNextTile(
                          icon: Icons.build_outlined,
                          iconBg: AppTheme.technician,
                          iconFg: AppTheme.technicianInk,
                          title: 'Water heater install',
                          subtitle: '2:30 PM · Daniyal Raza',
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const RequestDetailsScreen())),
                        ),
                        const SizedBox(height: 10),
                        _UpNextTile(
                          icon: Icons.route_outlined,
                          iconBg: AppTheme.dispatcher,
                          iconFg: AppTheme.dispatcherInk,
                          title: 'Route reassignment',
                          subtitle: '4:00 PM · Hina Farooq',
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const RequestDetailsScreen())),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: _BottomNav(
                onRequests: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const RequestListScreen())),
                onProfile: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const RoleAccessScreen())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  final VoidCallback onTap;
  const _JobCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  color: const Color(0xFFEFEFEF),
                  child: const Center(child: Icon(Icons.hvac_outlined, size: 64, color: AppTheme.accent)),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                    child: const Text('In progress', style: TextStyle(color: AppTheme.accentInk, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.45), borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                    child: const Text('#JOB-2193', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('HVAC unit — annual service',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  const SizedBox(height: 2),
                  const Text('1420 Marina Blvd · Rida Anwar', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('ETA', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                          Text('24 min', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Priority', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                          Text('High', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFB8860B))),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(color: AppTheme.accent, shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_forward, color: AppTheme.accentInk, size: 16),
                      ),
                    ],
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

class _UpNextTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _UpNextTile({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          border: Border.all(color: AppTheme.border),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
              child: Icon(icon, color: iconFg, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final VoidCallback onRequests;
  final VoidCallback onProfile;

  const _BottomNav({required this.onRequests, required this.onProfile});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppTheme.accent, shape: BoxShape.circle),
            child: const Icon(Icons.calendar_today_outlined, color: AppTheme.accentInk, size: 18),
          ),
          IconButton(onPressed: onRequests, icon: const Icon(Icons.receipt_long_outlined, color: AppTheme.textSecondary)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined, color: AppTheme.textSecondary)),
          IconButton(onPressed: onProfile, icon: const Icon(Icons.person_outline, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}
