import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'dashboard_screen.dart';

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
  // LOAD REMEMBERED USER ID
  // ==========================================================

  Future<void> loadRememberedUser() async {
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
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  Future<void> login() async {
    FocusScope.of(context).unfocus();

    final userId = userIdController.text.trim();
    final password = passwordController.text;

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

      for (int attempt = 0; attempt < 2; attempt++) {
        final uri = Uri.parse(googleScriptUrl).replace(
          queryParameters: {
            'action': 'login',
            'userId': userId,
            'password': password,
            '_t': DateTime.now().millisecondsSinceEpoch.toString(),
          },
        );

        try {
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

          if (response.statusCode != 200) {
            if (attempt == 1) {
              throw Exception('Server returned HTTP ${response.statusCode}.');
            }

            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }

          final body = response.body.trim();

          if (body.isEmpty) {
            if (attempt == 1) {
              throw Exception('The server returned an empty response.');
            }

            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }

          final parsed = jsonDecode(body);

          if (parsed is! Map) {
            if (attempt == 1) {
              throw Exception('The server returned an invalid response.');
            }

            await Future<void>.delayed(const Duration(milliseconds: 500));
            continue;
          }

          decoded = Map<String, dynamic>.from(parsed);
          break;
        } on FormatException {
          if (attempt == 1) {
            throw Exception('The server returned an invalid response.');
          }

          await Future<void>.delayed(const Duration(milliseconds: 500));
        } on http.ClientException {
          if (attempt == 1) {
            throw Exception('Could not reach the server.');
          }

          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }

      if (decoded == null) {
        throw Exception('No valid response was received from the server.');
      }

      final success = decoded['success'] == true;

      if (!success) {
        if (!mounted) {
          return;
        }

        setState(() {
          errorMessage =
              decoded?['message']?.toString() ?? 'Invalid User ID or password.';
          isLoading = false;
        });

        return;
      }

      final user = decoded['user'] is Map
          ? Map<String, dynamic>.from(decoded['user'] as Map)
          : <String, dynamic>{};

      final loggedInUserId = user['userId']?.toString() ?? userId;

      final loggedInUserName = user['userName']?.toString() ?? '';

      final sessionToken = user['sessionToken']?.toString() ?? '';

      if (sessionToken.isEmpty) {
        throw Exception(
          'Login succeeded but the security session token was not received.',
        );
      }

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('logged_in_user_id', loggedInUserId);

      await prefs.setString('logged_in_user_name', loggedInUserName);

      await prefs.setString('session_token', sessionToken);

      await prefs.setBool('remember_me', rememberMe);

      if (rememberMe) {
        await prefs.setString('remembered_user_id', loggedInUserId);
      } else {
        await prefs.remove('remembered_user_id');
      }

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        errorMessage = error.toString().replaceFirst('Exception: ', '');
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
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 40),

                const Icon(
                  Icons.account_balance,
                  size: 80,
                  color: Colors.indigo,
                ),

                const SizedBox(height: 20),

                const Text(
                  'THE GRAND PALACE',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Event & Guest House Management',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),

                const SizedBox(height: 50),

                TextField(
                  controller: userIdController,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    labelText: 'User ID',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: passwordController,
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
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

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
                    const Text('Remember Me'),
                  ],
                ),

                if (errorMessage != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : login,
                    child: isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text(
                            'LOGIN',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 25),

                const Text('Version 1.0', style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
