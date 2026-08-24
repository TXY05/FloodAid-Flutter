import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
      ),

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: AuthService.getUserProfile(),

        builder: (context, snapshot) {
          // ==========================================
          // LOADING
          // ==========================================

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // ==========================================
          // ERROR
          // ==========================================

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
              ),
            );
          }

          // ==========================================
          // PROFILE NOT FOUND
          // ==========================================

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Profile not found.',
              ),
            );
          }

          final data = snapshot.data!.data()!;

          // ==========================================
          // PROFILE UI
          // ==========================================

          return ListView(
            padding: const EdgeInsets.all(20),

            children: [
              // ==========================================
              // PROFILE ICON
              // ==========================================

              const CircleAvatar(
                radius: 65,
                backgroundColor: Color(0xFF6A50B5),

                child: Icon(
                  Icons.person,
                  size: 90,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 30),

              // ==========================================
              // USERNAME
              // ==========================================

              profileInfo(
                icon: Icons.person_outline,
                title: 'Username',
                value: display(
                  data['username'],
                ),
              ),

              // ==========================================
              // EMAIL
              // ==========================================

              profileInfo(
                icon: Icons.email_outlined,
                title: 'Email',
                value: display(
                  data['email'],
                ),
              ),

              // ==========================================
              // PHONE
              // ==========================================

              profileInfo(
                icon: Icons.phone_outlined,
                title: 'Phone',
                value: display(
                  data['phone'],
                ),
              ),

              // ==========================================
              // PREFERRED LOCATION
              // ==========================================

              profileInfo(
                icon: Icons.location_on_outlined,
                title: 'Preferred Location',
                value: display(
                  data['preferredLocation'],
                ),
              ),

              const SizedBox(height: 25),

              // ==========================================
              // UPDATE PROFILE BUTTON
              // ==========================================

              SizedBox(
                height: 50,

                child: ElevatedButton.icon(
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

                  icon: const Icon(
                    Icons.edit,
                  ),

                  label: const Text(
                    'Update Profile',
                    style: TextStyle(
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

  // ==========================================
  // DISPLAY EMPTY VALUE
  // ==========================================

  static String display(dynamic value) {
    if (value == null ||
        value.toString().trim().isEmpty) {
      return 'Not provided';
    }

    return value.toString();
  }

  // ==========================================
  // PROFILE INFORMATION CARD
  // ==========================================

  static Widget profileInfo({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(
        bottom: 12,
      ),

      child: ListTile(
        leading: Icon(
          icon,
          color: const Color(
            0xFF6A50B5,
          ),
        ),

        title: Text(
          title,

          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        subtitle: Padding(
          padding: const EdgeInsets.only(
            top: 4,
          ),

          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}


// ============================================================
// EDIT PROFILE SCREEN
// ============================================================

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const EditProfileScreen({
    super.key,
    required this.data,
  });

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}


class _EditProfileScreenState
    extends State<EditProfileScreen> {

  // ==========================================
  // FORM
  // ==========================================

  final GlobalKey<FormState> formKey =
  GlobalKey<FormState>();


  // ==========================================
  // CONTROLLERS
  // ==========================================

  late TextEditingController
  usernameController;

  late TextEditingController
  phoneController;


  // ==========================================
  // LOCATION
  // ==========================================

  late String selectedLocation;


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


  bool loading = false;


  // ==========================================
  // INITIAL DATA
  // ==========================================

  @override
  void initState() {
    super.initState();

    usernameController =
        TextEditingController(
          text: widget.data['username'] ?? '',
        );

    phoneController =
        TextEditingController(
          text: widget.data['phone'] ?? '',
        );

    String currentLocation =
        widget.data['preferredLocation'] ?? '';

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


  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    usernameController.dispose();
    phoneController.dispose();

    super.dispose();
  }


  // ==========================================
  // SAVE PROFILE
  // ==========================================

  Future<void> saveProfile() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      await AuthService.updateProfile(
        username:
        usernameController.text,

        phone:
        phoneController.text,

        preferredLocation:
        selectedLocation,

        // Keep existing emergency contact
        // in Firestore but do not show it
        // in User Profile.

        emergencyName:
        widget.data['emergencyName']
            ?.toString() ??
            '',

        emergencyPhone:
        widget.data['emergencyPhone']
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


  // ==========================================
  // UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text('Update Profile'),
      ),

      body: Form(
        key: formKey,

        child: ListView(
          padding:
          const EdgeInsets.all(20),

          children: [
            // ==========================================
            // USERNAME
            // ==========================================

            TextFormField(
              controller:
              usernameController,

              decoration:
              const InputDecoration(
                labelText: 'Username',

                prefixIcon:
                Icon(
                  Icons.person_outline,
                ),

                border:
                OutlineInputBorder(),
              ),

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Please enter username.';
                }

                return null;
              },
            ),

            const SizedBox(height: 18),

            // ==========================================
            // EMAIL - DISPLAY ONLY
            // ==========================================

            TextFormField(
              initialValue:
              widget.data['email']
                  ?.toString() ??
                  '',

              readOnly: true,

              decoration:
              const InputDecoration(
                labelText: 'Email',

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

            const SizedBox(height: 18),

            // ==========================================
            // PHONE
            // ==========================================

            TextFormField(
              controller:
              phoneController,

              keyboardType:
              TextInputType.phone,

              decoration:
              const InputDecoration(
                labelText:
                'Phone Number',

                prefixIcon:
                Icon(
                  Icons.phone_outlined,
                ),

                border:
                OutlineInputBorder(),
              ),

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Please enter phone number.';
                }

                return null;
              },
            ),

            const SizedBox(height: 18),

            // ==========================================
            // PREFERRED LOCATION
            // ==========================================

            DropdownButtonFormField<String>(
              initialValue:
              selectedLocation,

              decoration:
              const InputDecoration(
                labelText:
                'Preferred Location',

                prefixIcon:
                Icon(
                  Icons.location_on_outlined,
                ),

                border:
                OutlineInputBorder(),
              ),

              items:
              locations.map(
                    (location) {
                  return DropdownMenuItem<String>(
                    value: location,
                    child: Text(
                      location,
                    ),
                  );
                },
              ).toList(),

              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedLocation =
                        value;
                  });
                }
              },
            ),

            const SizedBox(height: 30),

            // ==========================================
            // SAVE BUTTON
            // ==========================================

            SizedBox(
              height: 50,

              child: ElevatedButton.icon(
                onPressed:
                loading
                    ? null
                    : saveProfile,

                icon: loading
                    ? const SizedBox.shrink()
                    : const Icon(
                  Icons.save,
                ),

                label: loading
                    ? const SizedBox(
                  width: 22,
                  height: 22,

                  child:
                  CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Text(
                  'Save Changes',
                  style: TextStyle(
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

