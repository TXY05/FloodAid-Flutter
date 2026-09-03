import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


import '../services/auth_service.dart';
import '../services/data_services.dart';


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'User Profile',
        ),
      ),


      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: AuthService.getUserProfile(),


        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }


          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
              ),
            );
          }


          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Profile not found.',
              ),
            );
          }


          final data =
          snapshot.data!.data()!;


          return ListView(
            padding:
            const EdgeInsets.all(20),


            children: [
              const CircleAvatar(
                radius: 65,


                backgroundColor:
                Color(0xFF6A50B5),


                child: Icon(
                  Icons.person,
                  size: 90,
                  color: Colors.black,
                ),
              ),


              const SizedBox(
                height: 25,
              ),


              info(
                'Username',
                display(
                  data['username'],
                ),
              ),


              info(
                'Email',
                display(
                  data['email'],
                ),
              ),


              info(
                'MyKad / Passport',
                display(
                  data['myKadPassport'],
                ),
              ),


              info(
                'Phone',
                display(
                  data['phone'],
                ),
              ),


              info(
                'Preferred State',
                display(
                  data['preferredLocation'],
                ),
              ),


              info(
                'Preferred District',
                display(
                  data['preferredDistrict'],
                ),
              ),


              info(
                'Emergency Contact',
                emergencyDisplay(
                  data['emergencyName'],
                  data['emergencyPhone'],
                ),
              ),


              const SizedBox(
                height: 20,
              ),


              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          EditProfileScreen(
                            data: data,
                          ),
                    ),
                  );
                },


                child: const Text(
                  'Update Profile',


                  style: TextStyle(
                    fontSize: 20,
                  ),
                ),
              ),


              const SizedBox(
                height: 16,
              ),


              ElevatedButton(
                onPressed: () async {
                  await AuthService.logout();


                  if (!context.mounted) {
                    return;
                  }


                  Navigator.pop(context);
                },


                child: const Text(
                  'Logout',


                  style: TextStyle(
                    fontSize: 20,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }


  static String display(
      dynamic value,
      ) {
    if (value == null ||
        value
            .toString()
            .trim()
            .isEmpty) {
      return 'Not provided';
    }


    return value.toString();
  }


  static String emergencyDisplay(
      dynamic name,
      dynamic phone,
      ) {
    String emergencyName =
        name?.toString().trim() ?? '';


    String emergencyPhone =
        phone?.toString().trim() ?? '';


    if (emergencyName.isEmpty &&
        emergencyPhone.isEmpty) {
      return 'Not provided';
    }


    if (emergencyName.isEmpty) {
      return emergencyPhone;
    }


    if (emergencyPhone.isEmpty) {
      return emergencyName;
    }


    return '$emergencyName $emergencyPhone';
  }


  static Widget info(
      String title,
      String value,
      ) {
    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 12,
      ),


      child: ListTile(
        title: Text(
          title,


          style: const TextStyle(
            fontWeight:
            FontWeight.bold,
          ),
        ),


        subtitle: Text(
          value,
        ),
      ),
    );
  }
}


class EditProfileScreen
    extends StatefulWidget {
  final Map<String, dynamic> data;


  const EditProfileScreen({
    super.key,
    required this.data,
  });


  @override
  State<EditProfileScreen>
  createState() =>
      _EditProfileScreenState();
}


