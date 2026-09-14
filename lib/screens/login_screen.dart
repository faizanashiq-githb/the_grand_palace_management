import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'dashboard_screen.dart';
import 'trace_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ==========================================================
  // GOOGLE APPS SCRIPT URL
  // ==========================================================

  static const String googleScriptUrl =
      'https://script.google.com/macros/s/AKfycbxz-wGeZRJV6vGwjr9GOk6w52nx7dzvhmSPE_ernViNi5ZMXriq6kpqSdw9SmHrIwyJ/exec';

  // ==========================================================
  // CONTROLLERS
  // ==========================================================

  final TextEditingController userIdController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  // ==========================================================
  // STATE
  // ==========================================================

  bool rememberMe = true;
  bool isLoading = false;
  bool obscurePassword = true;

  String? errorMessage;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    loadRememberedUser();
  }

  // ==========================================================
  // LOAD REMEMBERED USER
  // ==========================================================

  Future<void> loadRememberedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final rememberedUserId = prefs.getString('remembered_user_id') ?? '';

      final savedRememberMe = prefs.getBool('remember_me') ?? true;

      if (!mounted) {
        return;
      }

      setState(() {
        rememberMe = savedRememberMe;
        userIdController.text = rememberedUserId;
      });
    } catch (_) {
      // Remembered user is optional.
      // Never block login because of this.
    }
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  Future<void> login() async {
    if (isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();

    final String userId = userIdController.text.trim();

    final String password = passwordController.text;

    // ========================================================
    // VALIDATION
    // ========================================================

    if (userId.isEmpty) {
      setState(() {
        errorMessage = 'Please enter your User ID.';
      });
      return;
    }

    if (password.isEmpty) {
      setState(() {
        errorMessage = 'Please enter your password.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      Map<String, dynamic>? decoded;

      Exception? lastException;

      // ======================================================
      // LOGIN ATTEMPTS
      // ======================================================

      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          final uri = Uri.parse(googleScriptUrl).replace(
            queryParameters: {
              'action': 'login',
              'userId': userId,
              'password': password,
              '_t': DateTime.now().millisecondsSinceEpoch.toString(),
            },
          );

          final response = await http
              .get(
                uri,
                headers: const {
                  'Accept': 'application/json',
                  'Cache-Control': 'no-cache',
                  'Pragma': 'no-cache',
                },
              )
              .timeout(const Duration(seconds: 30));

          // ==================================================
          // HTTP STATUS
          // ==================================================

          if (response.statusCode != 200) {
            lastException = Exception(
              'Server returned HTTP ${response.statusCode}.',
            );

            if (attempt == 0) {
              await Future<void>.delayed(const Duration(milliseconds: 500));
              continue;
            }

            break;
          }

          // ==================================================
          // RESPONSE BODY
          // ==================================================

          final String body = response.body.trim();

          if (body.isEmpty) {
            lastException = Exception('The server returned an empty response.');

            if (attempt == 0) {
              await Future<void>.delayed(const Duration(milliseconds: 500));
              continue;
            }

            break;
          }

          // ==================================================
          // DECODE JSON
          // ==================================================

          final dynamic parsed = jsonDecode(body);

          if (parsed is! Map) {
            lastException = Exception(
              'The server returned an invalid response.',
            );

            if (attempt == 0) {
              await Future<void>.delayed(const Duration(milliseconds: 500));
              continue;
            }

            break;
          }

          decoded = Map<String, dynamic>.from(parsed);

          break;
        }
        // ====================================================
        // HTTP CLIENT ERROR
        // ====================================================
        on http.ClientException catch (error) {
          lastException = Exception('Could not reach the server: $error');

          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }

          break;
        }
        // ====================================================
        // TIMEOUT
        // ====================================================
        on TimeoutException catch (_) {
          lastException = Exception(
            'The server took too long to respond. Please try again.',
          );

          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }

          break;
        }
        // ====================================================
        // INVALID JSON
        // ====================================================
        on FormatException catch (_) {
          lastException = Exception('The server returned an invalid response.');

          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }

          break;
        }
      }

      // ======================================================
      // NO VALID SERVER RESPONSE
      // ======================================================

      if (decoded == null) {
        throw lastException ??
            Exception('No valid response was received from the server.');
      }

      // ======================================================
      // SERVER LOGIN RESULT
      // ======================================================

      final bool success = decoded['success'] == true;

      // ======================================================
      // LOGIN FAILED
      // ======================================================

      if (!success) {
        if (!mounted) {
          return;
        }

        final String? serverMessage = decoded['message']?.toString().trim();

        setState(() {
          errorMessage = serverMessage != null && serverMessage.isNotEmpty
              ? serverMessage
              : 'Invalid User ID or password.';

          isLoading = false;
        });

        return;
      }

      // ======================================================
      // USER INFORMATION
      // ======================================================

      final Map<String, dynamic> user = decoded['user'] is Map
          ? Map<String, dynamic>.from(decoded['user'] as Map)
          : <String, dynamic>{};

      final String returnedUserId = user['userId']?.toString().trim() ?? '';

      final String loggedInUserId = returnedUserId.isNotEmpty
          ? returnedUserId
          : userId;

      final String loggedInUserName = user['userName']?.toString() ?? '';

      // ======================================================
      // SESSION TOKEN
      // ======================================================

      final String sessionToken = user['sessionToken']?.toString().trim() ?? '';

      if (sessionToken.isEmpty) {
        throw Exception(
          'Login succeeded, but the security session token was not received.',
        );
      }

      // ======================================================
      // SAVE SESSION
      // ======================================================

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('logged_in_user_id', loggedInUserId);

      await prefs.setString('logged_in_user_name', loggedInUserName);

      await prefs.setString('session_token', sessionToken);

      await prefs.setBool('remember_me', rememberMe);

      // ======================================================
      // REMEMBER USER ID
      // ======================================================

      if (rememberMe) {
        await prefs.setString('remembered_user_id', loggedInUserId);
      } else {
        await prefs.remove('remembered_user_id');
      }

      if (!mounted) {
        return;
      }

      // ======================================================
      // ROLE ROUTING
      //
      // TRACE:
      // GrandPalace_Trace
      // -> TraceDashboardScreen
      //
      // OFFICIAL:
      // GrandPalace_Official
      // -> DashboardScreen
      //
      // MANAGER:
      // GrandPalace_Manager
      // -> DashboardScreen
      // ======================================================

      if (loggedInUserId == 'GrandPalace_Trace') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const TraceDashboardScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }

      String message = error.toString();

      if (message.startsWith('Exception: ')) {
        message = message.substring('Exception: '.length);
      }

      setState(() {
        errorMessage = message.isEmpty
            ? 'Login failed. Please try again.'
            : message;

        isLoading = false;
      });
    }
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    userIdController.dispose();
    passwordController.dispose();

    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xffFDF3F6),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,

                children: [
                  // ==================================================
                  // TOP LOGO
                  // ==================================================
                  Image.asset(
                    'assets/images/grand_palace_logo.png',
                    width: 250,
                    height: 150,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 8),

                  // ==================================================
                  // GRAND PALACE NAME
                  // ==================================================
                  Text(
                    'The Grand Palace',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xffB83F68),
                      letterSpacing: 0.3,
                      fontFamily: theme.textTheme.titleLarge?.fontFamily,
                    ),
                  ),

                  const SizedBox(height: 3),

                  const Text(
                    'Guest House',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Color(0xff777174),
                      letterSpacing: 2.0,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ==================================================
                  // LOGIN CARD
                  // ==================================================
                  Container(
                    width: double.infinity,

                    padding: const EdgeInsets.fromLTRB(22, 25, 22, 24),

                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius: BorderRadius.circular(24),

                      border: Border.all(
                        color: const Color(0xffE8DCE2),
                        width: 0.8,
                      ),

                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xffB83F68,
                          ).withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        // ==========================================
                        // WELCOME
                        // ==========================================
                        const Center(
                          child: Text(
                            'Welcome Back',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Color(0xff211C1F),
                            ),
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Center(
                          child: Text(
                            'Sign in to continue',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xff777174),
                            ),
                          ),
                        ),

                        const SizedBox(height: 25),

                        // ==========================================
                        // USER ID
                        // ==========================================
                        const Text(
                          'User ID',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff302A2E),
                          ),
                        ),

                        const SizedBox(height: 7),

                        TextField(
                          controller: userIdController,
                          enabled: !isLoading,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Enter your User ID',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // ==========================================
                        // PASSWORD
                        // ==========================================
                        const Text(
                          'Password',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff302A2E),
                          ),
                        ),

                        const SizedBox(height: 7),

                        TextField(
                          controller: passwordController,
                          enabled: !isLoading,
                          obscureText: obscurePassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (!isLoading) {
                              login();
                            }
                          },
                          decoration: InputDecoration(
                            hintText: 'Enter your password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        obscurePassword = !obscurePassword;
                                      });
                                    },
                              icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // ==========================================
                        // REMEMBER ME
                        // ==========================================
                        Row(
                          children: [
                            Checkbox(
                              value: rememberMe,
                              onChanged: isLoading
                                  ? null
                                  : (value) {
                                      setState(() {
                                        rememberMe = value ?? false;
                                      });
                                    },
                            ),

                            const Expanded(
                              child: Text(
                                'Remember Me',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xff302A2E),
                                ),
                              ),
                            ),
                          ],
                        ),

                        // ==========================================
                        // ERROR
                        // ==========================================
                        if (errorMessage != null) ...[
                          const SizedBox(height: 8),

                          Container(
                            width: double.infinity,

                            padding: const EdgeInsets.all(12),

                            decoration: BoxDecoration(
                              color: const Color(
                                0xffB3261E,
                              ).withValues(alpha: 0.07),

                              borderRadius: BorderRadius.circular(12),

                              border: Border.all(
                                color: const Color(
                                  0xffB3261E,
                                ).withValues(alpha: 0.15),
                              ),
                            ),

                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Color(0xffB3261E),
                                  size: 20,
                                ),

                                const SizedBox(width: 9),

                                Expanded(
                                  child: Text(
                                    errorMessage!,
                                    style: const TextStyle(
                                      color: Color(0xffB3261E),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 22),

                        // ==========================================
                        // LOGIN BUTTON
                        // ==========================================
                        SizedBox(
                          width: double.infinity,
                          height: 54,

                          child: ElevatedButton(
                            onPressed: isLoading ? null : login,

                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xffB83F68),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xffE8B6C4),
                              disabledForegroundColor: const Color(0xff777174),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),

                            child: isLoading
                                ? const SizedBox(
                                    width: 23,
                                    height: 23,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'LOGIN',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ==================================================
                  // FOOTER
                  // ==================================================
                  const Text(
                    'The Grand Palace Management',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Color(0xff9A9499),
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(height: 7),

                  const Text(
                    'Version 1.0',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Color(0xffB0AAAE)),
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
