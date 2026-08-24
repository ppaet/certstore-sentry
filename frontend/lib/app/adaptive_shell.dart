import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({required this.location, required this.child, super.key});
  final String location;
  final Widget child;

  static const paths = [
    '/dashboard',
    '/scans',
    '/certificates',
    '/findings',
    '/baselines',
    '/settings',
    '/about',
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final found = paths.indexWhere(
      (path) => location == path || location.startsWith('$path/'),
    );
    final selected = found < 0 ? 0 : found;
    final destinations = _destinations(context);
    final labels = _labels(context);
    if (width < 640) {
      final primary = destinations.take(5).toList();
      return Scaffold(
        appBar: AppBar(
          title: Text(labels[selected]),
          actions: [
            PopupMenuButton<String>(
              onSelected: context.go,
              itemBuilder: (_) => [
                PopupMenuItem(value: paths[5], child: Text(labels[5])),
                PopupMenuItem(value: paths[6], child: Text(labels[6])),
              ],
            ),
          ],
        ),
        body: SafeArea(child: child),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selected < 5 ? selected : 0,
          onDestinationSelected: (value) => context.go(paths[value]),
          destinations: primary
              .map(
                (item) => NavigationDestination(
                  icon: item.icon,
                  selectedIcon: item.selectedIcon,
                  label: labels[primary.indexOf(item)],
                ),
              )
              .toList(),
        ),
      );
    }
    if (width < 1100) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: selected,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (value) => context.go(paths[value]),
                destinations: destinations,
              ),
              const VerticalDivider(width: 1),
              Expanded(child: child),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            SizedBox(
              width: 250,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                      child: Text(
                        AppLocalizations.of(context).appName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    for (var i = 0; i < destinations.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          selected: selected == i,
                          leading: selected == i
                              ? destinations[i].selectedIcon
                              : destinations[i].icon,
                          title: destinations[i].label,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onTap: () => context.go(paths[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  List<NavigationRailDestination> _destinations(BuildContext context) {
    final labels = _labels(context);
    return [
      _destination(Icons.dashboard_outlined, Icons.dashboard, labels[0]),
      _destination(Icons.radar_outlined, Icons.radar, labels[1]),
      _destination(
        Icons.workspace_premium_outlined,
        Icons.workspace_premium,
        labels[2],
      ),
      _destination(Icons.report_outlined, Icons.report, labels[3]),
      _destination(Icons.fact_check_outlined, Icons.fact_check, labels[4]),
      _destination(Icons.settings_outlined, Icons.settings, labels[5]),
      _destination(Icons.info_outline, Icons.info, labels[6]),
    ];
  }

  List<String> _labels(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      l10n.dashboard,
      l10n.scans,
      l10n.certificates,
      l10n.findings,
      l10n.baselines,
      l10n.settings,
      l10n.about,
    ];
  }

  NavigationRailDestination _destination(
    IconData icon,
    IconData selected,
    String label,
  ) => NavigationRailDestination(
    icon: Icon(icon),
    selectedIcon: Icon(selected),
    label: Text(label),
  );
}
