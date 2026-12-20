import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';

/// Stores lightweight local UI preferences via [SharedPreferences].
class PreferencesService {
  Future<String?> getLastSelectedUpiApp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefLastSelectedUpiApp);
  }

  Future<void> setLastSelectedUpiApp(String packageName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefLastSelectedUpiApp, packageName);
  }

  Future<String?> getLastCategoryId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefLastCategoryId);
  }

  Future<void> setLastCategoryId(String categoryId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefLastCategoryId, categoryId);
  }
}
