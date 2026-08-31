import 'package:floodaid_flutter/model/status_model.dart';
import 'package:floodaid_flutter/services/data_services.dart';
import 'package:flutter/material.dart';

class FloodHistory extends StatefulWidget {
  final String stateCode;
  final String districtName;
  final String stationId;
  final String stationName;

  const FloodHistory({
    super.key,
    required this.stateCode,
    required this.districtName,
    required this.stationId,
    required this.stationName,
  });

  @override
  State<FloodHistory> createState() => _FloodHistoryState();
}

class _FloodHistoryState extends State<FloodHistory> {
  List<FloodStatus> history = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final data = await FloodDataService.getStationHistory(
        stateCode: widget.stateCode,
        districtName: widget.districtName,
        stationId: widget.stationId,
      );

      if (!mounted) return;

      setState(() {
        history = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.stationName),
        actions: [
          IconButton(
            icon: const Icon(Icons.push_pin),
            tooltip: 'Monitor this station',
            onPressed: () async {
              await FloodDataService.saveMonitoredStation(
                stationId: widget.stationId,
                stationName: widget.stationName,
                stateCode: widget.stateCode,
                // stateName: widget.,
                districtName: widget.districtName,
              );

              if (!mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Station is now being monitored on your dashboard',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 50,
                      color: Colors.red,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Unable to load history',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(errorMessage!, textAlign: TextAlign.center),

                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: loadHistory,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : history.isEmpty
          ? const Center(child: Text('No history available'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    title: Text(item.status.toUpperCase()),
                    subtitle: Text(item.updatedAt),
                  ),
                );
              },
            ),
    );
  }
}
