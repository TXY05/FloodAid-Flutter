import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:floodaid_flutter/screen/sos_history.dart';
import 'package:flutter/material.dart';

class SosScreen extends StatefulWidget {
  final Function(int) onNavigateToTab;

  const SosScreen({super.key, required this.onNavigateToTab});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  final _formKey = GlobalKey<FormState>();

  final descriptionController = TextEditingController();
  final addressController = TextEditingController();
  final districtController = TextEditingController();
  final stateController = TextEditingController();

  String? helpType;
  String? floodSituation;
  String waterLevel = 'Below ankle';

  int adults = 1;
  int children = 0;
  int elderly = 0;
  int disabled = 0;

  bool loading = false;

  final helpTypes = [
    'Rescue',
    'Evacuation',
    'Food & Water',
    'Medical',
    'Shelter',
    'Other',
  ];

  final floodSituations = [
    'Water entering house',
    'House surrounded by water',
    'Trapped inside',
    'Vehicle stranded',
    'Already evacuated',
    'Other',
  ];

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> submitSOS() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (helpType == null) {
      showMessage('Please select the type of help needed.');
      return;
    }

    if (floodSituation == null) {
      showMessage('Please select the flood situation.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    setState(() {
      loading = true;
    });

    try {
      await FirebaseFirestore.instance.collection('sos_requests').add({
        'userId': user?.uid,

        'helpType': helpType,
        'floodSituation': floodSituation,
        'waterLevel': waterLevel,

        'adults': adults,
        'children': children,
        'elderly': elderly,
        'disabled': disabled,

        'address': addressController.text.trim(),
        'district': districtController.text.trim(),
        'state': stateController.text.trim(),
        'description': descriptionController.text.trim(),

        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Text('SOS Request Sent'),
            content: const Text(
              'Your flood assistance request has been '
              'submitted successfully.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onNavigateToTab(0);
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      showMessage('Failed to send request. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget personCounter(
    String title,
    int value,
    VoidCallback onMinus,
    VoidCallback onPlus,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 16)),

        Row(
          children: [
            IconButton(
              onPressed: value > 0 ? onMinus : null,
              icon: const Icon(Icons.remove_circle),
            ),

            Text('$value', style: const TextStyle(fontSize: 18)),

            IconButton(onPressed: onPlus, icon: const Icon(Icons.add_circle)),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flood Assistance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'SOS History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SosHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),

      body: SafeArea(
        child: Form(
          key: _formKey,

          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'Request Help',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 30),

                const Text(
                  'What help do you need?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: helpTypes.map((type) {
                    final selected = helpType == type;
                    return ChoiceChip(
                      label: Text(type),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          helpType = type;
                        });
                      },
                      selectedColor: const Color(0xFF7C9A92),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 30),

                const Text(
                  'Your Location',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Location',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: addressController,
                  decoration: InputDecoration(
                    hintText: 'Enter your current location',
                    prefixIcon: const Icon(Icons.location_on),

                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    errorBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your location.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 10),

                TextFormField(
                  controller: districtController,
                  decoration: InputDecoration(
                    hintText: 'Enter your current district',
                    prefixIcon: const Icon(Icons.location_on),

                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    errorBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your district.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 10),

                TextFormField(
                  controller: stateController,
                  decoration: InputDecoration(
                    hintText: 'Enter your current state',
                    prefixIcon: const Icon(Icons.location_on),

                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    errorBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your state.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 30),

                const Text(
                  'Flood Situation',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  initialValue: floodSituation,
                  decoration: InputDecoration(
                    hintText: 'Select your situation',
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  items: floodSituations.map((item) {
                    return DropdownMenuItem(value: item, child: Text(item));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      floodSituation = value;
                    });
                  },
                ),

                const SizedBox(height: 30),

                const Text(
                  'Current Water Level',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  initialValue: waterLevel,
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  items: const [
                    DropdownMenuItem(
                      value: 'Below ankle',
                      child: Text('Below ankle'),
                    ),
                    DropdownMenuItem(
                      value: 'Ankle to knee',
                      child: Text('Ankle to knee'),
                    ),
                    DropdownMenuItem(
                      value: 'Knee to waist',
                      child: Text('Knee to waist'),
                    ),
                    DropdownMenuItem(
                      value: 'Waist to chest',
                      child: Text('Waist to chest'),
                    ),
                    DropdownMenuItem(
                      value: 'Above chest',
                      child: Text('Above chest'),
                    ),
                  ],

                  onChanged: (value) {
                    setState(() {
                      waterLevel = value!;
                    });
                  },
                ),

                const SizedBox(height: 30),

                const Text(
                  'People Needing Help',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                personCounter(
                  'Adults',
                  adults,
                  () {
                    setState(() => adults--);
                  },
                  () {
                    setState(() => adults++);
                  },
                ),

                personCounter(
                  'Children',
                  children,
                  () {
                    setState(() => children--);
                  },
                  () {
                    setState(() => children++);
                  },
                ),

                personCounter(
                  'Elderly',
                  elderly,
                  () {
                    setState(() => elderly--);
                  },
                  () {
                    setState(() => elderly++);
                  },
                ),

                personCounter(
                  'Disabled / Injured',
                  disabled,
                  () {
                    setState(() => disabled--);
                  },
                  () {
                    setState(() => disabled++);
                  },
                ),

                const SizedBox(height: 25),

                const Text(
                  'Additional Information',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  controller: descriptionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Tell responders anything important...',
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton.icon(
                    onPressed: loading ? null : submitSOS,
                    icon: loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.warning_rounded,
                            color: Colors.black,
                          ),

                    label: Text(
                      loading ? 'SENDING...' : 'SEND SOS REQUEST',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      disabledBackgroundColor: Colors.red.shade400,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                const Center(
                  child: Text(
                    'Please only submit a request when assistance is needed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
