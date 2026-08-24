import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/about/about_page.dart';
import '../features/baselines/baselines_page.dart';
import '../features/certificates/certificate_detail_page.dart';
import '../features/certificates/certificates_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/findings/findings_page.dart';
import '../features/scans/scans_page.dart';
import '../features/settings/settings_page.dart';
import 'adaptive_shell.dart';

final routerProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: '/dashboard',
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AdaptiveShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, _) => const DashboardPage()),
          GoRoute(path: '/scans', builder: (_, _) => const ScansPage()),
          GoRoute(
            path: '/certificates',
            builder: (_, _) => const CertificatesPage(),
            routes: [
              GoRoute(
                path: ':fingerprint',
                builder: (_, state) => CertificateDetailPage(
                  fingerprint: state.pathParameters['fingerprint']!,
                ),
              ),
            ],
          ),
          GoRoute(path: '/findings', builder: (_, _) => const FindingsPage()),
          GoRoute(path: '/baselines', builder: (_, _) => const BaselinesPage()),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
          GoRoute(path: '/about', builder: (_, _) => const AboutPage()),
        ],
      ),
    ],
  ),
);
