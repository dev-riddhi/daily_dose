import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const _keyPreferredCategories = 'preferred_categories';
  static const _keyOnboardingComplete = 'onboarding_complete';

  Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingComplete) ?? false;
  }

  Future<List<String>> getPreferredCategories() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyPreferredCategories) ?? const [];
  }

  Future<void> setPreferredCategories(List<String> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyPreferredCategories, categories);
    await prefs.setBool(_keyOnboardingComplete, true);
  }

  Future<void> clearPreferredCategories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPreferredCategories);
    await prefs.remove(_keyOnboardingComplete);
  }
}

