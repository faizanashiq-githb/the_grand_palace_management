import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_language.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // ==========================================================
  // GOOGLE APPS SCRIPT URL
  // ==========================================================

  static const String googleScriptUrl =
      'https://script.google.com/macros/s/AKfycbxz-wGeZRJV6vGwjr9GOk6w52nx7dzvhmSPE_ernViNi5ZMXriq6kpqSdw9SmHrIwyJ/exec';

  // ==========================================================
  // PREMIUM GRAND PALACE UI COLORS
  //
  // Titanium / silver = main visual style.
  // Blue = normal information.
  // Red = warnings / restore actions.
  // ==========================================================

  static const Color titanium = Color(0xff68727C);
  static const Color titaniumDark = Color(0xff3E474F);
  static const Color titaniumLight = Color(0xffE8ECEF);
  static const Color titaniumVeryLight = Color(0xffF5F7F8);

  static const Color blue = Color(0xff315A9B);
  static const Color blueLight = Color(0xffEAF1FB);

  static const Color warningRed = Color(0xffC62828);
  static const Color warningRedLight = Color(0xffFDECEC);

  static const Color black = Color(0xff202428);
  static const Color grey = Color(0xff737A80);
  static const Color border = Color(0xffD9DEE2);
  static const Color white = Colors.white;

  // ==========================================================
  // STATE
  // ==========================================================

  String selectedLanguage = 'English';

  bool isBackupRunning = false;

  String? lastBackupName;

  DateTime? lastBackupDate;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    loadLanguage();
  }

  // ==========================================================
  // LOAD LANGUAGE
  // ==========================================================

  Future<void> loadLanguage() async {
    await AppLanguage.load();

    if (!mounted) {
      return;
    }

    setState(() {
      selectedLanguage = AppLanguage.savedLanguageName;
    });
  }

  // ==========================================================
  // SAVE LANGUAGE
  //
  // Kept for compatibility with the rest of the screen.
  // The language dialog below uses the safer two-step method.
  // ==========================================================

  Future<void> saveLanguage(String language) async {
    await AppLanguage.setLanguage(language);

    if (!mounted) {
      return;
    }

    setState(() {
      selectedLanguage = language;
    });
  }

  // ==========================================================
  // LANGUAGE DISPLAY
  // ==========================================================

  String getLanguageDisplay() {
    return AppLanguage.displayLanguage;
  }

  // ==========================================================
  // LANGUAGE DIALOG
  //
  // IMPORTANT:
  //
  // We first save the selected language.
  //
  // Then we CLOSE the dialog.
  //
  // Only after the dialog has closed do we rebuild MaterialApp
  // by changing AppLanguage.notifier.
  //
  // This prevents Flutter's overlay/dependency assertion that
  // was causing the red error screen.
  // ==========================================================

  Future<void> showLanguageDialog() async {
    String temporaryLanguage = selectedLanguage;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogInnerContext, setDialogState) {
            return AlertDialog(
              title: const Text('Choose Language'),

              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ==================================================
                  // ENGLISH
                  // ==================================================
                  RadioListTile<String>(
                    value: 'English',
                    groupValue: temporaryLanguage,
                    title: const Text('English'),
                    subtitle: const Text('English language'),
                    secondary: const Text(
                      '🇬🇧',
                      style: TextStyle(fontSize: 24),
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        temporaryLanguage = value;
                      });
                    },
                  ),

                  // ==================================================
                  // HINDI
                  // ==================================================
                  RadioListTile<String>(
                    value: 'Hindi',
                    groupValue: temporaryLanguage,
                    title: const Text('हिन्दी'),
                    subtitle: const Text('Hindi language'),
                    secondary: const Text(
                      '🇮🇳',
                      style: TextStyle(fontSize: 24),
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        temporaryLanguage = value;
                      });
                    },
                  ),
                ],
              ),

              // ====================================================
              // ACTIONS
              // ====================================================
              actions: [
                // ==================================================
                // CANCEL
                // ==================================================
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('CANCEL'),
                ),

                // ==================================================
                // SAVE
                // ==================================================
                ElevatedButton(
                  onPressed: () async {
                    // ----------------------------------------------
                    // STEP 1
                    // Save preference WITHOUT rebuilding MaterialApp
                    // ----------------------------------------------

                    await AppLanguage.saveLanguageOnly(temporaryLanguage);

                    // ----------------------------------------------
                    // STEP 2
                    // Close dialog first
                    // ----------------------------------------------

                    if (!dialogContext.mounted) {
                      return;
                    }

                    Navigator.pop(dialogContext);

                    // ----------------------------------------------
                    // STEP 3
                    // Give Flutter time to remove the dialog overlay
                    // ----------------------------------------------

                    await Future<void>.delayed(
                      const Duration(milliseconds: 150),
                    );

                    // ----------------------------------------------
                    // STEP 4
                    // Apply language only after dialog is gone
                    // ----------------------------------------------

                    if (!mounted) {
                      return;
                    }

                    AppLanguage.applyLanguage(temporaryLanguage);

                    // ----------------------------------------------
                    // STEP 5
                    // Update this screen's saved language state
                    // ----------------------------------------------

                    if (!mounted) {
                      return;
                    }

                    setState(() {
                      selectedLanguage = temporaryLanguage;
                    });

                    // ----------------------------------------------
                    // STEP 6
                    // Show confirmation
                    // ----------------------------------------------

                    if (!mounted) {
                      return;
                    }

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          temporaryLanguage == 'Hindi'
                              ? 'भाषा हिन्दी में सेट की गई।'
                              : 'Language set to English.',
                        ),
                      ),
                    );
                  },
                  child: const Text('SAVE'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================================
  // SETTING TILE
  // ==========================================================

  Widget settingTile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool warning = false,
  }) {
    final iconColor = warning ? warningRed : blue;

    final iconBackground = warning ? warningRedLight : blueLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: warning ? warningRed.withValues(alpha: 0.20) : border,
        ),
        boxShadow: [
          BoxShadow(
            color: black.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 23),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: black,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: grey, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                Icon(Icons.chevron_right_rounded, color: titanium, size: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // INFORMATION ROW
  // ==========================================================

  Widget infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              title,
              style: const TextStyle(color: grey, fontWeight: FontWeight.w500),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: black, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // DATE FORMAT
  // ==========================================================

  String formatDateTime(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) {
      return value;
    }

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}  '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  // ==========================================================
  // CHANGE PASSWORD
  // ==========================================================

  Future<void> showChangePasswordDialog() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getString('logged_in_user_id') ?? '';

    if (userId.isEmpty) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No logged-in user was found. Please log in again.'),
        ),
      );

      return;
    }

    final currentPasswordController = TextEditingController();

    final newPasswordController = TextEditingController();

    final confirmPasswordController = TextEditingController();

    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool changing = false;

    String? error;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !changing,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogInnerContext, setDialogState) {
              Future<void> changePassword() async {
                final currentPassword = currentPasswordController.text;

                final newPassword = newPasswordController.text;

                final confirmPassword = confirmPasswordController.text;

                setDialogState(() {
                  error = null;
                });

                if (currentPassword.isEmpty) {
                  setDialogState(() {
                    error = 'Please enter your current password.';
                  });
                  return;
                }

                if (newPassword.isEmpty) {
                  setDialogState(() {
                    error = 'Please enter a new password.';
                  });
                  return;
                }

                if (newPassword.length < 6) {
                  setDialogState(() {
                    error = 'New password must be at least 6 characters.';
                  });
                  return;
                }

                if (confirmPassword.isEmpty) {
                  setDialogState(() {
                    error = 'Please confirm your new password.';
                  });
                  return;
                }

                if (newPassword != confirmPassword) {
                  setDialogState(() {
                    error = 'New password and confirmation do not match.';
                  });
                  return;
                }

                if (currentPassword == newPassword) {
                  setDialogState(() {
                    error =
                        'New password must be different from the current password.';
                  });
                  return;
                }

                setDialogState(() {
                  changing = true;
                });

                try {
                  final uri = Uri.parse(googleScriptUrl).replace(
                    queryParameters: {
                      'action': 'change_password',
                      'userId': userId,
                      'currentPassword': currentPassword,
                      'newPassword': newPassword,
                      '_t': DateTime.now().millisecondsSinceEpoch.toString(),
                    },
                  );

                  final response = await http
                      .get(uri, headers: const {'Accept': 'application/json'})
                      .timeout(const Duration(seconds: 30));

                  if (response.statusCode != 200) {
                    throw Exception(
                      'Server returned HTTP ${response.statusCode}.',
                    );
                  }

                  final decoded = jsonDecode(response.body);

                  if (decoded is! Map || decoded['success'] != true) {
                    setDialogState(() {
                      error = decoded is Map
                          ? decoded['message']?.toString() ??
                                'Password change failed.'
                          : 'Invalid server response.';

                      changing = false;
                    });

                    return;
                  }

                  if (!dialogContext.mounted) {
                    return;
                  }

                  Navigator.pop(dialogContext);

                  if (!mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Password changed successfully.'),
                    ),
                  );
                } catch (_) {
                  if (!dialogContext.mounted) {
                    return;
                  }

                  setDialogState(() {
                    error =
                        'Could not connect to the server. Please try again.';
                    changing = false;
                  });
                }
              }

              return AlertDialog(
                title: const Text('Change Password'),

                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: currentPasswordController,
                        obscureText: obscureCurrent,
                        enabled: !changing,
                        decoration: InputDecoration(
                          labelText: 'Current Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: changing
                                ? null
                                : () {
                                    setDialogState(() {
                                      obscureCurrent = !obscureCurrent;
                                    });
                                  },
                            icon: Icon(
                              obscureCurrent
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: newPasswordController,
                        obscureText: obscureNew,
                        enabled: !changing,
                        decoration: InputDecoration(
                          labelText: 'New Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            onPressed: changing
                                ? null
                                : () {
                                    setDialogState(() {
                                      obscureNew = !obscureNew;
                                    });
                                  },
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: confirmPasswordController,
                        obscureText: obscureConfirm,
                        enabled: !changing,
                        decoration: InputDecoration(
                          labelText: 'Confirm New Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            onPressed: changing
                                ? null
                                : () {
                                    setDialogState(() {
                                      obscureConfirm = !obscureConfirm;
                                    });
                                  },
                            icon: Icon(
                              obscureConfirm
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                      ),

                      if (error != null) ...[
                        const SizedBox(height: 12),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: warningRedLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: warningRed.withValues(alpha: 0.20),
                            ),
                          ),
                          child: Text(
                            error!,
                            style: const TextStyle(color: warningRed),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                actions: [
                  TextButton(
                    onPressed: changing
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                    child: const Text('CANCEL'),
                  ),

                  ElevatedButton(
                    onPressed: changing ? null : changePassword,
                    child: changing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('CHANGE PASSWORD'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      currentPasswordController.dispose();
      newPasswordController.dispose();
      confirmPasswordController.dispose();
    }
  }

  // ==========================================================
  // CREATE BACKUP
  // ==========================================================

  Future<void> createBackup() async {
    if (isBackupRunning) {
      return;
    }

    setState(() {
      isBackupRunning = true;
    });

    try {
      final uri = Uri.parse(
        googleScriptUrl,
      ).replace(queryParameters: const {'action': 'create_backup'});

      final response = await http.get(
        uri,
        headers: const {'Accept': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Server returned HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map || decoded['success'] != true) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? 'Backup failed.'
              : 'Invalid server response.',
        );
      }

      final backup = decoded['backup'];

      if (!mounted) {
        return;
      }

      setState(() {
        isBackupRunning = false;

        if (backup is Map) {
          lastBackupName = backup['fileName']?.toString();

          final createdAt = backup['createdAt']?.toString();

          if (createdAt != null) {
            lastBackupDate = DateTime.tryParse(createdAt);
          }
        }
      });

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 10),
                Expanded(child: Text('Backup Created')),
              ],
            ),
            content: const Text(
              'Your complete Grand Palace data backup has been created in Google Drive.',
            ),
            actions: [
              if (backup is Map && backup['url'] != null)
                TextButton.icon(
                  onPressed: () async {
                    final url = Uri.tryParse(backup['url'].toString());

                    if (url != null) {
                      await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('OPEN BACKUP'),
                ),

              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('DONE'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isBackupRunning = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not create backup: $error'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // ==========================================================
  // GET BACKUPS
  // ==========================================================

  Future<List<Map<String, dynamic>>> getBackups() async {
    final uri = Uri.parse('$googleScriptUrl?action=get_backups');

    final response = await http.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw Exception('Server returned HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map || decoded['success'] != true) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Could not load backups.'
            : 'Invalid server response.',
      );
    }

    final raw = decoded['backups'];

    if (raw is! List) {
      return [];
    }

    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // ==========================================================
  // RESTORE BACKUP
  // ==========================================================

  Future<void> restoreBackup(Map<String, dynamic> backup) async {
    final fileId = backup['fileId']?.toString() ?? '';

    if (fileId.isEmpty) {
      throw Exception('Invalid backup file.');
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Restore Backup?'),

          content: const Text(
            'WARNING\n\n'
            'Restoring this backup will replace the current Bookings, Vendors, VendorHistory and PaymentHistory data in Google Sheets with the selected backup.\n\n'
            'This cannot be undone unless you have another backup.\n\n'
            'Are you sure you want to continue?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('CANCEL'),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: warningRed,
                foregroundColor: white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('RESTORE'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      isBackupRunning = true;
    });

    try {
      final uri = Uri.parse(googleScriptUrl).replace(
        queryParameters: {'action': 'restore_backup', 'fileId': fileId},
      );

      final response = await http.get(
        uri,
        headers: const {'Accept': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Server returned HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map || decoded['success'] != true) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? 'Restore failed.'
              : 'Invalid server response.',
        );
      }

      if (!mounted) {
        return;
      }

      setState(() {
        isBackupRunning = false;
      });

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 10),
                Expanded(child: Text('Restore Complete')),
              ],
            ),
            content: const Text(
              'The selected backup has been restored successfully.\n\nRefresh the app screens to see the restored data.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('DONE'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isBackupRunning = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not restore backup: $error'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // ==========================================================
  // BACKUP / RESTORE DIALOG
  // ==========================================================

  Future<void> showBackupRestore() async {
    try {
      final backups = await getBackups();

      if (!mounted) {
        return;
      }

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Backup & Restore'),

            content: SizedBox(
              width: 520,
              child: backups.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'No backups found yet.\n\n'
                        'Create your first backup using the button below.',
                      ),
                    )
                  : SizedBox(
                      height: 360,
                      child: ListView.separated(
                        itemCount: backups.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final backup = backups[index];

                          final fileName =
                              backup['fileName']?.toString() ?? 'Backup';

                          final createdAt =
                              backup['createdAt']?.toString() ?? '';

                          final isLatest = index == 0;

                          return Container(
                            decoration: BoxDecoration(
                              color: white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: border),
                            ),
                            child: ListTile(
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: blueLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.backup, color: blue),
                              ),

                              title: Text(
                                fileName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              subtitle: Text(
                                '${formatDateTime(createdAt)}'
                                '${isLatest ? '  •  LATEST' : ''}',
                              ),

                              trailing: IconButton(
                                tooltip: 'Restore this backup',
                                icon: const Icon(
                                  Icons.restore,
                                  color: warningRed,
                                ),
                                onPressed: () async {
                                  Navigator.pop(dialogContext);

                                  await restoreBackup(backup);
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('CLOSE'),
              ),

              ElevatedButton.icon(
                onPressed: isBackupRunning
                    ? null
                    : () async {
                        Navigator.pop(dialogContext);

                        await createBackup();
                      },
                icon: const Icon(Icons.backup),
                label: const Text('CREATE BACKUP'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not load backups: $error')));
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: titaniumVeryLight,

      appBar: AppBar(
        backgroundColor: white,
        foregroundColor: black,
        elevation: 0,
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // PAGE HEADER
            // ==================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: black,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: black.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: titaniumDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: titaniumLight.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Icon(Icons.settings, color: white, size: 28),
                  ),

                  const SizedBox(width: 15),

                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Settings',
                          style: TextStyle(
                            color: white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Manage your Grand Palace application',
                          style: TextStyle(
                            color: Color(0xffC8CDD1),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ==================================================
            // BUSINESS INFORMATION
            // ==================================================
            const Text(
              'Business Information',
              style: TextStyle(
                color: black,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
                boxShadow: [
                  BoxShadow(
                    color: black.withValues(alpha: 0.045),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/grand_palace_logo.png',
                    height: 90,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'THE GRAND PALACE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: black,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Guest House Management',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: grey, fontSize: 13),
                  ),

                  const SizedBox(height: 22),

                  Container(height: 1, color: border),

                  const SizedBox(height: 18),

                  infoRow('Business', 'The Grand Palace'),

                  infoRow('Rooms', '22'),

                  infoRow('System', 'Guest House Management'),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ==================================================
            // APPLICATION
            // ==================================================
            const Text(
              'Application',
              style: TextStyle(
                color: black,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 12),

            settingTile(
              context,
              Icons.business_outlined,
              'Business Details',
              'View business information',
              () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Business Details'),
                    content: const Text(
                      'THE GRAND PALACE\n\n'
                      'Guest House Management System\n\n'
                      '22 Rooms',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              },
            ),

            settingTile(
              context,
              Icons.receipt_long_outlined,
              'Receipt Settings',
              'Receipt and PDF information',
              () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Receipt Settings'),
                    content: const Text(
                      'Receipts use the Grand Palace logo and business information.\n\n'
                      'Manager/proprietor name is not displayed.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              },
            ),

            settingTile(
              context,
              Icons.cloud_outlined,
              'Google Sheets',
              'Booking database connection',
              () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Google Sheets'),
                    content: const Text(
                      'Your booking system is connected to Google Sheets.\n\n'
                      'Bookings, edits, deletions, vendors and payment history are synchronized with the database.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              },
            ),

            // ==================================================
            // LANGUAGE
            // ==================================================
            settingTile(
              context,
              Icons.language_outlined,
              'Language',
              'Current language: ${getLanguageDisplay()}',
              showLanguageDialog,
            ),

            // ==================================================
            // CHANGE PASSWORD
            // ==================================================
            settingTile(
              context,
              Icons.lock_reset_outlined,
              'Change Password',
              'Change password for the currently logged-in user',
              showChangePasswordDialog,
            ),

            // ==================================================
            // BACKUP & RESTORE
            // ==================================================
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
                boxShadow: [
                  BoxShadow(
                    color: black.withValues(alpha: 0.045),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),

                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: blueLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.backup_outlined, color: blue),
                ),

                title: const Text(
                  'Backup & Restore',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),

                subtitle: Text(
                  lastBackupName == null
                      ? 'Create and restore complete app backups'
                      : 'Last backup: $lastBackupName',
                ),

                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: titanium,
                ),

                onTap: isBackupRunning ? null : showBackupRestore,
              ),
            ),

            const SizedBox(height: 4),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isBackupRunning ? null : createBackup,

                icon: isBackupRunning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: white,
                        ),
                      )
                    : const Icon(Icons.backup),

                label: Text(
                  isBackupRunning ? 'CREATING BACKUP...' : 'CREATE BACKUP NOW',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ==================================================
            // ABOUT APP
            // ==================================================
            settingTile(
              context,
              Icons.info_outline_rounded,
              'About App',
              'Application information',
              () {
                showAboutDialog(
                  context: context,
                  applicationName: 'The Grand Palace Management',
                  applicationVersion: '1.0.0',
                  applicationIcon: Image.asset(
                    'assets/images/grand_palace_logo.png',
                    width: 55,
                    height: 55,
                  ),
                  children: const [
                    Text('Guest House Management System for The Grand Palace.'),
                  ],
                );
              },
            ),

            const SizedBox(height: 25),

            // ==================================================
            // FOOTER
            // ==================================================
            Center(
              child: Column(
                children: [
                  Container(
                    width: 45,
                    height: 3,
                    decoration: BoxDecoration(
                      color: titanium,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'THE GRAND PALACE MANAGEMENT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: titaniumDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Text(
                    'Version 1.0.0',
                    style: TextStyle(color: grey, fontSize: 11),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
