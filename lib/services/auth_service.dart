import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String loggedInUserIdKey = 'logged_in_user_id';
  static const String loggedInUserNameKey = 'logged_in_user_name';
  static const String sessionTokenKey = 'session_token';

  // ==========================================================
  // CHECK IF USER IS LOGGED IN
  // ==========================================================

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getString(loggedInUserIdKey) ?? '';

    return userId.trim().isNotEmpty;
  }

  // ==========================================================
  // GET LOGGED-IN USER ID
  // ==========================================================

  static Future<String> getUserId() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(loggedInUserIdKey) ?? '';
  }

  // ==========================================================
  // GET LOGGED-IN USER NAME
  // ==========================================================

  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(loggedInUserNameKey) ?? '';
  }

  // ==========================================================
  // SAVE LOGIN SESSION
  // ==========================================================

  static Future<void> saveLoginSession({
    required String userId,
    String userName = '',
    String sessionToken = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(loggedInUserIdKey, userId.trim());

    await prefs.setString(loggedInUserNameKey, userName);

    if (sessionToken.trim().isNotEmpty) {
      await prefs.setString(sessionTokenKey, sessionToken);
    }
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(loggedInUserIdKey);
    await prefs.remove(loggedInUserNameKey);
    await prefs.remove(sessionTokenKey);

    // Also remove the old remember-me data so the next login
    // starts cleanly.
    await prefs.remove('remembered_user_id');
    await prefs.remove('remember_me');
  }
}
