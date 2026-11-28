import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:sams/core/config.dart';
import 'package:sams/core/theme.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';
import 'package:sams/screen/widgets/common.dart';
import 'package:sams/screen/admin/users_screen.dart';
import 'package:sams/screen/bulletin/admin_bulletin_screen.dart';
import 'package:sams/screen/bulletin/bulletin_feed_screen.dart';
import 'package:sams/screen/common/profile_screen.dart';
import 'package:sams/screen/company/admin_companies_screen.dart';
import 'package:sams/screen/company/faculty_students_screen.dart';
import 'package:sams/screen/company/my_companies_screen.dart';
import 'package:sams/screen/competition/admin_competitions_screen.dart';
import 'package:sams/screen/competition/competitions_screen.dart';
import 'package:sams/screen/home/member_home_screen.dart';
import 'package:sams/screen/kpi/kpi_dashboard_screen.dart';
import 'package:sams/screen/kpi/kpi_targets_screen.dart';
import 'package:sams/screen/kpi/my_kpi_screen.dart';
import 'package:sams/screen/kpi/verify_screen.dart';

class _Tab {
  final String label;
  final IconData icon;
  final Widget page;
  const _Tab(this.label, this.icon, this.page);
}

/// After login each user sees only the functions for their role (SRS 1.3).
class RoleShell extends StatefulWidget {
  const RoleShell({super.key});

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int _index = 0;

  List<_Tab> _tabs(AppUser user) {
    switch (user.role) {
      case UserRole.student:
      case UserRole.staff:
        return [
          _Tab('Home', Icons.home_outlined, MemberHomeScreen(onOpenTab: (i) => setState(() => _index = i))),
          const _Tab('Company', Icons.apartment_outlined, MyCompaniesScreen()),
          const _Tab('Compete', Icons.emoji_events_outlined, CompetitionsScreen()),
          const _Tab('Bulletin', Icons.campaign_outlined, BulletinFeedScreen()),
          const _Tab('My KPI', Icons.track_changes, MyKpiScreen()),
        ];
      case UserRole.coordinator:
        return const [
          _Tab('Dashboard', Icons.insights, KpiDashboardScreen()),
          _Tab('Students', Icons.groups_outlined, FacultyStudentsScreen()),
          _Tab('Verify', Icons.fact_check_outlined, VerifyScreen()),
          _Tab('Bulletin', Icons.campaign_outlined, BulletinFeedScreen()),
          _Tab('More', Icons.grid_view, MoreScreen()),
        ];
      case UserRole.admin:
        return const [
          _Tab('Dashboard', Icons.insights, KpiDashboardScreen()),
          _Tab('Companies', Icons.apartment_outlined, AdminCompaniesScreen()),
          _Tab('Compete', Icons.emoji_events_outlined, AdminCompetitionsScreen()),
          _Tab('Media', Icons.campaign_outlined, AdminBulletinScreen()),
          _Tab('More', Icons.grid_view, MoreScreen()),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AppController, AppUser?>((s) => s.currentUser);
    if (user == null) return const SizedBox.shrink();
    final tabs = _tabs(user);
    final index = _index.clamp(0, tabs.length - 1);
    final verifyBadge = context.select<AppController, int>((s) =>
        user.role == UserRole.coordinator ? s.kpi.pendingForFaculty(user.faculty).length : 0);
    return Scaffold(
      body: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withOpacity(0.2),
        selectedIndex: index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: t.label == 'Verify' && verifyBadge > 0
                  ? Badge(label: Text('$verifyBadge'), child: Icon(t.icon))
                  : Icon(t.icon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}

/// "More" tab for coordinators and administrators.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final user = app.me;
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    return Scaffold(
      appBar: AppBar(title: const Text('More'), actions: const [AppBarActions()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            onTap: () => open(const ProfileScreen()),
            child: Row(
              children: [
                UserAvatar(user.name, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${user.id}  |  ${user.role.label}', style: const TextStyle(color: AppColors.muted)),
                      Text(app.facultyName(user.faculty), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          if (user.role == UserRole.admin) ...[
            _item(Icons.flag_outlined, 'KPI targets & alerts', 'Set faculty targets and notify coordinators',
                () => open(const KpiTargetsScreen())),
            _item(Icons.manage_accounts_outlined, 'User accounts', 'Deactivate or reactivate accounts',
                () => open(const UsersScreen())),
          ],
          if (user.role == UserRole.coordinator)
            _item(Icons.emoji_events_outlined, 'Competitions', 'Monitor competitions and faculty entries',
                () => open(const CompetitionsScreen(standalone: true))),
          _item(Icons.person_outline, 'Profile', 'Account details', () => open(const ProfileScreen())),
          _item(Icons.logout, 'Log out', null, () {
            Navigator.of(context).popUntil((r) => r.isFirst);
            app.logout();
          }, color: AppColors.danger),
          const SizedBox(height: 16),
          const Text('${AppConfig.appName} v${AppConfig.version}  |  ${AppConfig.owner}',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _item(IconData icon, String title, String? subtitle, VoidCallback onTap, {Color? color}) {
    return Panel(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: TextStyle(color: color)),
        subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