class _EditProfileScreenState
    extends State<EditProfileScreen> {
  final GlobalKey<FormState> formKey =
  GlobalKey<FormState>();


  late TextEditingController
  usernameController;


  late TextEditingController
  phoneController;


  List<Map<String, dynamic>> states =
  [];


  List<Map<String, dynamic>> districts =
  [];


  String? selectedStateCode;


  String? selectedStateName;


  String? selectedDistrict;


  bool loading = false;


  bool loadingStates = true;


  bool loadingDistricts = false;


  @override
  void initState() {
    super.initState();


    usernameController =
        TextEditingController(
          text:
          widget.data['username']
              ?.toString() ??
              '',
        );


    phoneController =
        TextEditingController(
          text:
          widget.data['phone']
              ?.toString() ??
              '',
        );


    loadInitialLocation();
  }


  @override
  void dispose() {
    usernameController.dispose();
    phoneController.dispose();


    super.dispose();
  }


  Future<void>
  loadInitialLocation() async {
    try {
      final data =
      await FloodDataService
          .getStates();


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


      String savedStateCode =
          widget.data[
          'preferredStateCode']
              ?.toString()
              .trim() ??
              '';


      String savedStateName =
          widget.data[
          'preferredLocation']
              ?.toString()
              .trim() ??
              '';


      String savedDistrict =
          widget.data[
          'preferredDistrict']
              ?.toString()
              .trim() ??
              '';


      Map<String, dynamic>?
      matchedState;


      if (savedStateCode.isNotEmpty) {
        for (final state in data) {
          if (state['code']
              ?.toString() ==
              savedStateCode) {
            matchedState = state;


            break;
          }
        }
      }


      if (matchedState == null &&
          savedStateName.isNotEmpty) {
        for (final state in data) {
          String stateName =
              state['name']
                  ?.toString() ??
                  '';


          if (stateName
              .toLowerCase() ==
              savedStateName
                  .toLowerCase()) {
            matchedState = state;


            break;
          }
        }
      }


      if (!mounted) {
        return;
      }


      setState(() {
        states = data;


        if (matchedState != null) {
          selectedStateCode =
              matchedState[
              'code']
                  ?.toString();


          selectedStateName =
              matchedState[
              'name']
                  ?.toString();
        }


        loadingStates = false;
      });


      if (selectedStateCode != null) {
        await loadDistricts(
          selectedStateCode!,


          initialDistrict:
          savedDistrict,
        );
      }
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
            'Unable to load location data: $e',
          ),
        ),
      );
    }
  }


  Future<void> loadDistricts(
      String stateCode, {
        String? initialDistrict,
      }) async {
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


      String? districtToUse;


      if (initialDistrict != null &&
          initialDistrict
              .trim()
              .isNotEmpty) {
        for (final district
        in data) {
          String districtName =
              district['name']
                  ?.toString() ??
                  '';


          if (districtName
              .toLowerCase() ==
              initialDistrict
                  .trim()
                  .toLowerCase()) {
            districtToUse =
                districtName;


            break;
          }
        }
      }


      if (!mounted) {
        return;
      }


      setState(() {
        districts = data;


        selectedDistrict =
            districtToUse;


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


  String? validatePhone(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter phone number.';
    }


    String phone =
    value.replaceAll(
      RegExp(r'[\s-]'),
      '',
    );


    if (!RegExp(
      r'^01\d{8,9}$',
    ).hasMatch(phone)) {
      return 'Please enter a valid Malaysian phone number.';
    }


    return null;
  }


  Future<void> saveProfile() async {
    FocusScope.of(context).unfocus();


    if (!formKey.currentState!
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


    setState(() {
      loading = true;
    });


    String cleanUsername =
    usernameController.text.trim();


    String cleanPhone =
    phoneController.text
        .replaceAll(
      RegExp(r'[\s-]'),
      '',
    );


    try {
      await AuthService.updateProfile(
        username:
        cleanUsername,


        phone:
        cleanPhone,


        preferredLocation:
        selectedStateName!,


        preferredStateCode:
        selectedStateCode!,


        preferredDistrict:
        selectedDistrict!,


        emergencyName:
        widget.data[
        'emergencyName']
            ?.toString() ??
            '',


        emergencyPhone:
        widget.data[
        'emergencyPhone']
            ?.toString() ??
            '',
      );


      if (!mounted) {
        return;
      }


      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Profile updated successfully.',
          ),
        ),
      );


      Navigator.pop(context);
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
            'Update failed: $e',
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
        title: const Text(
          'Update Profile',
        ),
      ),


      body: Form(
        key: formKey,


        child: ListView(
          padding:
          const EdgeInsets.all(
            20,
          ),


          children: [
            TextFormField(
              controller:
              usernameController,


              keyboardType:
              TextInputType.name,


              textInputAction:
              TextInputAction.next,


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
                  Icons.person_outline,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator:
              validateUsername,
            ),


            const SizedBox(
              height: 18,
            ),


            TextFormField(
              initialValue:
              widget.data['email']
                  ?.toString() ??
                  '',


              readOnly: true,


              enableInteractiveSelection:
              false,


              decoration:
              const InputDecoration(
                labelText:
                'Email',


                prefixIcon:
                Icon(
                  Icons.email_outlined,
                ),


                helperText:
                'Email cannot be changed here.',


                border:
                OutlineInputBorder(),
              ),
            ),


            const SizedBox(
              height: 18,
            ),


            TextFormField(
              controller:
              phoneController,


              keyboardType:
              TextInputType.phone,


              textInputAction:
              TextInputAction.next,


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
                  Icons.phone_outlined,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator:
              validatePhone,
            ),


            const SizedBox(
              height: 18,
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
                  Icons.location_on_outlined,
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
                    dynamic>?
                selected;


                for (final state
                in states) {
                  if (state[
                  'code']
                      ?.toString() ==
                      value) {
                    selected =
                        state;


                    break;
                  }
                }


                if (selected ==
                    null) {
                  return;
                }


                setState(() {
                  selectedStateCode =
                      value;


                  selectedStateName =
                      selected![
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
              height: 18,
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
              height: 30,
            ),


            SizedBox(
              height: 50,


              child:
              ElevatedButton.icon(
                onPressed:
                loading ||
                    loadingStates ||
                    loadingDistricts
                    ? null
                    : saveProfile,


                icon: loading
                    ? const SizedBox
                    .shrink()
                    : const Icon(
                  Icons.save,
                ),


                label: loading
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
                  'Save Changes',


                  style:
                  TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

