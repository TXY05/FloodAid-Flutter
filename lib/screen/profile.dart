import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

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
                height: 30,
              ),

              profileInfo(
                icon:
                Icons.person_outline,
                title:
                'Username',
                value:
                display(
                  data['username'],
                ),
              ),

              profileInfo(
                icon:
                Icons.email_outlined,
                title:
                'Email',
                value:
                display(
                  data['email'],
                ),
              ),

              profileInfo(
                icon:
                Icons.phone_outlined,
                title:
                'Phone',
                value:
                display(
                  data['phone'],
                ),
              ),

              profileInfo(
                icon:
                Icons.location_on_outlined,
                title:
                'Preferred Location',
                value:
                display(
                  data['preferredLocation'],
                ),
              ),

              const SizedBox(
                height: 25,
              ),

              SizedBox(
                height: 50,

                child:
                ElevatedButton.icon(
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

                  icon:
                  const Icon(
                    Icons.edit,
                  ),

                  label:
                  const Text(
                    'Update Profile',

                    style:
                    TextStyle(
                      fontSize: 16,
                    ),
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

  static Widget profileInfo({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 12,
      ),

      child: ListTile(
        leading: Icon(
          icon,
          color:
          const Color(
            0xFF6A50B5,
          ),
        ),

        title: Text(
          title,

          style:
          const TextStyle(
            fontWeight:
            FontWeight.bold,
          ),
        ),

        subtitle: Padding(
          padding:
          const EdgeInsets.only(
            top: 4,
          ),

          child: Text(
            value,

            style:
            const TextStyle(
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}


class EditProfileScreen
    extends StatefulWidget {
  final Map<String, dynamic>
  data;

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
    extends State<
        EditProfileScreen> {
  final GlobalKey<FormState>
  formKey =
  GlobalKey<FormState>();

  late TextEditingController
  usernameController;

  late TextEditingController
  phoneController;

  late String selectedLocation;

  bool loading = false;


  final List<String> locations = [
    'Johor',
    'Kedah',
    'Kelantan',
    'Melaka',
    'Negeri Sembilan',
    'Pahang',
    'Perlis',
    'Pulau Pinang',
    'Perak',
    'Sabah',
    'Selangor',
    'Sarawak',
    'Terengganu',
    'Kuala Lumpur',
    'Labuan',
  ];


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

    String currentLocation =
        widget.data[
        'preferredLocation']
            ?.toString() ??
            '';

    if (locations.contains(
      currentLocation,
    )) {
      selectedLocation =
          currentLocation;
    } else {
      selectedLocation =
      'Kuala Lumpur';
    }
  }


  @override
  void dispose() {
    usernameController.dispose();
    phoneController.dispose();

    super.dispose();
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

    RegExp usernamePattern =
    RegExp(
      r'^[a-zA-Z0-9_ ]+$',
    );

    if (!usernamePattern
        .hasMatch(username)) {
      return 'Username can only contain letters, numbers, spaces and _.';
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



  Future<void>
  saveProfile() async {
    if (!formKey.currentState!
        .validate()) {
      return;
    }

    setState(() {
      loading = true;
    });

    String cleanUsername =
    usernameController.text
        .trim();

    String cleanPhone =
    phoneController.text
        .replaceAll(
      RegExp(r'[\s-]'),
      '',
    );

    try {
      await AuthService
          .updateProfile(
        username:
        cleanUsername,

        phone:
        cleanPhone,

        preferredLocation:
        selectedLocation,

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

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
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

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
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
        title:
        const Text(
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

              textInputAction:
              TextInputAction.next,

              decoration:
              const InputDecoration(
                labelText:
                'Username',

                hintText:
                'Enter your username',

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
              TextInputAction.done,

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
              initialValue:
              selectedLocation,

              decoration:
              const InputDecoration(
                labelText:
                'Preferred Location',

                prefixIcon:
                Icon(
                  Icons
                      .location_on_outlined,
                ),

                border:
                OutlineInputBorder(),
              ),

              items: locations
                  .map(
                    (location) {
                  return DropdownMenuItem<
                      String>(
                    value:
                    location,

                    child:
                    Text(
                      location,
                    ),
                  );
                },
              ).toList(),

              onChanged: loading
                  ? null
                  : (value) {
                if (value !=
                    null) {
                  setState(() {
                    selectedLocation =
                        value;
                  });
                }
              },
            ),

            const SizedBox(
              height: 30,
            ),

            SizedBox(
              height: 50,

              child:
              ElevatedButton.icon(
                onPressed:
                loading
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

