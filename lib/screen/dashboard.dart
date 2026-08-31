import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:floodaid_flutter/model/status_model.dart';
import 'package:floodaid_flutter/screen/profile.dart';
import 'package:floodaid_flutter/screen/sos_history.dart';
import 'package:floodaid_flutter/services/data_services.dart';
import 'package:flutter/material.dart';

class Dashboard extends StatefulWidget {
  final Function(int) onNavigateToTab;
  final VoidCallback onToggleTheme;

  const Dashboard({
    super.key,
    required this.onNavigateToTab,
    required this.onToggleTheme,
  });

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  FloodStatus? currentFloodStatus;

  Map<String, dynamic>? monitoredStation;
  List<Map<String, dynamic>> sosRequests = [];
  bool isLoadingSos = true;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadMonitoredStation();
    loadSosRequests();
  }

  Future<void> loadSosRequests() async {
    try {
      final data = await FloodDataService.getMySosRequests();

      if (!mounted) return;

      setState(() {
        sosRequests = data;
        isLoadingSos = false;
      });
    } catch (e) {

      if (!mounted) return;

      setState(() {
        isLoadingSos = false;
      });
    }
  }

  Future<void> loadMonitoredStation() async {
    try {
      final station = await FloodDataService.getMonitoredStation();

      if (!mounted) return;

      if (station == null) {
        setState(() {
          monitoredStation = null;
          currentFloodStatus = null;
          isLoading = false;
        });

        return;
      }

      final status = await FloodDataService.getMonitoredStationStatus();

      if (!mounted) return;

      setState(() {
        monitoredStation = station;
        currentFloodStatus = status;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FloodAid'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'User Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              )
            else
              FloodStatusHeader(
                status: currentFloodStatus,
                monitoredStation: monitoredStation,
                onChooseStation: () {
                  widget.onNavigateToTab(2);
                },
              ),

            const SizedBox(height: 40),

            SosRequestHistory(
              requests: sosRequests,
              isLoading: isLoadingSos,
              onViewAll: () {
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
      ),
    );
  }
}

class FloodStatusHeader extends StatelessWidget {
  final FloodStatus? status;
  final Map<String, dynamic>? monitoredStation;
  final VoidCallback onChooseStation;

  const FloodStatusHeader({
    super.key,
    required this.status,
    required this.monitoredStation,
    required this.onChooseStation,
  });

  Color _getStatusColor(String status) {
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

  IconData _getStatusIcon(String status) {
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

  String _getStatusMessage(String status) {
    switch (status.toLowerCase()) {
      case 'normal':
        return 'Safe';

      case 'alert':
        return 'Alert';

      case 'warning':
        return 'Warning';

      case 'danger':
        return 'Danger';

      default:
        return 'Unknown Status';
    }
  }

  @override
  Widget build(BuildContext context) {
    // ----------------------------------------------------------
    // NO MONITORED STATION
    // ----------------------------------------------------------

    if (status == null || monitoredStation == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_off, size: 64, color: Colors.grey),

          const SizedBox(height: 16),

          const Text(
            'No station selected',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          const Text(
            'Select a station from Flood Status '
            'to monitor it here.',
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: onChooseStation,
            icon: const Icon(Icons.location_on),
            label: const Text('Choose Station'),
          ),
        ],
      );
    }

    // ----------------------------------------------------------
    // MONITORED STATION
    // ----------------------------------------------------------

    final currentStatus = status!.status.toLowerCase();

    final color = _getStatusColor(currentStatus);

    final icon = _getStatusIcon(currentStatus);

    final message = _getStatusMessage(currentStatus);

    final stationName =
        monitoredStation!['stationName']?.toString() ?? status!.stationName;

    final districtName =
        monitoredStation!['districtName']?.toString() ?? status!.district;

    final stateName =
        monitoredStation!['stateName']?.toString() ?? status!.state;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 64, color: color),

        const SizedBox(height: 12),

        Text(
          message,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),

        const SizedBox(height: 20),

        Text(
          stationName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 4),

        Text(
          '$districtName, $stateName',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),

        const SizedBox(height: 16),

        if (status!.waterLevel != null)
          Text(
            'Water Level: '
            '${status!.waterLevel} m',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}

class FeatureCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onClick;

  const FeatureCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.size,
    required this.onClick,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 6,
      child: InkWell(
        onTap: onClick,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: size,
          height: size,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SosRequestHistory extends StatelessWidget {
  final List<Map<String, dynamic>> requests;
  final bool isLoading;
  final VoidCallback onViewAll;

  const SosRequestHistory({
    super.key,
    required this.requests,
    required this.isLoading,
    required this.onViewAll,
  });

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;

      case 'rejected':
        return Colors.red;

      case 'completed':
        return Colors.blue;

      case 'cancelled':
        return Colors.grey;

      default:
        return Colors.orange;
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) {
      return 'Unknown date';
    }

    if (value is Timestamp) {
      final date = value.toDate();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'SOS Request History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            TextButton(onPressed: onViewAll, child: const Text('View All')),
          ],
        ),

        const SizedBox(height: 12),

        if (isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (requests.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.sos_outlined,
                      size: 45,
                      color: Colors.grey,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'No SOS requests',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'Your SOS request history '
                      'will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];

              final status = request['status']?.toString() ?? 'unknown';

              final statusColor = _getStatusColor(status);

              final helpType = request['helpType']?.toString() ?? 'SOS Request';

              final district = request['district']?.toString() ?? '';

              final state = request['state']?.toString() ?? '';

              final date = _formatDate(request['createdAt']);

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    helpType,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),

                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text('$district, $state'),
                      const SizedBox(height: 2),
                      Text(date),
                      const SizedBox(height: 4),
                      Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  isThreeLine: true,
                ),
              );
            },
          ),
      ],
    );
  }
}
