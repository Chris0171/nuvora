import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, UserSettings>(
      SettingsController.new,
    );

final userSettingsProvider = settingsControllerProvider;
