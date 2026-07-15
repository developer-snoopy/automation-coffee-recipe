import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_scope.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  static const _destinations = <_Destination>[
    _Destination('/', '홈', Icons.home_outlined, Icons.home),
    _Destination('/beans', '원두', Icons.coffee_outlined, Icons.coffee),
    _Destination('/preferences', '취향', Icons.radar_outlined, Icons.radar),
    _Destination('/history', '기록', Icons.history_outlined, Icons.history),
    _Destination('/settings', '설정', Icons.settings_outlined, Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final index = _selectedIndex;
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 960;

    final content = Scaffold(
      appBar: AppBar(
        title: Text(_destinations[index].label),
        centerTitle: false,
        actions: [
          if (controller.isDemo)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Tooltip(
                message: 'Firebase 환경 변수를 설정하면 운영 모드로 전환됩니다.',
                child: Chip(
                  avatar: const Icon(Icons.science_outlined, size: 18),
                  label: const Text('로컬 데모'),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
        ],
      ),
      body: child,
      bottomNavigationBar: useRail
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (value) =>
                  context.go(_destinations[value].path),
              destinations: [
                for (final destination in _destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: destination.label,
                  ),
              ],
            ),
    );

    if (!useRail) return content;
    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            child: NavigationRail(
              extended: width >= 1240,
              selectedIndex: index,
              onDestinationSelected: (value) =>
                  context.go(_destinations[value].path),
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
                child: width >= 1240
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_cafe, size: 30),
                          SizedBox(width: 12),
                          Text(
                            'BrewMate',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      )
                    : const Icon(Icons.local_cafe, size: 30),
              ),
              destinations: [
                for (final destination in _destinations)
                  NavigationRailDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: Text(destination.label),
                  ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: content),
        ],
      ),
    );
  }

  int get _selectedIndex {
    for (var index = 1; index < _destinations.length; index++) {
      if (location.startsWith(_destinations[index].path)) return index;
    }
    return 0;
  }
}

class _Destination {
  const _Destination(this.path, this.label, this.icon, this.selectedIcon);

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
