// File: motor_control_screen.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class MotorControlScreen extends StatefulWidget {
  @override
  _MotorControlScreenState createState() => _MotorControlScreenState();
}

class _MotorControlScreenState extends State<MotorControlScreen> {
  /// Calls the playDisc endpoint with the given disc number and side.
  Future<void> _playDisc(int disc, String side) async {
    try {
      final response = await ApiService.playDisc(disc: disc, side: side);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Command sent successfully.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  /// Calls the autoHome endpoint.
  Future<void> _autoHome() async {
    try {
      final response = await ApiService.autoHome();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Auto home command sent successfully.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // We want a grid with 4 rows and 2 columns:
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            InkWell(
              onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false),
              child: Image.asset('assets/images/image.png', height: 32),
            ),
            SizedBox(width: 8),
            Text('Vinyl Selector'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.all(16),
              itemCount: 8, // 4 discs × 2 sides
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2, // Adjust as needed for button shape
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemBuilder: (context, index) {
                // Compute row and column. Row 0 to 3, column 0 for side 'A', column 1 for 'B'
                int row = index ~/ 2; 
                int col = index % 2;
                int disc = row + 1;
                String side = col == 0 ? 'A' : 'B';
                return ElevatedButton(
                  onPressed: () => _playDisc(disc, side),
                  child: Text('Disc $disc Side $side', style: TextStyle(fontSize: 20)),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: ElevatedButton(
              onPressed: _autoHome,
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
              child: Text('Auto Home', style: TextStyle(fontSize: 24)),
            ),
          ),
        ],
      ),
    );
  }
}
