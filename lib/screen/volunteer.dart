import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:floodaid_flutter/services/auth_service.dart';
import 'package:floodaid_flutter/services/data_services.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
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
    return DateFormat('dd/MM/yyyy').format(value.toDate());
  }


  return '';
}


String? requiredValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'This field is required.';
  }


  return null;
}


String? phoneValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter phone number.';
  }


  String phone = value.replaceAll(RegExp(r'[\s-]'), '');


  if (!RegExp(r'^01\d{8,9}$').hasMatch(phone)) {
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
        title: const Text('Volunteer'),


        actions: [
          IconButton(
            tooltip: 'Activity History',
            icon: const Icon(Icons.history),


            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ApplicationHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),


      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),


            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: AuthService.getVolunteerStatus(),


              builder: (context, snapshot) {
                bool registered = snapshot.hasData && snapshot.data!.exists;


                return Column(
                  children: [
                    SizedBox(
                      width: double.infinity,


                      child: ElevatedButton.icon(
                        icon: Icon(
                          registered
                              ? Icons.check_circle
                              : Icons.volunteer_activism,
                        ),


                        label: Text(
                          registered
                              ? 'Already Registered as Volunteer'
                              : 'Register as Volunteer',
                        ),


                        onPressed: registered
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


                    const SizedBox(height: 10),


                    SizedBox(
                      width: double.infinity,


                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add),


                        label: const Text('Create Activity'),


                        onPressed: registered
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
            padding: EdgeInsets.only(left: 16, right: 16, top: 5, bottom: 5),


            child: Align(
              alignment: Alignment.centerLeft,


              child: Text(
                'Volunteer Activities',


                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),


          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: AuthService.getActivities(),


              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }


                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }


                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No volunteer activities available.'),
                  );
                }


                final activities = snapshot.data!.docs;


                return ListView.builder(
                  padding: const EdgeInsets.all(12),


                  itemCount: activities.length,


                  itemBuilder: (context, index) {
                    final document = activities[index];


                    final activity = document.data();


                    bool isCreator = AuthService.isActivityCreator(activity);


                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),


                      child: ListTile(
                        contentPadding: const EdgeInsets.all(15),


                        leading: CircleAvatar(
                          child: Icon(
                            isCreator
                                ? Icons.campaign
                                : Icons.volunteer_activism,
                          ),
                        ),


                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                activity['title'] ?? '',


                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),


                            if (isCreator) const Chip(label: Text('Organizer')),
                          ],
                        ),


                        subtitle: Text(
                          '${activity['location'] ?? ''}\n'
                              '${formatActivityDate(activity['date'])}\n'
                              '${activity['time'] ?? ''}\n'
                              'Available slots: ${activity['availableSlots'] ?? 0}',
                        ),


                        trailing: const Icon(Icons.arrow_forward_ios),


                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ActivityDetailScreen(activityId: document.id),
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


class VolunteerRegisterScreen extends StatefulWidget {
  const VolunteerRegisterScreen({super.key});


  @override
  State<VolunteerRegisterScreen> createState() =>
      _VolunteerRegisterScreenState();
}


class _VolunteerRegisterScreenState extends State<VolunteerRegisterScreen> {
  final formKey = GlobalKey<FormState>();


  final fullNameController = TextEditingController();
  final myKadController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final emergencyNameController = TextEditingController();
  final emergencyPhoneController = TextEditingController();


  List<Map<String, dynamic>> states = [];
  List<Map<String, dynamic>> districts = [];


  String? selectedStateCode;
  String? selectedStateName;
  String? selectedDistrict;


  bool loading = false;
  bool loadingInitialData = true;
  bool loadingDistricts = false;
  bool hasMyKad = false;
  bool hasPhone = false;


  @override
  void initState() {
    super.initState();
    loadInitialData();
  }


  @override
  void dispose() {
    fullNameController.dispose();
    myKadController.dispose();
    phoneController.dispose();
    addressController.dispose();
    emergencyNameController.dispose();
    emergencyPhoneController.dispose();


    super.dispose();
  }


  Future<void> loadInitialData() async {
    try {
      final stateData = await FloodDataService.getStates();
      final userData = await AuthService.getCurrentUserData();


      stateData.sort((a, b) {
        String first = a['name']?.toString().toLowerCase() ?? '';
        String second = b['name']?.toString().toLowerCase() ?? '';
        return first.compareTo(second);
      });


      String savedStateCode =
          userData?['preferredStateCode']?.toString().trim() ?? '';


      String savedStateName =
          userData?['preferredLocation']?.toString().trim() ?? '';


      String savedDistrict =
          userData?['preferredDistrict']?.toString().trim() ?? '';


      Map<String, dynamic>? matchedState;


      if (savedStateCode.isNotEmpty) {
        for (final state in stateData) {
          if (state['code']?.toString() == savedStateCode) {
            matchedState = state;
            break;
          }
        }
      }


      if (matchedState == null && savedStateName.isNotEmpty) {
        for (final state in stateData) {
          String stateName = state['name']?.toString() ?? '';


          if (stateName.toLowerCase() == savedStateName.toLowerCase()) {
            matchedState = state;
            break;
          }
        }
      }


      if (userData != null) {
        fullNameController.text =
            userData['username']?.toString().trim() ?? '';


        myKadController.text =
            userData['myKadPassport']?.toString().trim() ?? '';


        phoneController.text =
            userData['phone']?.toString().trim() ?? '';


        emergencyNameController.text =
            userData['emergencyName']?.toString().trim() ?? '';


        emergencyPhoneController.text =
            userData['emergencyPhone']?.toString().trim() ?? '';
      }


      if (!mounted) {
        return;
      }


      setState(() {
        states = stateData;


        hasMyKad = myKadController.text.isNotEmpty;
        hasPhone = phoneController.text.isNotEmpty;


        if (matchedState != null) {
          selectedStateCode = matchedState['code']?.toString();
          selectedStateName = matchedState['name']?.toString();
        }


        loadingInitialData = false;
      });


      if (selectedStateCode != null) {
        await loadDistricts(
          selectedStateCode!,
          initialDistrict: savedDistrict,
        );
      }
    } catch (e) {
      if (!mounted) {
        return;
      }


      setState(() {
        loadingInitialData = false;
      });


      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load profile or location data: $e'),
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
      final data = await FloodDataService.getDistricts(stateCode);


      data.sort((a, b) {
        String first = a['name']?.toString().toLowerCase() ?? '';
        String second = b['name']?.toString().toLowerCase() ?? '';
        return first.compareTo(second);
      });


      String? districtToUse;


      if (initialDistrict != null && initialDistrict.trim().isNotEmpty) {
        for (final district in data) {
          String districtName = district['name']?.toString() ?? '';


          if (districtName.toLowerCase() ==
              initialDistrict.trim().toLowerCase()) {
            districtToUse = districtName;
            break;
          }
        }
      }


      if (!mounted) {
        return;
      }


      setState(() {
        districts = data;
        selectedDistrict = districtToUse;
        loadingDistricts = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }


      setState(() {
        loadingDistricts = false;
      });


      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load districts: $e'),
        ),
      );
    }
  }


  String? fullNameValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter full name.';
    }


    if (value.trim().length < 3) {
      return 'Full name must contain at least 3 characters.';
    }


    return null;
  }


  String? identityValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter MyKad or Passport number.';
    }


    String identity = value.trim();


    if (!RegExp(r'^\d+$').hasMatch(identity)) {
      return 'MyKad / Passport can only contain numbers.';
    }


    if (identity.length < 8) {
      return 'MyKad / Passport must contain at least 8 digits.';
    }


    return null;
  }


  Future<void> register() async {
    FocusScope.of(context).unfocus();


    if (!formKey.currentState!.validate()) {
      return;
    }


    if (selectedStateCode == null || selectedStateName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select state.'),
        ),
      );


      return;
    }


    if (selectedDistrict == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select district.'),
        ),
      );


      return;
    }


    setState(() {
      loading = true;
    });


    String detailedAddress = addressController.text.trim();


    String fullAddress =
        '$detailedAddress, ${selectedDistrict!}, ${selectedStateName!}';


    try {
      await AuthService.registerVolunteer(
        fullName: fullNameController.text.trim(),
        myKadPassport: myKadController.text.trim(),
        phone: phoneController.text.trim(),
        address: fullAddress,
        emergencyName: emergencyNameController.text.trim(),
        emergencyPhone: emergencyPhoneController.text.trim(),
      );


      if (!mounted) {
        return;
      }


      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Volunteer registration successful.'),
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


      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registration failed: $e'),
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Volunteer Register'),
      ),


      body: Form(
        key: formKey,


        child: ListView(
          padding: const EdgeInsets.all(20),


          children: [
            if (loadingInitialData)
              const Padding(
                padding: EdgeInsets.only(bottom: 15),
                child: LinearProgressIndicator(),
              ),


            TextFormField(
              controller: fullNameController,


              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),


              validator: fullNameValidator,
            ),


            const SizedBox(height: 15),


            TextFormField(
              controller: myKadController,


              readOnly: hasMyKad,


              keyboardType: TextInputType.number,


              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],


              decoration: InputDecoration(
                labelText: 'MyKad / Passport Number',
                hintText: 'Numbers only, minimum 8 digits',
                helperText: hasMyKad ? 'Loaded from your profile.' : null,
                border: const OutlineInputBorder(),
              ),


              validator: identityValidator,
            ),


            const SizedBox(height: 15),


            TextFormField(
              controller: phoneController,


              readOnly: hasPhone,


              keyboardType: TextInputType.phone,


              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],


              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: 'Example: 0123456789',
                helperText: hasPhone ? 'Loaded from your profile.' : null,
                border: const OutlineInputBorder(),
              ),


              validator: phoneValidator,
            ),


            const SizedBox(height: 15),


            DropdownButtonFormField<String>(
              key: ValueKey(selectedStateCode),


              initialValue: selectedStateCode,


              isExpanded: true,


              decoration: InputDecoration(
                labelText: 'State',
                prefixIcon: const Icon(Icons.location_on_outlined),
                suffixIcon: loadingInitialData
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                )
                    : null,
                border: const OutlineInputBorder(),
              ),


              items: states.map((state) {
                String code = state['code']?.toString() ?? '';
                String name = state['name']?.toString() ?? code;


                return DropdownMenuItem<String>(
                  value: code,
                  child: Text(name),
                );
              }).toList(),


              onChanged: loading || loadingInitialData
                  ? null
                  : (value) async {
                if (value == null) {
                  return;
                }


                Map<String, dynamic>? selected;


                for (final state in states) {
                  if (state['code']?.toString() == value) {
                    selected = state;
                    break;
                  }
                }


                if (selected == null) {
                  return;
                }


                setState(() {
                  selectedStateCode = value;
                  selectedStateName = selected!['name']?.toString();
                  selectedDistrict = null;
                  districts = [];
                });


                await loadDistricts(value);
              },


              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select state.';
                }


                return null;
              },
            ),


            const SizedBox(height: 15),


            DropdownButtonFormField<String>(
              key: ValueKey(
                '${selectedStateCode ?? ''}-${selectedDistrict ?? ''}',
              ),


              initialValue: selectedDistrict,


              isExpanded: true,


              decoration: InputDecoration(
                labelText: 'District',
                prefixIcon: const Icon(Icons.location_city_outlined),
                suffixIcon: loadingDistricts
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                )
                    : null,
                border: const OutlineInputBorder(),
              ),


              items: districts.map((district) {
                String name = district['name']?.toString() ?? '';


                return DropdownMenuItem<String>(
                  value: name,
                  child: Text(name),
                );
              }).toList(),


              onChanged:
              loading || loadingDistricts || selectedStateCode == null
                  ? null
                  : (value) {
                setState(() {
                  selectedDistrict = value;
                });
              },


              validator: (value) {
                if (selectedStateCode == null) {
                  return 'Please select state first.';
                }


                if (value == null || value.isEmpty) {
                  return 'Please select district.';
                }


                return null;
              },
            ),


            if (selectedStateCode != null &&
                !loadingDistricts &&
                districts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'No district data is available for this state.',
                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),


            const SizedBox(height: 15),


            TextFormField(
              controller: addressController,


              maxLines: 3,


              decoration: const InputDecoration(
                labelText: 'Detailed Address',
                hintText: 'House number, street, taman, postcode',
                prefixIcon: Icon(Icons.home_outlined),
                border: OutlineInputBorder(),
              ),


              validator: requiredValidator,
            ),


            const SizedBox(height: 25),


            const Text(
              'Emergency Contact',


              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),


            const SizedBox(height: 15),


            TextFormField(
              controller: emergencyNameController,


              decoration: const InputDecoration(
                labelText: 'Emergency Contact Name',
                border: OutlineInputBorder(),
              ),


              validator: fullNameValidator,
            ),


            const SizedBox(height: 15),


            TextFormField(
              controller: emergencyPhoneController,


              keyboardType: TextInputType.phone,


              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],


              decoration: const InputDecoration(
                labelText: 'Emergency Contact Phone',
                hintText: 'Example: 0123456789',
                border: OutlineInputBorder(),
              ),


              validator: phoneValidator,
            ),


            const SizedBox(height: 30),


            SizedBox(
              height: 50,


              child: ElevatedButton(
                onPressed: loading ||
                    loadingInitialData ||
                    loadingDistricts
                    ? null
                    : register,


                child: loading
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Text('Register'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class CreateEditActivityScreen extends StatefulWidget {
  final String? activityId;
  final Map<String, dynamic>? activity;


  const CreateEditActivityScreen({
    super.key,
    this.activityId,
    this.activity,
  });


  bool get isEditing =>
      activityId != null && activity != null;


  @override
  State<CreateEditActivityScreen> createState() =>
      _CreateEditActivityScreenState();
}


class _CreateEditActivityScreenState
    extends State<CreateEditActivityScreen> {
  final formKey = GlobalKey<FormState>();


  late TextEditingController titleController;
  late TextEditingController fromDateController;
  late TextEditingController toDateController;
  late TextEditingController slotsController;
  late TextEditingController descriptionController;


  List<Map<String, dynamic>> states = [];
  List<Map<String, dynamic>> districts = [];


  String? selectedStateCode;
  String? selectedStateName;
  String? selectedDistrict;


  DateTime? selectedFromDate;
  DateTime? selectedToDate;


  TimeOfDay? selectedFromTime;
  TimeOfDay? selectedToTime;


  bool loading = false;
  bool loadingStates = true;
  bool loadingDistricts = false;


  @override
  void initState() {
    super.initState();


    final activity = widget.activity;


    titleController = TextEditingController(
      text: activity?['title']?.toString() ?? '',
    );


    slotsController = TextEditingController(
      text: activity?['availableSlots']?.toString() ?? '',
    );


    descriptionController = TextEditingController(
      text: activity?['description']?.toString() ?? '',
    );


    dynamic oldFromDate =
    activity?['date'];


    dynamic oldToDate =
    activity?['endDate'];


    if (oldFromDate is Timestamp) {
      selectedFromDate =
          oldFromDate.toDate();
    }


    if (oldToDate is Timestamp) {
      selectedToDate =
          oldToDate.toDate();
    } else if (selectedFromDate != null) {
      selectedToDate =
          selectedFromDate;
    }


    fromDateController =
        TextEditingController(
          text: selectedFromDate == null
              ? ''
              : DateFormat(
            'dd/MM/yyyy',
          ).format(
            selectedFromDate!,
          ),
        );


    toDateController =
        TextEditingController(
          text: selectedToDate == null
              ? ''
              : DateFormat(
            'dd/MM/yyyy',
          ).format(
            selectedToDate!,
          ),
        );


    String oldStartTime =
        activity?['startTime']
            ?.toString() ??
            '';


    String oldEndTime =
        activity?['endTime']
            ?.toString() ??
            '';


    if (oldStartTime.isNotEmpty) {
      selectedFromTime =
          parseStoredTime(
            oldStartTime,
          );
    }


    if (oldEndTime.isNotEmpty) {
      selectedToTime =
          parseStoredTime(
            oldEndTime,
          );
    }


    if ((selectedFromTime == null ||
        selectedToTime == null) &&
        activity?['time'] != null) {
      String oldTime =
      activity!['time']
          .toString();


      List<String> parts =
      oldTime.split(' - ');


      if (parts.length == 2) {
        selectedFromTime ??=
            parseStoredTime(
              parts[0],
            );


        selectedToTime ??=
            parseStoredTime(
              parts[1],
            );
      }
    }


    loadInitialLocation();
  }


  @override
  void dispose() {
    titleController.dispose();
    fromDateController.dispose();
    toDateController.dispose();
    slotsController.dispose();
    descriptionController.dispose();


    super.dispose();
  }


  String? activityTitleValidator(
      String? value,
      ) {
    if (value == null ||
        value.trim().isEmpty) {
      return 'Please enter activity title.';
    }


    String title =
    value.trim();


    if (title.length < 3) {
      return 'Activity title must contain at least 3 characters.';
    }


    if (!RegExp(
      r'^[A-Za-z ]+$',
    ).hasMatch(title)) {
      return 'Activity title can only contain English letters.';
    }


    return null;
  }


  TimeOfDay? parseStoredTime(
      String value,
      ) {
    try {
      DateTime parsed =
      DateFormat(
        'h:mm a',
      ).parse(
        value.trim(),
      );


      return TimeOfDay(
        hour: parsed.hour,
        minute: parsed.minute,
      );
    } catch (_) {
      try {
        DateTime parsed =
        DateFormat(
          'HH:mm',
        ).parse(
          value.trim(),
        );


        return TimeOfDay(
          hour: parsed.hour,
          minute: parsed.minute,
        );
      } catch (_) {
        return null;
      }
    }
  }


  int timeToMinutes(
      TimeOfDay time,
      ) {
    return time.hour * 60 +
        time.minute;
  }


  bool sameDate(
      DateTime first,
      DateTime second,
      ) {
    return first.year ==
        second.year &&
        first.month ==
            second.month &&
        first.day ==
            second.day;
  }


  String formatSelectedTime(
      TimeOfDay time,
      ) {
    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(
      time,
      alwaysUse24HourFormat:
      false,
    );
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


      String oldStateCode =
          widget.activity?['stateCode']
              ?.toString()
              .trim() ??
              '';


      String oldStateName =
          widget.activity?['location']
              ?.toString()
              .trim() ??
              '';


      String oldDistrict =
          widget.activity?['district']
              ?.toString()
              .trim() ??
              '';


      Map<String, dynamic>?
      matchedState;


      if (oldStateCode.isNotEmpty) {
        for (final state in data) {
          if (state['code']
              ?.toString() ==
              oldStateCode) {
            matchedState =
                state;


            break;
          }
        }
      }


      if (matchedState == null &&
          oldStateName.isNotEmpty) {
        for (final state in data) {
          String name =
              state['name']
                  ?.toString() ??
                  '';


          if (name.toLowerCase() ==
              oldStateName
                  .toLowerCase()) {
            matchedState =
                state;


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
              matchedState![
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
          oldDistrict,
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
            'Unable to load states: $e',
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
          String name =
              district['name']
                  ?.toString() ??
                  '';


          if (name.toLowerCase() ==
              initialDistrict
                  .trim()
                  .toLowerCase()) {
            districtToUse =
                name;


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


  Future<void>
  selectFromDate() async {
    DateTime now =
    DateTime.now();


    DateTime today =
    DateTime(
      now.year,
      now.month,
      now.day,
    );


    DateTime tomorrow =
    today.add(
      const Duration(
        days: 1,
      ),
    );


    DateTime initial =
        selectedFromDate ??
            tomorrow;


    if (initial.isBefore(
      tomorrow,
    )) {
      initial = tomorrow;
    }


    DateTime? date =
    await showDatePicker(
      context: context,


      initialDate:
      initial,


      firstDate:
      tomorrow,


      lastDate:
      DateTime(
        now.year + 3,
        12,
        31,
      ),
    );


    if (date == null) {
      return;
    }


    setState(() {
      selectedFromDate =
          date;


      fromDateController.text =
          DateFormat(
            'dd/MM/yyyy',
          ).format(
            date,
          );


      if (selectedToDate != null &&
          selectedToDate!
              .isBefore(date)) {
        selectedToDate =
        null;


        toDateController.clear();
      }


      if (selectedToDate != null &&
          selectedFromTime != null &&
          selectedToTime != null &&
          sameDate(
            date,
            selectedToDate!,
          ) &&
          timeToMinutes(
            selectedToTime!,
          ) <=
              timeToMinutes(
                selectedFromTime!,
              )) {
        selectedToTime =
        null;
      }
    });
  }


  Future<void>
  selectToDate() async {
    if (selectedFromDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select From Date first.',
          ),
        ),
      );


      return;
    }


    DateTime now =
    DateTime.now();


    DateTime initial =
        selectedToDate ??
            selectedFromDate!;


    if (initial.isBefore(
      selectedFromDate!,
    )) {
      initial =
      selectedFromDate!;
    }


    DateTime? date =
    await showDatePicker(
      context: context,


      initialDate:
      initial,


      firstDate:
      selectedFromDate!,


      lastDate:
      DateTime(
        now.year + 3,
        12,
        31,
      ),
    );


    if (date == null) {
      return;
    }


    setState(() {
      selectedToDate =
          date;


      toDateController.text =
          DateFormat(
            'dd/MM/yyyy',
          ).format(
            date,
          );


      if (selectedFromDate != null &&
          selectedFromTime != null &&
          selectedToTime != null &&
          sameDate(
            selectedFromDate!,
            date,
          ) &&
          timeToMinutes(
            selectedToTime!,
          ) <=
              timeToMinutes(
                selectedFromTime!,
              )) {
        selectedToTime =
        null;
      }
    });
  }


  Future<void>
  selectFromTime() async {
    TimeOfDay? time =
    await showTimePicker(
      context: context,


      initialTime:
      selectedFromTime ??
          TimeOfDay.now(),
    );


    if (time == null) {
      return;
    }


    setState(() {
      selectedFromTime =
          time;


      if (selectedFromDate != null &&
          selectedToDate != null &&
          selectedToTime != null &&
          sameDate(
            selectedFromDate!,
            selectedToDate!,
          ) &&
          timeToMinutes(
            selectedToTime!,
          ) <=
              timeToMinutes(
                time,
              )) {
        selectedToTime =
        null;
      }
    });
  }


  Future<void>
  selectToTime() async {
    if (selectedFromTime == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select From Time first.',
          ),
        ),
      );


      return;
    }


    TimeOfDay? time =
    await showTimePicker(
      context: context,


      initialTime:
      selectedToTime ??
          selectedFromTime!,
    );


    if (time == null) {
      return;
    }


    if (selectedFromDate != null &&
        selectedToDate != null &&
        sameDate(
          selectedFromDate!,
          selectedToDate!,
        ) &&
        timeToMinutes(time) <=
            timeToMinutes(
              selectedFromTime!,
            )) {
      if (!mounted) {
        return;
      }


      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'To Time must be after From Time when both dates are the same.',
          ),
        ),
      );


      return;
    }


    setState(() {
      selectedToTime =
          time;
    });
  }


  Future<void> saveActivity() async {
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
            'Please select activity state.',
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
            'Please select activity district.',
          ),
        ),
      );


      return;
    }


    if (selectedFromDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select From Date.',
          ),
        ),
      );


      return;
    }


    if (selectedToDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select To Date.',
          ),
        ),
      );


      return;
    }


    if (selectedToDate!.isBefore(
      selectedFromDate!,
    )) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'To Date cannot be before From Date.',
          ),
        ),
      );


      return;
    }


    if (selectedFromTime == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select From Time.',
          ),
        ),
      );


      return;
    }


    if (selectedToTime == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please select To Time.',
          ),
        ),
      );


      return;
    }


    if (sameDate(
      selectedFromDate!,
      selectedToDate!,
    ) &&
        timeToMinutes(
          selectedToTime!,
        ) <=
            timeToMinutes(
              selectedFromTime!,
            )) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'To Time must be after From Time when both dates are the same.',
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


    String startTime =
    formatSelectedTime(
      selectedFromTime!,
    );


    String endTime =
    formatSelectedTime(
      selectedToTime!,
    );


    String timeRange =
        '$startTime - $endTime';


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
          titleController.text.trim(),


          location:
          selectedStateName!,


          stateCode:
          selectedStateCode!,


          district:
          selectedDistrict!,


          date:
          selectedFromDate!,


          endDate:
          selectedToDate!,


          time:
          timeRange,


          startTime:
          startTime,


          endTime:
          endTime,


          description:
          descriptionController.text.trim(),


          availableSlots:
          slots,
        );
      } else {
        await AuthService
            .createActivity(
          title:
          titleController.text.trim(),


          location:
          selectedStateName!,


          stateCode:
          selectedStateCode!,


          district:
          selectedDistrict!,


          date:
          selectedFromDate!,


          endDate:
          selectedToDate!,


          time:
          timeRange,


          startTime:
          startTime,


          endTime:
          endTime,


          description:
          descriptionController.text.trim(),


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
                'Activity Title',


                hintText:
                'English letters only',


                prefixIcon:
                Icon(
                  Icons.volunteer_activism,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator:
              activityTitleValidator,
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
                'State',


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


                    child:
                    Text(name),
                  );
                },
              ).toList(),


              onChanged:
              loading ||
                  loadingStates
                  ? null
                  : (value) async {
                if (value == null) {
                  return;
                }


                Map<String,
                    dynamic>?
                selected;


                for (final state
                in states) {
                  if (state['code']
                      ?.toString() ==
                      value) {
                    selected =
                        state;


                    break;
                  }
                }


                if (selected == null) {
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
                  return 'Please select state.';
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
                'District',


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


                    child:
                    Text(name),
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
                  return 'Please select district.';
                }


                return null;
              },
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              fromDateController,


              readOnly: true,


              onTap:
              selectFromDate,


              decoration:
              const InputDecoration(
                labelText:
                'From Date',


                hintText:
                'Select start date',


                prefixIcon:
                Icon(
                  Icons.calendar_month,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Please select From Date.';
                }


                return null;
              },
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              toDateController,


              readOnly: true,


              onTap:
              selectToDate,


              decoration:
              const InputDecoration(
                labelText:
                'To Date',


                hintText:
                'Select end date',


                prefixIcon:
                Icon(
                  Icons.event_available,
                ),


                border:
                OutlineInputBorder(),
              ),


              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Please select To Date.';
                }


                return null;
              },
            ),


            const SizedBox(
              height: 15,
            ),


            InkWell(
              onTap:
              loading
                  ? null
                  : selectFromTime,


              child:
              InputDecorator(
                decoration:
                const InputDecoration(
                  labelText:
                  'From Time',


                  prefixIcon:
                  Icon(
                    Icons.access_time,
                  ),


                  border:
                  OutlineInputBorder(),
                ),


                child: Text(
                  selectedFromTime ==
                      null
                      ? 'Select start time'
                      : formatSelectedTime(
                    selectedFromTime!,
                  ),
                ),
              ),
            ),


            const SizedBox(
              height: 15,
            ),


            InkWell(
              onTap:
              loading
                  ? null
                  : selectToTime,


              child:
              InputDecorator(
                decoration:
                const InputDecoration(
                  labelText:
                  'To Time',


                  prefixIcon:
                  Icon(
                    Icons.access_time_filled,
                  ),


                  border:
                  OutlineInputBorder(),
                ),


                child: Text(
                  selectedToTime ==
                      null
                      ? 'Select end time'
                      : formatSelectedTime(
                    selectedToTime!,
                  ),
                ),
              ),
            ),


            const SizedBox(
              height: 15,
            ),


            TextFormField(
              controller:
              slotsController,


              keyboardType:
              TextInputType.number,


              inputFormatters: [
                FilteringTextInputFormatter
                    .digitsOnly,
              ],


              decoration:
              const InputDecoration(
                labelText:
                'Available Slots',


                hintText:
                'Numbers only',


                prefixIcon:
                Icon(
                  Icons.people,
                ),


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
                loading ||
                    loadingStates ||
                    loadingDistricts
                    ? null
                    : saveActivity,


                icon: loading
                    ? const SizedBox
                    .shrink()
                    : Icon(
                  widget.isEditing
                      ? Icons.save
                      : Icons.add,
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


class ActivityDetailScreen extends StatefulWidget {
  final String activityId;


  const ActivityDetailScreen({super.key, required this.activityId});


  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}


class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  bool loading = false;


  bool deleting = false;


  Future<void> apply() async {
    setState(() {
      loading = true;
    });


    String? error = await AuthService.applyActivity(
      activityId: widget.activityId,
    );


    if (!mounted) {
      return;
    }


    setState(() {
      loading = false;
    });


    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity applied successfully.')),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }


  Future<void> deleteActivity() async {
    bool? confirm = await showDialog<bool>(
      context: context,


      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Activity'),


          content: const Text('Are you sure you want to delete this activity?'),


          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },


              child: const Text('Cancel'),
            ),


            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,


                foregroundColor: Colors.white,
              ),


              onPressed: () {
                Navigator.pop(context, true);
              },


              child: const Text('Delete'),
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
      await AuthService.deleteActivity(activityId: widget.activityId);


      if (!mounted) {
        return;
      }


      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity deleted successfully.')),
      );


      Navigator.pop(context);
    } catch (e) {
      if (!mounted) {
        return;
      }


      setState(() {
        deleting = false;
      });


      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity Detail')),


      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('volunteer_activities')
            .doc(widget.activityId)
            .snapshots(),


        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }


          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }


          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Activity not found.'));
          }


          final activity = snapshot.data!.data()!;


          bool isCreator = AuthService.isActivityCreator(activity);


          return ListView(
            padding: const EdgeInsets.all(20),


            children: [
              Icon(
                isCreator ? Icons.campaign : Icons.volunteer_activism,


                size: 90,


                color: const Color(0xFF0786B8),
              ),


              const SizedBox(height: 20),


              Text(
                activity['title'] ?? '',


                textAlign: TextAlign.center,


                style: const TextStyle(
                  fontSize: 26,


                  fontWeight: FontWeight.bold,
                ),
              ),


              if (isCreator)
                const Padding(
                  padding: EdgeInsets.only(top: 8),


                  child: Center(
                    child: Chip(label: Text('You are the organizer')),
                  ),
                ),


              const SizedBox(height: 25),


              detailItem(
                Icons.location_on,
                'Location',
                activity['location'] ?? '',
              ),


              detailItem(
                Icons.calendar_month,
                'Date',
                formatActivityDate(activity['date']),
              ),


              detailItem(Icons.access_time, 'Time', activity['time'] ?? ''),


              detailItem(
                Icons.people,
                'Available Slots',
                '${activity['availableSlots'] ?? 0}',
              ),


              const Divider(height: 35),


              const Text(
                'Description',


                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),


              const SizedBox(height: 10),


              Text(
                activity['description'] ?? '',


                style: const TextStyle(fontSize: 16),
              ),


              const SizedBox(height: 30),


              if (!isCreator)
                SizedBox(
                  height: 50,


                  child: ElevatedButton(
                    onPressed: loading ? null : apply,


                    child: loading
                        ? const SizedBox(
                      height: 22,
                      width: 22,


                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Text('Apply Activity'),
                  ),
                ),


              if (isCreator) ...[
                SizedBox(
                  height: 50,


                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.edit),


                    label: const Text('Edit Activity'),


                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreateEditActivityScreen(
                            activityId: widget.activityId,


                            activity: activity,
                          ),
                        ),
                      );
                    },
                  ),
                ),


                const SizedBox(height: 12),


                SizedBox(
                  height: 50,


                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.delete),


                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,


                      foregroundColor: Colors.white,
                    ),


                    onPressed: deleting ? null : deleteActivity,


                    label: deleting
                        ? const SizedBox(
                      height: 22,
                      width: 22,


                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Text('Delete Activity'),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }


  Widget detailItem(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),


      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,


        children: [
          Icon(icon, color: const Color(0xFF0786B8)),


          const SizedBox(width: 12),


          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,


              children: [
                Text(
                  title,


                  style: const TextStyle(fontWeight: FontWeight.bold),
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


class ApplicationHistoryScreen extends StatelessWidget {
  const ApplicationHistoryScreen({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity History')),


      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: AuthService.getApplicationHistory(),


        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }


          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }


          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No activity history.'));
          }


          final applications = snapshot.data!.docs;


          return ListView.builder(
            padding: const EdgeInsets.all(12),


            itemCount: applications.length,


            itemBuilder: (context, index) {
              final data = applications[index].data();


              String status = data['status'] ?? 'Applied';


              return Card(
                margin: const EdgeInsets.only(bottom: 12),


                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.green,


                    child: Icon(Icons.check, color: Colors.white),
                  ),


                  title: Text(
                    data['activityTitle'] ?? '',


                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),


                  subtitle: Text(
                    '${data['activityLocation'] ?? ''}\n'
                        '${formatActivityDate(data['activityDate'])}\n'
                        'Status: $status',
                  ),


                  trailing: Text(
                    status,


                    style: const TextStyle(
                      color: Colors.green,


                      fontWeight: FontWeight.bold,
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
