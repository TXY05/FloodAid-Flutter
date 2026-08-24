import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/auth_service.dart';

const List<String> malaysiaLocations = [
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

String formatActivityDate(dynamic value) {
  if (value is Timestamp) {
    return DateFormat(
      'dd/MM/yyyy',
    ).format(
      value.toDate(),
    );
  }

  return '';
}

String? requiredValidator(String? value) {
  if (value == null ||
      value.trim().isEmpty) {
    return 'This field is required.';
  }

  return null;
}

String? phoneValidator(String? value) {
  if (value == null ||
      value.trim().isEmpty) {
    return 'Please enter phone number.';
  }

  String phone = value.replaceAll(
    RegExp(r'[\s-]'),
    '',
  );

  if (!RegExp(r'^01\d{8,9}$')
      .hasMatch(phone)) {
    return 'Please enter a valid Malaysian phone number.';
  }

  return null;
}


class VolunteerScreen extends StatelessWidget {
  const VolunteerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Volunteer',
        ),

        actions: [
          IconButton(
            tooltip: 'Activity History',
            icon: const Icon(
              Icons.history,
            ),

            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const ApplicationHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding:
            const EdgeInsets.all(12),

            child: StreamBuilder<
                DocumentSnapshot<
                    Map<String, dynamic>>>(
              stream:
              AuthService
                  .getVolunteerStatus(),

              builder:
                  (context, snapshot) {
                bool registered =
                    snapshot.hasData &&
                        snapshot
                            .data!.exists;

                return Column(
                  children: [


                    SizedBox(
                      width:
                      double.infinity,

                      child:
                      ElevatedButton.icon(
                        icon: Icon(
                          registered
                              ? Icons
                              .check_circle
                              : Icons
                              .volunteer_activism,
                        ),

                        label: Text(
                          registered
                              ? 'Already Registered as Volunteer'
                              : 'Register as Volunteer',
                        ),

                        onPressed:
                        registered
                            ? null
                            : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                              const VolunteerRegisterScreen(),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),


                    SizedBox(
                      width:
                      double.infinity,

                      child:
                      ElevatedButton.icon(
                        icon:
                        const Icon(
                          Icons.add,
                        ),

                        label:
                        const Text(
                          'Create Activity',
                        ),

                        onPressed:
                        registered
                            ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                              const CreateEditActivityScreen(),
                            ),
                          );
                        }
                            : null,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const Padding(
            padding:
            EdgeInsets.only(
              left: 16,
              right: 16,
              top: 5,
              bottom: 5,
            ),

            child: Align(
              alignment:
              Alignment.centerLeft,

              child: Text(
                'Volunteer Activities',

                style: TextStyle(
                  fontSize: 20,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
            ),
          ),


          Expanded(
            child: StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
              AuthService
                  .getActivities(),

              builder:
                  (context, snapshot) {
                if (snapshot
                    .connectionState ==
                    ConnectionState
                        .waiting) {
                  return const Center(
                    child:
                    CircularProgressIndicator(),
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
                    snapshot
                        .data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No volunteer activities available.',
                    ),
                  );
                }

                final activities =
                    snapshot.data!.docs;

                return ListView.builder(
                  padding:
                  const EdgeInsets.all(
                    12,
                  ),

                  itemCount:
                  activities.length,

                  itemBuilder:
                      (context, index) {
                    final document =
                    activities[index];

                    final activity =
                    document.data();

                    bool isCreator =
                    AuthService
                        .isActivityCreator(
                      activity,
                    );

                    return Card(
                      margin:
                      const EdgeInsets.only(
                        bottom: 12,
                      ),

                      child: ListTile(
                        contentPadding:
                        const EdgeInsets.all(
                          15,
                        ),

                        leading:
                        CircleAvatar(
                          child: Icon(
                            isCreator
                                ? Icons.campaign
                                : Icons
                                .volunteer_activism,
                          ),
                        ),

                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                activity[
                                'title'] ??
                                    '',

                                style:
                                const TextStyle(
                                  fontWeight:
                                  FontWeight
                                      .bold,
                                ),
                              ),
                            ),

                            if (isCreator)
                              const Chip(
                                label: Text(
                                  'Organizer',
                                ),
                              ),
                          ],
                        ),

                        subtitle: Text(
                          '${activity['location'] ?? ''}\n'
                              '${formatActivityDate(activity['date'])}\n'
                              '${activity['time'] ?? ''}\n'
                              'Available slots: ${activity['availableSlots'] ?? 0}',
                        ),

                        trailing:
                        const Icon(
                          Icons
                              .arrow_forward_ios,
                        ),

                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ActivityDetailScreen(
                                    activityId:
                                    document.id,
                                  ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


class VolunteerRegisterScreen
    extends StatefulWidget {
  const VolunteerRegisterScreen({
    super.key,
  });

  @override
  State<VolunteerRegisterScreen>
  createState() =>
      _VolunteerRegisterScreenState();
}

class _VolunteerRegisterScreenState
    extends State<
        VolunteerRegisterScreen> {
  final formKey =
  GlobalKey<FormState>();

  final fullNameController =
  TextEditingController();

  final myKadController =
  TextEditingController();

  final phoneController =
  TextEditingController();

  final addressController =
  TextEditingController();

  final emergencyNameController =
  TextEditingController();

  final emergencyPhoneController =
  TextEditingController();

  bool loading = false;


  @override
  void dispose() {
    fullNameController.dispose();
    myKadController.dispose();
    phoneController.dispose();
    addressController.dispose();
    emergencyNameController
        .dispose();
    emergencyPhoneController
        .dispose();

    super.dispose();
  }


  String? fullNameValidator(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter full name.';
    }

    if (value.trim().length < 3) {
      return 'Full name must contain at least 3 characters.';
    }

    return null;
  }


  String? identityValidator(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter MyKad or Passport number.';
    }

    if (value.trim().length < 6) {
      return 'Please enter a valid MyKad or Passport number.';
    }

    return null;
  }


  Future<void> register() async {
    if (!formKey.currentState!
        .validate()) {
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      await AuthService
          .registerVolunteer(
        fullName:
        fullNameController.text,

        myKadPassport:
        myKadController.text,

        phone:
        phoneController.text,

        address:
        addressController.text,

        emergencyName:
        emergencyNameController
            .text,

        emergencyPhone:
        emergencyPhoneController
            .text,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Volunteer registration successful.',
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
            'Registration failed: $e',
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
          'Volunteer Register',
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
              fullNameController,

              decoration:
              const InputDecoration(
                labelText:
                'Full Name',

                border:
                OutlineInputBorder(),
              ),

              validator:
              fullNameValidator,
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              myKadController,

              decoration:
              const InputDecoration(
                labelText:
                'MyKad / Passport Number',

                border:
                OutlineInputBorder(),
              ),

              validator:
              identityValidator,
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              phoneController,

              keyboardType:
              TextInputType.phone,

              decoration:
              const InputDecoration(
                labelText:
                'Phone Number',

                hintText:
                'Example: 0123456789',

                border:
                OutlineInputBorder(),
              ),

              validator:
              phoneValidator,
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              addressController,

              maxLines: 3,

              decoration:
              const InputDecoration(
                labelText:
                'Address',

                border:
                OutlineInputBorder(),
              ),

              validator:
              requiredValidator,
            ),

            const SizedBox(
              height: 25,
            ),

            const Text(
              'Emergency Contact',

              style: TextStyle(
                fontSize: 18,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              emergencyNameController,

              decoration:
              const InputDecoration(
                labelText:
                'Emergency Contact Name',

                border:
                OutlineInputBorder(),
              ),

              validator:
              fullNameValidator,
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              emergencyPhoneController,

              keyboardType:
              TextInputType.phone,

              decoration:
              const InputDecoration(
                labelText:
                'Emergency Contact Phone',

                hintText:
                'Example: 0123456789',

                border:
                OutlineInputBorder(),
              ),

              validator:
              phoneValidator,
            ),

            const SizedBox(
              height: 30,
            ),

            SizedBox(
              height: 50,

              child: ElevatedButton(
                onPressed:
                loading
                    ? null
                    : register,

                child: loading
                    ? const SizedBox(
                  height: 22,
                  width: 22,

                  child:
                  CircularProgressIndicator(
                    strokeWidth:
                    2,
                  ),
                )
                    : const Text(
                  'Register',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class CreateEditActivityScreen
    extends StatefulWidget {
  final String? activityId;

  final Map<String, dynamic>?
  activity;

  const CreateEditActivityScreen({
    super.key,
    this.activityId,
    this.activity,
  });

  bool get isEditing =>
      activityId != null &&
          activity != null;

  @override
  State<CreateEditActivityScreen>
  createState() =>
      _CreateEditActivityScreenState();
}

class _CreateEditActivityScreenState
    extends State<
        CreateEditActivityScreen> {
  final formKey =
  GlobalKey<FormState>();

  late TextEditingController
  titleController;

  late TextEditingController
  dateController;

  late TextEditingController
  timeController;

  late TextEditingController
  slotsController;

  late TextEditingController
  descriptionController;

  String selectedLocation =
      'Kuala Lumpur';

  DateTime? selectedDate;

  bool loading = false;


  @override
  void initState() {
    super.initState();

    final activity =
        widget.activity;

    titleController =
        TextEditingController(
          text:
          activity?['title'] ?? '',
        );

    timeController =
        TextEditingController(
          text:
          activity?['time'] ?? '',
        );

    slotsController =
        TextEditingController(
          text: activity?[
          'availableSlots']
              ?.toString() ??
              '',
        );

    descriptionController =
        TextEditingController(
          text:
          activity?['description'] ??
              '',
        );

    String oldLocation =
        activity?['location'] ?? '';

    if (malaysiaLocations.contains(
      oldLocation,
    )) {
      selectedLocation =
          oldLocation;
    }

    dynamic oldDate =
    activity?['date'];

    if (oldDate is Timestamp) {
      selectedDate =
          oldDate.toDate();
    }

    dateController =
        TextEditingController(
          text: selectedDate == null
              ? ''
              : DateFormat(
            'dd/MM/yyyy',
          ).format(
            selectedDate!,
          ),
        );
  }


  @override
  void dispose() {
    titleController.dispose();
    dateController.dispose();
    timeController.dispose();
    slotsController.dispose();
    descriptionController.dispose();

    super.dispose();
  }


  Future<void> selectDate() async {
    DateTime now =
    DateTime.now();

    DateTime? date =
    await showDatePicker(
      context: context,

      initialDate:
      selectedDate ?? now,

      firstDate: DateTime(
        now.year,
        now.month,
        now.day,
      ),

      lastDate:
      DateTime(
        now.year + 3,
      ),
    );

    if (date != null) {
      setState(() {
        selectedDate = date;

        dateController.text =
            DateFormat(
              'dd/MM/yyyy',
            ).format(date);
      });
    }
  }


  Future<void> saveActivity() async {
    if (!formKey.currentState!
        .validate()) {
      return;
    }

    if (selectedDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select activity date.',
          ),
        ),
      );

      return;
    }

    int? slots =
    int.tryParse(
      slotsController.text.trim(),
    );

    if (slots == null ||
        slots <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Available slots must be greater than 0.',
          ),
        ),
      );

      return;
    }

    setState(() {
      loading = true;
    });

    try {
      if (widget.isEditing) {
        await AuthService
            .updateActivity(
          activityId:
          widget.activityId!,

          title:
          titleController.text,

          location:
          selectedLocation,

          date:
          selectedDate!,

          time:
          timeController.text,

          description:
          descriptionController
              .text,

          availableSlots:
          slots,
        );
      } else {
        await AuthService
            .createActivity(
          title:
          titleController.text,

          location:
          selectedLocation,

          date:
          selectedDate!,

          time:
          timeController.text,

          description:
          descriptionController
              .text,

          availableSlots:
          slots,
        );
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Activity updated successfully.'
                : 'Activity created successfully.',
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
            'Failed: $e',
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
        title: Text(
          widget.isEditing
              ? 'Edit Activity'
              : 'Create Activity',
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
              titleController,

              decoration:
              const InputDecoration(
                labelText:
                'Activity Title',

                border:
                OutlineInputBorder(),
              ),

              validator:
              requiredValidator,
            ),

            const SizedBox(
              height: 15,
            ),

            DropdownButtonFormField<
                String>(
              initialValue:
              selectedLocation,

              decoration:
              const InputDecoration(
                labelText:
                'Location',

                border:
                OutlineInputBorder(),
              ),

              items: malaysiaLocations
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

              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedLocation =
                        value;
                  });
                }
              },
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              dateController,

              readOnly: true,

              onTap:
              selectDate,

              decoration:
              const InputDecoration(
                labelText:
                'Date',

                suffixIcon:
                Icon(
                  Icons.calendar_month,
                ),

                border:
                OutlineInputBorder(),
              ),

              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Please select date.';
                }

                return null;
              },
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              timeController,

              decoration:
              const InputDecoration(
                labelText:
                'Time',

                hintText:
                'Example: 10:00 AM - 6:00 PM',

                border:
                OutlineInputBorder(),
              ),

              validator:
              requiredValidator,
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              slotsController,

              keyboardType:
              TextInputType.number,

              decoration:
              const InputDecoration(
                labelText:
                'Available Slots',

                border:
                OutlineInputBorder(),
              ),

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Please enter available slots.';
                }

                int? slots =
                int.tryParse(
                  value.trim(),
                );

                if (slots == null ||
                    slots <= 0) {
                  return 'Slots must be greater than 0.';
                }

                return null;
              },
            ),

            const SizedBox(
              height: 15,
            ),

            TextFormField(
              controller:
              descriptionController,

              maxLines: 4,

              decoration:
              const InputDecoration(
                labelText:
                'Description',

                border:
                OutlineInputBorder(),
              ),

              validator:
              requiredValidator,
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
                    : saveActivity,

                icon: Icon(
                  widget.isEditing
                      ? Icons.save
                      : Icons.add,
                ),

                label: loading
                    ? const SizedBox(
                  height: 22,
                  width: 22,

                  child:
                  CircularProgressIndicator(
                    strokeWidth:
                    2,
                  ),
                )
                    : Text(
                  widget.isEditing
                      ? 'Save Changes'
                      : 'Create Activity',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class ActivityDetailScreen
    extends StatefulWidget {
  final String activityId;

  const ActivityDetailScreen({
    super.key,
    required this.activityId,
  });

  @override
  State<ActivityDetailScreen>
  createState() =>
      _ActivityDetailScreenState();
}

class _ActivityDetailScreenState
    extends State<
        ActivityDetailScreen> {
  bool loading = false;

  bool deleting = false;


  Future<void> apply() async {
    setState(() {
      loading = true;
    });

    String? error =
    await AuthService
        .applyActivity(
      activityId:
      widget.activityId,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      loading = false;
    });

    if (error == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Activity applied successfully.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content:
          Text(error),
        ),
      );
    }
  }


  Future<void>
  deleteActivity() async {
    bool? confirm =
    await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title:
          const Text(
            'Delete Activity',
          ),

          content:
          const Text(
            'Are you sure you want to delete this activity?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },

              child:
              const Text(
                'Cancel',
              ),
            ),

            ElevatedButton(
              style:
              ElevatedButton
                  .styleFrom(
                backgroundColor:
                Colors.red,

                foregroundColor:
                Colors.white,
              ),

              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },

              child:
              const Text(
                'Delete',
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    setState(() {
      deleting = true;
    });

    try {
      await AuthService
          .deleteActivity(
        activityId:
        widget.activityId,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Activity deleted successfully.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        deleting = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Delete failed: $e',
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
          'Activity Detail',
        ),
      ),

      body: StreamBuilder<
          DocumentSnapshot<
              Map<String, dynamic>>>(
        stream:
        FirebaseFirestore
            .instance
            .collection(
          'volunteer_activities',
        )
            .doc(
          widget.activityId,
        )
            .snapshots(),

        builder:
            (context, snapshot) {
          if (snapshot
              .connectionState ==
              ConnectionState
                  .waiting) {
            return const Center(
              child:
              CircularProgressIndicator(),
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
                'Activity not found.',
              ),
            );
          }

          final activity =
          snapshot.data!
              .data()!;

          bool isCreator =
          AuthService
              .isActivityCreator(
            activity,
          );

          return ListView(
            padding:
            const EdgeInsets.all(
              20,
            ),

            children: [
              Icon(
                isCreator
                    ? Icons.campaign
                    : Icons
                    .volunteer_activism,

                size: 90,

                color:
                const Color(
                  0xFF0786B8,
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              Text(
                activity['title'] ??
                    '',

                textAlign:
                TextAlign.center,

                style:
                const TextStyle(
                  fontSize: 26,

                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              if (isCreator)
                const Padding(
                  padding:
                  EdgeInsets.only(
                    top: 8,
                  ),

                  child: Center(
                    child: Chip(
                      label: Text(
                        'You are the organizer',
                      ),
                    ),
                  ),
                ),

              const SizedBox(
                height: 25,
              ),

              detailItem(
                Icons.location_on,
                'Location',
                activity['location'] ??
                    '',
              ),

              detailItem(
                Icons.calendar_month,
                'Date',
                formatActivityDate(
                  activity['date'],
                ),
              ),

              detailItem(
                Icons.access_time,
                'Time',
                activity['time'] ??
                    '',
              ),

              detailItem(
                Icons.people,
                'Available Slots',
                '${activity['availableSlots'] ?? 0}',
              ),

              const Divider(
                height: 35,
              ),

              const Text(
                'Description',

                style: TextStyle(
                  fontSize: 18,

                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              Text(
                activity[
                'description'] ??
                    '',

                style:
                const TextStyle(
                  fontSize: 16,
                ),
              ),

              const SizedBox(
                height: 30,
              ),


              if (!isCreator)
                SizedBox(
                  height: 50,

                  child:
                  ElevatedButton(
                    onPressed:
                    loading
                        ? null
                        : apply,

                    child: loading
                        ? const SizedBox(
                      height: 22,
                      width: 22,

                      child:
                      CircularProgressIndicator(
                        strokeWidth:
                        2,
                      ),
                    )
                        : const Text(
                      'Apply Activity',
                    ),
                  ),
                ),

              if (isCreator) ...[
                SizedBox(
                  height: 50,

                  child:
                  ElevatedButton.icon(
                    icon:
                    const Icon(
                      Icons.edit,
                    ),

                    label:
                    const Text(
                      'Edit Activity',
                    ),

                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CreateEditActivityScreen(
                                activityId:
                                widget
                                    .activityId,

                                activity:
                                activity,
                              ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(
                  height: 12,
                ),

                SizedBox(
                  height: 50,

                  child:
                  ElevatedButton.icon(
                    icon:
                    const Icon(
                      Icons.delete,
                    ),

                    style:
                    ElevatedButton
                        .styleFrom(
                      backgroundColor:
                      Colors.red,

                      foregroundColor:
                      Colors.white,
                    ),

                    onPressed:
                    deleting
                        ? null
                        : deleteActivity,

                    label: deleting
                        ? const SizedBox(
                      height: 22,
                      width: 22,

                      child:
                      CircularProgressIndicator(
                        strokeWidth:
                        2,
                      ),
                    )
                        : const Text(
                      'Delete Activity',
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget detailItem(
      IconData icon,
      String title,
      String value,
      ) {
    return Padding(
      padding:
      const EdgeInsets.only(
        bottom: 15,
      ),

      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [
          Icon(
            icon,

            color:
            const Color(
              0xFF0786B8,
            ),
          ),

          const SizedBox(
            width: 12,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment
                  .start,

              children: [
                Text(
                  title,

                  style:
                  const TextStyle(
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ApplicationHistoryScreen
    extends StatelessWidget {
  const ApplicationHistoryScreen({
    super.key,
  });

  @override
  Widget build(
      BuildContext context,
      ) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Activity History',
        ),
      ),

      body: StreamBuilder<
          QuerySnapshot<
              Map<String, dynamic>>>(
        stream:
        AuthService
            .getApplicationHistory(),

        builder:
            (context, snapshot) {
          if (snapshot
              .connectionState ==
              ConnectionState
                  .waiting) {
            return const Center(
              child:
              CircularProgressIndicator(),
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
              snapshot
                  .data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No activity history.',
              ),
            );
          }

          final applications =
              snapshot.data!.docs;

          return ListView.builder(
            padding:
            const EdgeInsets.all(
              12,
            ),

            itemCount:
            applications.length,

            itemBuilder:
                (context, index) {
              final data =
              applications[index]
                  .data();

              String status =
                  data['status'] ??
                      'Applied';

              return Card(
                margin:
                const EdgeInsets.only(
                  bottom: 12,
                ),

                child: ListTile(
                  leading:
                  const CircleAvatar(
                    backgroundColor:
                    Colors.green,

                    child: Icon(
                      Icons.check,
                      color:
                      Colors.white,
                    ),
                  ),

                  title: Text(
                    data[
                    'activityTitle'] ??
                        '',

                    style:
                    const TextStyle(
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),

                  subtitle: Text(
                    '${data['activityLocation'] ?? ''}\n'
                        '${formatActivityDate(data['activityDate'])}\n'
                        'Status: $status',
                  ),

                  trailing: Text(
                    status,

                    style:
                    const TextStyle(
                      color:
                      Colors.green,

                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
