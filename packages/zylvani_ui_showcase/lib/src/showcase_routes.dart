import 'package:go_router/go_router.dart';

import 'design_system_page.dart';
import 'showcase_controller.dart';

/// Returns [GoRoute]s mounting the Zylvani Design System showcase at [basePath].
///
/// Any host Flutter app using `go_router` can mount the live showcase inside
/// its signed-in shell in one line:
/// ```dart
/// routes: [
///   ...zylvaniShowcaseRoutes(basePath: '/design-system'),
/// ]
/// ```
List<RouteBase> zylvaniShowcaseRoutes({
  String basePath = '/design-system',
}) {
  final normalized = basePath.endsWith('/') && basePath.length > 1
      ? basePath.substring(0, basePath.length - 1)
      : basePath;

  return [
    GoRoute(
      path: normalized,
      name: 'zylvani-design-system',
      builder: (context, state) {
        final sectionParam = state.uri.queryParameters['section'];
        final initialSection = ZylvaniShowcaseSection.fromSlug(sectionParam);
        return ZylvaniDesignSystemPage(initialSection: initialSection);
      },
      routes: [
        GoRoute(
          path: ':section',
          name: 'zylvani-design-system-section',
          builder: (context, state) {
            final section = ZylvaniShowcaseSection.fromSlug(
              state.pathParameters['section'],
            );
            return ZylvaniDesignSystemPage(initialSection: section);
          },
        ),
      ],
    ),
  ];
}
