import 'package:flutter/material.dart';
import '../models/user_role.dart';
import '../theme/app_theme.dart';
import 'jobs_feed_screen.dart';

/// PRACFIELD-16 — Role-Based Access.
class RoleAccessScreen extends StatefulWidget {
  const RoleAccessScreen({super.key});

  @override
  State<RoleAccessScreen> createState() => _RoleAccessScreenState();
}

class _RoleAccessScreenState extends State<RoleAccessScreen> {
  final List<TeamMember> _team = const [
    TeamMember(name: 'Daniyal Raza', email: 'daniyal@fieldops.io', role: UserRole.admin),
    TeamMember(name: 'Hina Farooq', email: 'hina@fieldops.io', role: UserRole.dispatcher),
    TeamMember(name: 'Musa Khan', email: 'musa@fieldops.io', role: UserRole.technician),
    TeamMember(name: 'Rida Anwar', email: 'rida@fieldops.io', role: UserRole.customer),
  ];

  late Map<String, UserRole> _roles;

  @override
  void initState() {
    super.initState();
    _roles = {for (final m in _team) m.email: m.role};
  }

  void _cycleRole(TeamMember member) {
    const order = UserRole.values;
    final current = _roles[member.email]!;
    final next = order[(order.indexOf(current) + 1) % order.length];
    setState(() => _roles[member.email] = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(title: const Text('Manage access')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('4 team members · tap a role to change it',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: _team.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final member = _team[i];
                    final role = _roles[member.email]!;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: role.color,
                            child: Text(member.initials,
                                style: TextStyle(color: role.ink, fontSize: 13, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(member.name,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                                Text(member.email, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _cycleRole(member),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: role.color, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                              child: Text(role.label,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: role.ink)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Invite team member'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const JobsFeedScreen()),
                  (route) => false,
                ),
                child: const Text('Continue to FieldOps'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
