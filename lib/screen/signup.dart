import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


import '../services/auth_service.dart';
import '../services/data_services.dart';


class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});


  @override
  State<SignUpScreen> createState() =>
      _SignUpScreenState();
}


class _SignUpScreenState
    extends State<SignUpScreen> {
  final _formKey =
  GlobalKey<FormState>();


  final usernameController =
  TextEditingController();


  final emailController =
  TextEditingController();


  final myKadController =
  TextEditingController();


  final phoneController =
  TextEditingController();


  final passwordController =
  TextEditingController();


  final confirmPasswordController =
  TextEditingController();


  List<Map<String, dynamic>> states = [];


  List<Map<String, dynamic>> districts = [];


  String? selectedStateCode;


  String? selectedStateName;


  String? selectedDistrict;


  bool loading = false;


  bool loadingStates = true;


  bool loadingDistricts = false;


  @override
  void initState() {
    super.initState();


    loadStates();
  }


  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    myKadController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();


    super.dispose();
  }


  Future<void> loadStates() async {
    try {
      final data =
      await FloodDataService.getStates();


      data.sort(
            (a, b) {
          String first =
              a['name']
                  ?.toString()
                  .toLowerCase() ??
                  '';


          String second =
              b['name']
                  ?.toString()
                  .toLowerCase() ??
                  '';


          return first.compareTo(
            second,
          );
        },
      );


      if (!mounted) {
        return;
      }


      setState(() {
        states = data;


        loadingStates = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }


      setState(() {
        loadingStates = false;
      });


      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Unable to load states: $e',
          ),
        ),
      );
    }
  }


  Future<void> loadDistricts(
      String stateCode,
      ) async {
    setState(() {
      loadingDistricts = true;


      districts = [];


      selectedDistrict = null;
    });


    try {
      final data =
      await FloodDataService
          .getDistricts(
        stateCode,
      );


      data.sort(
            (a, b) {
          String first =
              a['name']
                  ?.toString()
                  .toLowerCase() ??
                  '';


          String second =
              b['name']
                  ?.toString()
                  .toLowerCase() ??
                  '';


          return first.compareTo(
            second,
          );
        },
      );


      if (!mounted) {
        return;
      }


      setState(() {
        districts = data;


        loadingDistricts = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }


      setState(() {
        loadingDistricts = false;
      });


      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Unable to load districts: $e',
          ),
        ),
      );
    }
  }


  String? validateUsername(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter username.';
    }


    String username =
    value.trim();


    if (username.length < 3) {
      return 'Username must contain at least 3 characters.';
    }


    if (username.length > 20) {
      return 'Username cannot exceed 20 characters.';
    }


    if (!RegExp(
      r'^[A-Za-z ]+$',
    ).hasMatch(username)) {
      return 'Username can only contain English letters.';
    }


    return null;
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


  String? validateMyKad(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter MyKad / Passport number.';
    }


    String id =
    value.trim();


    if (!RegExp(
      r'^\d+$',
    ).hasMatch(id)) {
      return 'MyKad / Passport can only contain numbers.';
    }


    if (id.length < 8) {
      return 'MyKad / Passport must contain at least 8 digits.';
    }


    return null;
  }


  String? validatePhone(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter phone number.';
    }


    String phone =
    value.trim();


    if (!RegExp(
      r'^01\d{8,9}$',
    ).hasMatch(phone)) {
      return 'Please enter a valid Malaysian phone number.';
    }


    return null;
  }


  Future<void> signUp() async {
    FocusScope.of(context).unfocus();


    if (!_formKey.currentState!
        .validate()) {
      return;
    }


    if (selectedStateCode == null ||
        selectedStateName == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select preferred state.',
          ),
        ),
      );


      return;
    }


    if (selectedDistrict == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select preferred district.',
          ),
        ),
      );


      return;
    }


    if (passwordController.text !=
        confirmPasswordController.text) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Passwords do not match.',
          ),
        ),
      );


      return;
    }


    setState(() {
      loading = true;
    });


    String? error =
    await AuthService.signUp(
      username:
      usernameController.text.trim(),


      email:
      emailController.text.trim(),


      password:
      passwordController.text,


      myKadPassport:
      myKadController.text.trim(),


      phone:
      phoneController.text.trim(),


      preferredLocation:
      selectedStateName!,


      preferredStateCode:
      selectedStateCode!,


      preferredDistrict:
      selectedDistrict!,
    );


    if (!mounted) {
      return;
    }


    setState(() {
      loading = false;
    });


    if (error == null) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            error,
          ),
        ),
      );
    }
  }


  @override
  Widget build(
      BuildContext context,
      ) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Sign Up',
        ),
      ),


      body: Form(
        key: _formKey,


        child: ListView(
          padding:
          const EdgeInsets.all(
            22,
          ),


          children: [
            const Text(
              'Create Flood AID Account',


              style: TextStyle(
                fontSize: 27,


                fontWeight:
                FontWeight.bold,
              ),
            ),


            const SizedBox(
              height: 25,
            ),


            TextFormField(
              controller:
              usernameController,


              keyboardType:
              TextInputType.name,


              inputFormatters: [
                FilteringTextInputFormatter
                    .allow(
                  RegExp(
                    r'[A-Za-z ]',
                  ),
                ),
              ],


              decoration:
              const InputDecoration(
                labelText:
                'Username',


                hintText:
                'English letters only',


                prefixIcon:
                Icon(
                  Icons.person,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator:
              validateUsername,
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              emailController,


              keyboardType:
              TextInputType
                  .emailAddress,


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
              height: 15,
            ),


            TextFormField(
              controller:
              myKadController,


              keyboardType:
              TextInputType.number,


              inputFormatters: [
                FilteringTextInputFormatter
                    .digitsOnly,
              ],


              decoration:
              const InputDecoration(
                labelText:
                'MyKad / Passport Number',


                hintText:
                'Numbers only, minimum 8 digits',


                prefixIcon:
                Icon(
                  Icons.badge,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator:
              validateMyKad,
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              phoneController,


              keyboardType:
              TextInputType.phone,


              inputFormatters: [
                FilteringTextInputFormatter
                    .digitsOnly,
              ],


              decoration:
              const InputDecoration(
                labelText:
                'Phone Number',


                hintText:
                'Example: 0123456789',


                prefixIcon:
                Icon(
                  Icons.phone,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator:
              validatePhone,
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              passwordController,


              obscureText: true,


              decoration:
              const InputDecoration(
                labelText:
                'Password',


                prefixIcon:
                Icon(
                  Icons.lock,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Please enter password.';
                }


                if (value.length < 6) {
                  return 'Password must contain at least 6 characters.';
                }


                return null;
              },
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              confirmPasswordController,


              obscureText: true,


              decoration:
              const InputDecoration(
                labelText:
                'Confirm Password',


                prefixIcon:
                Icon(
                  Icons.lock_outline,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Please confirm password.';
                }


                if (value !=
                    passwordController.text) {
                  return 'Passwords do not match.';
                }


                return null;
              },
            ),


            const SizedBox(
              height: 15,
            ),


            DropdownButtonFormField<
                String>(
              key: ValueKey(
                selectedStateCode,
              ),


              initialValue:
              selectedStateCode,


              isExpanded: true,


              decoration:
              InputDecoration(
                labelText:
                'Preferred State',


                prefixIcon:
                const Icon(
                  Icons.location_on,
                ),


                suffixIcon:
                loadingStates
                    ? const Padding(
                  padding:
                  EdgeInsets.all(
                    12,
                  ),


                  child:
                  SizedBox(
                    width: 18,
                    height: 18,


                    child:
                    CircularProgressIndicator(
                      strokeWidth:
                      2,
                    ),
                  ),
                )
                    : null,


                border:
                const OutlineInputBorder(),
              ),


              items: states.map(
                    (state) {
                  String code =
                      state['code']
                          ?.toString() ??
                          '';


                  String name =
                      state['name']
                          ?.toString() ??
                          code;


                  return DropdownMenuItem<
                      String>(
                    value: code,


                    child: Text(
                      name,
                    ),
                  );
                },
              ).toList(),


              onChanged:
              loading ||
                  loadingStates
                  ? null
                  : (value) async {
                if (value ==
                    null) {
                  return;
                }


                Map<String,
                    dynamic>
                selected =
                states
                    .firstWhere(
                      (state) =>
                  state['code']
                      ?.toString() ==
                      value,
                );


                setState(() {
                  selectedStateCode =
                      value;


                  selectedStateName =
                      selected[
                      'name']
                          ?.toString();


                  selectedDistrict =
                  null;


                  districts =
                  [];
                });


                await loadDistricts(
                  value,
                );
              },


              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Please select preferred state.';
                }


                return null;
              },
            ),


            const SizedBox(
              height: 15,
            ),


            DropdownButtonFormField<
                String>(
              key: ValueKey(
                '${selectedStateCode ?? ''}-${selectedDistrict ?? ''}',
              ),


              initialValue:
              selectedDistrict,


              isExpanded: true,


              decoration:
              InputDecoration(
                labelText:
                'Preferred District',


                prefixIcon:
                const Icon(
                  Icons.location_city,
                ),


                suffixIcon:
                loadingDistricts
                    ? const Padding(
                  padding:
                  EdgeInsets.all(
                    12,
                  ),


                  child:
                  SizedBox(
                    width: 18,
                    height: 18,


                    child:
                    CircularProgressIndicator(
                      strokeWidth:
                      2,
                    ),
                  ),
                )
                    : null,


                border:
                const OutlineInputBorder(),
              ),


              items: districts.map(
                    (district) {
                  String name =
                      district['name']
                          ?.toString() ??
                          '';


                  return DropdownMenuItem<
                      String>(
                    value: name,


                    child: Text(
                      name,
                    ),
                  );
                },
              ).toList(),


              onChanged:
              loading ||
                  loadingDistricts ||
                  selectedStateCode ==
                      null
                  ? null
                  : (value) {
                setState(() {
                  selectedDistrict =
                      value;
                });
              },


              validator: (value) {
                if (selectedStateCode ==
                    null) {
                  return 'Please select state first.';
                }


                if (value == null ||
                    value.isEmpty) {
                  return 'Please select preferred district.';
                }


                return null;
              },
            ),


            if (selectedStateCode != null &&
                !loadingDistricts &&
                districts.isEmpty)
              const Padding(
                padding:
                EdgeInsets.only(
                  top: 8,
                ),


                child: Text(
                  'No district data is available for this state.',


                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),


            const SizedBox(
              height: 25,
            ),


            SizedBox(
              height: 50,


              child:
              ElevatedButton(
                onPressed:
                loading ||
                    loadingStates ||
                    loadingDistricts
                    ? null
                    : signUp,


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
                  'Sign Up',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

