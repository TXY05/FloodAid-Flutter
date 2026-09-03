import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  bool googleLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();

    super.dispose();
  }

  String? validateEmail(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter email.';
    }

    String email =
    value.trim();

    RegExp emailPattern =
    RegExp(
      r'^[A-Za-z][A-Za-z0-9._%+-]*@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );

    if (!emailPattern
        .hasMatch(email)) {
      return 'Email must start with an English letter and use a valid email format.';
    }

    return null;
  }

  String? validatePassword(
      String? value,
      ) {
    if (value == null ||
        value.isEmpty) {
      return 'Please enter password.';
    }

    if (value.length < 6) {
      return 'Password must contain at least 6 characters.';
    }

    return null;
  }

  Future<void> login() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!
        .validate()) {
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
            content: Text(
              error,
            ),
          ),
        );
      }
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

  Future<void> googleLogin() async {
    FocusScope.of(context).unfocus();

    setState(() {
      googleLoading = true;
    });

    try {
      String? error =
      await AuthService
          .signInWithGoogle();

      if (!mounted) {
        return;
      }

      setState(() {
        googleLoading = false;
      });

      if (error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content: Text(
              error,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        googleLoading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Google Sign-In failed: $e',
          ),
        ),
      );
    }
  }

  @override
  Widget build(
      BuildContext context,
      ) {
    bool anyLoading =
        loading || googleLoading;

    return Scaffold(
      body: SafeArea(
        child:
        SingleChildScrollView(
          padding:
          const EdgeInsets.all(
            25,
          ),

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
                  Color(
                    0xFF0786B8,
                  ),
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

                TextFormField(
                  controller:
                  emailController,

                  keyboardType:
                  TextInputType
                      .emailAddress,

                  textInputAction:
                  TextInputAction.next,

                  autocorrect: false,

                  enableSuggestions:
                  false,

                  enabled:
                  !anyLoading,

                  inputFormatters: [
                    FilteringTextInputFormatter
                        .allow(
                      RegExp(
                        r'[A-Za-z0-9@._%+-]',
                      ),
                    ),
                  ],

                  decoration:
                  const InputDecoration(
                    labelText:
                    'Email',

                    hintText:
                    'example123@gmail.com',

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

                  enabled:
                  !anyLoading,

                  onFieldSubmitted:
                      (_) {
                    if (!anyLoading) {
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

                      onPressed:
                      anyLoading
                          ? null
                          : () {
                        setState(
                              () {
                            hidePassword =
                            !hidePassword;
                          },
                        );
                      },
                    ),
                  ),

                  validator:
                  validatePassword,
                ),

                const SizedBox(
                  height: 25,
                ),

                SizedBox(
                  width:
                  double.infinity,

                  height: 50,

                  child:
                  ElevatedButton(
                    onPressed:
                    anyLoading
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
                  height: 20,
                ),

                Row(
                  children: [
                    const Expanded(
                      child:
                      Divider(),
                    ),

                    Padding(
                      padding:
                      const EdgeInsets
                          .symmetric(
                        horizontal:
                        12,
                      ),

                      child: Text(
                        'or',

                        style:
                        TextStyle(
                          color:
                          Colors.grey[
                          700],
                        ),
                      ),
                    ),

                    const Expanded(
                      child:
                      Divider(),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 20,
                ),

                SizedBox(
                  width:
                  double.infinity,

                  height: 50,

                  child:
                  OutlinedButton(
                    onPressed:
                    anyLoading
                        ? null
                        : googleLogin,

                    child: googleLoading
                        ? const SizedBox(
                      width: 22,

                      height: 22,

                      child:
                      CircularProgressIndicator(
                        strokeWidth:
                        2,
                      ),
                    )
                        : const Row(
                      mainAxisAlignment:
                      MainAxisAlignment
                          .center,

                      children: [
                        Text(
                          'G',

                          style:
                          TextStyle(
                            fontSize:
                            22,

                            fontWeight:
                            FontWeight
                                .bold,

                            color:
                            Colors
                                .blue,
                          ),
                        ),

                        SizedBox(
                          width: 12,
                        ),

                        Text(
                          'Sign in with Google',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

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
                      anyLoading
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

