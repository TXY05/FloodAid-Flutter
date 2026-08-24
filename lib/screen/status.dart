import 'package:floodaid_flutter/model/status_model.dart';
import 'package:floodaid_flutter/screen/flood_history.dart';
import 'package:floodaid_flutter/services/data_services.dart';
import 'package:flutter/material.dart';

class StatusScreen extends StatefulWidget {
  const StatusScreen({super.key});

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  List<FloodStatus> floodData = [];

  @override
  void initState() {
    super.initState();
    loadFloodData();
  }

  Future<void> loadFloodData() async {
    try {
      final List<FloodStatus> data =
          await FloodDataService.getAllWaterLevelHistory();

      setState(() {
        floodData = data;
      });
    } catch (e) {
      print('Error loading flood history: $e');
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final Map<String, FloodStatus> uniqueStates = {};

    for (final item in floodData) {
      uniqueStates[item.state] = item;
    }

    final statusList = uniqueStates.values.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Flood Status"),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              "Tap a location below to view details",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.check_circle, color: Colors.green, size: 20),
                SizedBox(width: 4),
                Text(
                  "Safe",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 24),
                Icon(Icons.warning, color: Colors.red, size: 20),
                SizedBox(width: 4),
                Text(
                  "Flooded",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Expanded(
              child: ListView.builder(
                itemCount: statusList.length,
                itemBuilder: (context, index) {
                  final floodStatus = statusList[index];

                  Color statusColor;
                  IconData statusIcon;

                  switch (floodStatus.status) {
                    case 'normal':
                      statusColor = Colors.green;
                      statusIcon = Icons.check_circle;
                      break;

                    case 'alert':
                      statusColor = Colors.amberAccent;
                      statusIcon = Icons.crisis_alert_outlined;
                      break;

                    case 'warning':
                      statusColor = Colors.orange;
                      statusIcon = Icons.warning;
                      break;

                    case 'danger':
                      statusColor = Colors.red;
                      statusIcon = Icons.dangerous;
                      break;

                    default:
                      statusColor = Colors.grey;
                      statusIcon = Icons.warning;
                  }

                  return Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 0,
                      vertical: 8,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        final selectedHistory = floodData
                            .where((item) => item.state == floodStatus.state)
                            .toList();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FloodHistory(
                              state: floodStatus.state,
                              history: selectedHistory,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                floodStatus.state,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),

                            Icon(statusIcon, color: statusColor, size: 24),

                            const SizedBox(width: 8),

                            Text(
                              floodStatus.status.toUpperCase(),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
