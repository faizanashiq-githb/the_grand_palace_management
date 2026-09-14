import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GrandPalaceRole { manager, official, trace, unknown }

class GrandPalaceRoleService {
  static const String loggedInUserIdKey = 'logged_in_user_id';

  static GrandPalaceRole roleFromUserId(String userId) {
    switch (userId.trim()) {
      case 'GrandPalace_Manager':
        return GrandPalaceRole.manager;
      case 'GrandPalace_Official':
        return GrandPalaceRole.official;
      case 'GrandPalace_Trace':
        return GrandPalaceRole.trace;
      default:
        return GrandPalaceRole.unknown;
    }
  }

  static Future<String> currentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(loggedInUserIdKey) ?? '';
  }

  static Future<GrandPalaceRole> currentRole() async {
    return roleFromUserId(await currentUserId());
  }

  static bool isTrace(String userId) =>
      roleFromUserId(userId) == GrandPalaceRole.trace;

  static bool canEdit(GrandPalaceRole role) => role != GrandPalaceRole.trace;

  static bool canChangePasswordFor(
    GrandPalaceRole loggedInRole,
    String targetUserId,
  ) {
    if (loggedInRole == GrandPalaceRole.trace) {
      return targetUserId == 'GrandPalace_Trace';
    }
    return true;
  }
}

class TraceLockedControl extends StatelessWidget {
  final Widget child;

  const TraceLockedControl({super.key, required this.child});

  void _show(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: Colors.red),
            SizedBox(width: 10),
            Expanded(child: Text('Not Allowed')),
          ],
        ),
        content: const Text(
          'This action is restricted for the Trace account.\n\n'
          'CONFIDENTIAL',
          style: TextStyle(fontWeight: FontWeight.w600, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _show(context),
      child: Opacity(
        opacity: 0.42,
        child: Stack(
          children: [
            IgnorePointer(child: child),
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  size: 14,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
