import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../../features/auth/application/auth_controller.dart';

enum NotificationCategory { grades, attendance, announcements }

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.notificationsEnabled = false,
    this.notificationCategories = const {
      NotificationCategory.grades,
      NotificationCategory.attendance,
      NotificationCategory.announcements,
    },
  });

  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final Set<NotificationCategory> notificationCategories;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    Set<NotificationCategory>? notificationCategories,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    notificationCategories:
        notificationCategories ?? this.notificationCategories,
  );
}

class AppSettingsController extends AsyncNotifier<AppSettings> {
  static const _themeModeKey = 'settings.themeMode';
  static const _notificationsEnabledKey = 'settings.notificationsEnabled';
  static const _notificationCategoriesKey = 'settings.notificationCategories';

  late SharedPreferences _preferences;

  @override
  Future<AppSettings> build() async {
    _preferences = await SharedPreferences.getInstance();
    final themeModeName = _preferences.getString(_themeModeKey);
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeModeName,
      orElse: () => ThemeMode.system,
    );
    final storedCategories = _preferences.getStringList(
      _notificationCategoriesKey,
    );
    final categories = storedCategories == null
        ? NotificationCategory.values.toSet()
        : NotificationCategory.values
              .where((category) => storedCategories.contains(category.name))
              .toSet();

    return AppSettings(
      themeMode: themeMode,
      notificationsEnabled:
          _preferences.getBool(_notificationsEnabledKey) ?? false,
      notificationCategories: categories,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final saved = await _preferences.setString(_themeModeKey, mode.name);
    if (!saved) throw StateError('Could not save the selected theme.');
    state = AsyncData(_current.copyWith(themeMode: mode));
  }

  Future<bool> setNotificationsEnabled(bool enabled) async {
    final current = _current;
    if (enabled && AppConfig.useFirebase) {
      final user = ref.read(authUserProvider).value;
      if (user == null) {
        throw StateError('Sign in before enabling push notifications.');
      }
      final registered = await ref
          .read(schoolRepositoryProvider)
          .registerForPushNotifications(
            userId: user.id,
            categories: current.notificationCategories
                .map((category) => category.name)
                .toList(growable: false),
          );
      if (!registered) return false;
    } else if (!enabled && AppConfig.useFirebase) {
      final user = ref.read(authUserProvider).value;
      if (user == null) {
        throw StateError('Sign in before changing push notification settings.');
      }
      await ref
          .read(schoolRepositoryProvider)
          .unregisterFromPushNotifications(userId: user.id);
    }

    final saved = await _preferences.setBool(_notificationsEnabledKey, enabled);
    if (!saved) {
      throw StateError('Could not save notification preferences.');
    }
    state = AsyncData(current.copyWith(notificationsEnabled: enabled));
    return true;
  }

  Future<void> setNotificationCategory(
    NotificationCategory category,
    bool enabled,
  ) async {
    final current = _current;
    final categories = {...current.notificationCategories};
    if (enabled) {
      categories.add(category);
    } else {
      categories.remove(category);
    }
    if (AppConfig.useFirebase && current.notificationsEnabled) {
      final user = ref.read(authUserProvider).value;
      if (user == null) {
        throw StateError('Sign in before changing push notification settings.');
      }
      await ref
          .read(schoolRepositoryProvider)
          .updatePushNotificationCategories(
            userId: user.id,
            categories: categories.map((item) => item.name).toList(),
          );
    }
    final saved = await _preferences.setStringList(
      _notificationCategoriesKey,
      categories.map((item) => item.name).toList(),
    );
    if (!saved) {
      throw StateError('Could not save notification category preferences.');
    }
    state = AsyncData(_current.copyWith(notificationCategories: categories));
  }

  AppSettings get _current =>
      state.value ??
      (throw StateError('Settings are still loading. Try again shortly.'));
}
