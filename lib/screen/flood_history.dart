import 'package:floodaid_flutter/model/status_model.dart';
import 'package:flutter/material.dart';

class FloodHistory extends StatelessWidget {
  final String state;
  final List<FloodStatus> history;

  const FloodHistory({super.key, required this.state, required this.history});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$state History')),
      body: history.isEmpty
          ? const Center(child: Text('No history available'))
          : ListView.builder(
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ListTile(
                    leading: Builder(
                      builder: (context) {
                        final status = item.status.toLowerCase();

                        IconData icon;
                        Color iconColor;

                        switch (status) {
                          case 'normal':
                            icon = Icons.check_circle;
                            iconColor = Colors.green;
                            break;

                          case 'alert':
                            icon = Icons.crisis_alert_outlined;
                            iconColor = const Color(0xFFDFDF3F);
                            break;

                          case 'warning':
                            icon = Icons.warning;
                            iconColor = Colors.orange;
                            break;

                          case 'danger':
                            icon = Icons.dangerous;
                            iconColor = Colors.red;
                            break;

                          default:
                            icon = Icons.help_outline;
                            iconColor = Colors.grey;
                        }

                        return Icon(
                          icon,
                          color: iconColor,
                        );
                      },
                    ),
                    title: Text(item.status.toUpperCase()),
                    subtitle: Text(item.updatedAt),
                  ),
                );
              },
            ),
    );
  }
}
