import 'package:shared_preferences/shared_preferences.dart';

/// Tutorial status belongs to an account, never to the whole device.
class TutorialPreferences {
  static String key(int userId) => 'finmind.tutorial.v1.$userId';

  Future<bool> isCompleted(int userId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(key(userId)) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> complete(int userId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(key(userId), true);
    } catch (_) {
      // A local preference failure must never block access to the app.
    }
  }
}
