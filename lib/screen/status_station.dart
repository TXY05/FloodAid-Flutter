import 'package:floodaid_flutter/model/status_model.dart';
import 'package:floodaid_flutter/screen/flood_history.dart';
import 'package:floodaid_flutter/services/data_services.dart';
import 'package:flutter/material.dart';

class StationScreen extends StatefulWidget {
  final String stateCode;
  final String stateName;
  final String districtName;

  const StationScreen({
    super.key,
    required this.stateCode,
    required this.stateName,
    required this.districtName,
  });

  @override
  State<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends State<StationScreen> {
  List<FloodStatus> stations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadStations();
  }

  Future<void> loadStations() async {
    try {
      final data = await FloodDataService.getStations(
        widget.stateCode,
        widget.districtName,
      );

      if (!mounted) return;

      setState(() {
        stations = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'normal':
        return Colors.green;

      case 'alert':
        return Colors.amber;

      case 'warning':
        return Colors.orange;

      case 'danger':
        return Colors.red;

      default:
        return Colors.grey;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'normal':
        return Icons.check_circle;

      case 'alert':
        return Icons.crisis_alert;

      case 'warning':
        return Icons.warning;

      case 'danger':
        return Icons.dangerous;

      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.districtName)),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: stations.length,
              itemBuilder: (context, index) {
                final station = stations[index];

                final color = getStatusColor(station.status);

                final icon = getStatusIcon(station.status);

                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: Icon(icon, color: color),
                    title: Text(
                      station.stationName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      station.status.toUpperCase(),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FloodHistory(
                            stateCode: widget.stateCode,
                            districtName: widget.districtName,
                            stationId: station.stationId,
                            stationName: station.stationName,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
