import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'signup.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState
    extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey =
  GlobalKey<FormState>();

  final TextEditingController emailController =
  TextEditingController();

  final TextEditingController passwordController =
  TextEditingController();

  bool hidePassword = true;
  bool loading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();

    super.dispose();
  }

  // ============================================================
  // EMAIL VALIDATION
  // ============================================================

  String? validateEmail(String? value) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter email.';
    }

    String email = value.trim();

    RegExp emailPattern = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );

    if (!emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  // ============================================================
  // PASSWORD VALIDATION
  // ============================================================

  String? validatePassword(String? value) {
    if (value == null ||
        value.isEmpty) {
      return 'Please enter password.';
    }

    if (value.length < 6) {
      return 'Password must contain at least 6 characters.';
    }

    return null;
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      String? error =
      await AuthService.login(
        email:
        emailController.text.trim(),

        password:
        passwordController.text,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        loading = false;
      });

      if (error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content: Text(error),
          ),
        );

        return;
      }

      // No Navigator.push() is needed here.
      // Firebase AuthGate in main.dart will detect
      // successful login and open the main application.
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Login failed: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
          const EdgeInsets.all(25),

          child: Form(
            key: _formKey,

            child: Column(
              children: [
                const SizedBox(
                  height: 60,
                ),

                const Icon(
                  Icons.flood,
                  size: 90,
                  color:
                  Color(0xFF0786B8),
                ),

                const SizedBox(
                  height: 12,
                ),

                const Text(
                  'Hey there,',

                  style: TextStyle(
                    fontSize: 20,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const Text(
                  'Welcome Back',

                  style: TextStyle(
                    fontSize: 28,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(
                  height: 40,
                ),

                // ==================================================
                // EMAIL
                // ==================================================

                TextFormField(
                  controller:
                  emailController,

                  keyboardType:
                  TextInputType
                      .emailAddress,

                  textInputAction:
                  TextInputAction.next,

                  autocorrect: false,

                  decoration:
                  const InputDecoration(
                    labelText:
                    'Email',

                    hintText:
                    'example@gmail.com',

                    prefixIcon:
                    Icon(
                      Icons.email,
                    ),

                    border:
                    OutlineInputBorder(),
                  ),

                  validator:
                  validateEmail,
                ),

                const SizedBox(
                  height: 20,
                ),

                // ==================================================
                // PASSWORD
                // ==================================================

                TextFormField(
                  controller:
                  passwordController,

                  obscureText:
                  hidePassword,

                  textInputAction:
                  TextInputAction.done,

                  enableSuggestions:
                  false,

                  autocorrect:
                  false,

                  onFieldSubmitted:
                      (_) {
                    if (!loading) {
                      login();
                    }
                  },

                  decoration:
                  InputDecoration(
                    labelText:
                    'Password',

                    prefixIcon:
                    const Icon(
                      Icons.lock,
                    ),

                    border:
                    const OutlineInputBorder(),

                    suffixIcon:
                    IconButton(
                      icon: Icon(
                        hidePassword
                            ? Icons
                            .visibility_off
                            : Icons
                            .visibility,
                      ),

                      onPressed: () {
                        setState(() {
                          hidePassword =
                          !hidePassword;
                        });
                      },
                    ),
                  ),

                  validator:
                  validatePassword,
                ),

                const SizedBox(
                  height: 25,
                ),

                // ==================================================
                // LOGIN BUTTON
                // ==================================================

                SizedBox(
                  width:
                  double.infinity,

                  height: 50,

                  child:
                  ElevatedButton(
                    onPressed:
                    loading
                        ? null
                        : login,

                    child: loading
                        ? const SizedBox(
                      width: 22,
                      height: 22,

                      child:
                      CircularProgressIndicator(
                        strokeWidth:
                        2,
                      ),
                    )
                        : const Text(
                      'Login',
                    ),
                  ),
                ),

                const SizedBox(
                  height: 15,
                ),

                // ==================================================
                // SIGN UP
                // ==================================================

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment
                      .center,

                  children: [
                    const Text(
                      "Don't have an account?",
                    ),

                    TextButton(
                      onPressed:
                      loading
                          ? null
                          : () {
                        Navigator
                            .push(
                          context,

                          MaterialPageRoute(
                            builder:
                                (_) =>
                            const SignUpScreen(),
                          ),
                        );
                      },

                      child:
                      const Text(
                        'Sign Up',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
