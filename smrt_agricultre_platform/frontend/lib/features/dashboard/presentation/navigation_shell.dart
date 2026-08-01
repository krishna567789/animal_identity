import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../farm_mgmt/presentation/farm_list_screen.dart';
import '../../satellite/presentation/satellite_screen.dart';
import '../../AI_detection/presentation/leaf_scanner_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import 'dashboard_screen.dart';

final selectedTabProvider = StateProvider<int>((ref) => 0);

class NavigationShell extends ConsumerWidget {
  const NavigationShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(selectedTabProvider);

    final List<Widget> screens = [
      const DashboardScreen(),
      const FarmListScreen(),
      const LeafScannerScreen(),
      const SatelliteScreen(),
      const NotificationsScreen(),
    ];

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: screens[selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black38 : Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) {
            ref.read(selectedTabProvider.notifier).state = index;
          },
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          indicatorColor: theme.colorScheme.primary.withOpacity(0.15),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          height: 70,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined, color: isDark ? Colors.white70 : Colors.black54),
              selectedIcon: Icon(Icons.dashboard, color: theme.colorScheme.primary),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined, color: isDark ? Colors.white70 : Colors.black54),
              selectedIcon: Icon(Icons.map, color: theme.colorScheme.primary),
              label: 'Farms',
            ),
            NavigationDestination(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
              ),
              selectedIcon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
              ),
              label: 'Scan',
            ),
            NavigationDestination(
              icon: Icon(Icons.satellite_alt_outlined, color: isDark ? Colors.white70 : Colors.black54),
              selectedIcon: Icon(Icons.satellite_alt, color: theme.colorScheme.primary),
              label: 'Satellite',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_outlined, color: isDark ? Colors.white70 : Colors.black54),
              selectedIcon: Icon(Icons.notifications, color: theme.colorScheme.primary),
              label: 'Alerts',
            ),
          ],
        ),
      ),
    );
  }
}
