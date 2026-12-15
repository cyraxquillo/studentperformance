import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' as material;

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/settings/app_settings.dart';
import 'routing/app_router.dart';

class StudentPerformancePortalApp extends ConsumerWidget {
  const StudentPerformancePortalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(appSettingsProvider);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        return MaterialApp.router(
          title: 'Student Performance Portal',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            _adaptDynamic(lightDynamic, PortalColors.lightScheme),
          ),
          darkTheme: AppTheme.dark(
            _adaptDynamic(darkDynamic, PortalColors.darkScheme),
          ),
          themeMode: settings.value?.themeMode ?? ThemeMode.system,
          routerConfig: router,
        );
      },
    );
  }

  ColorScheme _adaptDynamic(
    material.ColorScheme? dynamicScheme,
    ColorScheme fallback,
  ) {
    if (dynamicScheme == null) return fallback;
    return ColorScheme.fromSeed(
      seedColor: dynamicScheme.primary,
      brightness: dynamicScheme.brightness,
    );
  }
}
