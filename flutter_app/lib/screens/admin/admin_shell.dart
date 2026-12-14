import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ssf_chrome.dart';
import '../ddu/ddu_shell.dart';
import 'admin_departments_tab.dart';
import 'admin_settings_tab.dart';
import 'admin_shops_tab.dart';
import 'admin_users_tab.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final s = context.tr;
    final isWide = MediaQuery.of(context).size.width >= 900;
    final portalTitle =
        (auth.settings.appName == 'Office Meal Delivery' && s.isAr)
            ? s.defaultPortalName
            : auth.settings.appName;

    final pages = const [
      AdminShopsTab(),
      AdminUsersTab(),
      AdminDepartmentsTab(),
      DduShell(embeddedInAdmin: true),
      AdminSettingsTab(),
    ];

    final topBar = SsfTopBar(
      title: s.adminConsole,
      subtitle: portalTitle,
      leadingIcon: Icons.admin_panel_settings_rounded,
      actions: [
        const SsfLanguageToggle(darkBackground: true),
        if (!isWide)
          SsfTopbarIconButton(
            icon: Icons.logout_rounded,
            tooltip: s.signOut,
            onPressed: () => auth.logout(),
          ),
      ],
    );

    return Scaffold(
      appBar: isWide ? null : topBar,
      body: isWide
          ? Row(
              children: [
                SsfSidebar(
                  brandTitle: s.adminConsole,
                  brandSubtitle: portalTitle,
                  brandIcon: Icons.admin_panel_settings_rounded,
                  groupLabel: s.sectionManagement,
                  selectedIndex: _selectedIndex,
                  onSelect: (i) => setState(() => _selectedIndex = i),
                  onLogout: () => auth.logout(),
                  items: [
                    SsfSidebarItem(
                      icon: Icons.storefront_outlined,
                      activeIcon: Icons.storefront_rounded,
                      label: s.navShopsItems,
                    ),
                    SsfSidebarItem(
                      icon: Icons.people_outline_rounded,
                      activeIcon: Icons.people_rounded,
                      label: s.navUsers,
                    ),
                    SsfSidebarItem(
                      icon: Icons.apartment_outlined,
                      activeIcon: Icons.apartment_rounded,
                      label: s.navDepartments,
                    ),
                    SsfSidebarItem(
                      icon: Icons.delivery_dining_outlined,
                      activeIcon: Icons.delivery_dining_rounded,
                      label: s.navOrdersDdu,
                    ),
                    SsfSidebarItem(
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: s.navSettings,
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      topBar,
                      Expanded(child: pages[_selectedIndex]),
                    ],
                  ),
                ),
              ],
            )
          : pages[_selectedIndex],
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.storefront_outlined),
                  selectedIcon: const Icon(Icons.storefront_rounded),
                  label: s.navShops,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.people_outline_rounded),
                  selectedIcon: const Icon(Icons.people_rounded),
                  label: s.navUsers,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.apartment_outlined),
                  selectedIcon: const Icon(Icons.apartment_rounded),
                  label: s.navDepartments,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.delivery_dining_outlined),
                  selectedIcon: const Icon(Icons.delivery_dining_rounded),
                  label: s.navOrdersDdu,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined),
                  selectedIcon: const Icon(Icons.settings_rounded),
                  label: s.navSettings,
                ),
              ],
            ),
    );
  }
}
