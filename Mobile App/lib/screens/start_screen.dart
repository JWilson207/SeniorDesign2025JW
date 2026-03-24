import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'record_options_screen.dart';
import 'motor_control_screen.dart';
import 'queue_screen.dart';
import '../widgets/record_collection_button.dart';

class StartScreen extends StatelessWidget {
  /// Helper widget to build a navigation card.
  Widget _buildNavCard({
    required BuildContext context,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.grey[900],
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(24.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Custom AppBar with clickable Jump Box logo.
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          InkWell(
            onTap: () {
              // Navigate to home by removing all routes.
              Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
            },
            child: Image.asset(
              'assets/images/image.png',
              height: 32,
            ),
          ),
          SizedBox(width: 8),
          Text('Jump Box Music Finder'),
        ],
      ),
      actions: [RecordCollectionButton()],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 1.2,
            colors: [Colors.grey.shade900, Colors.black],
          ),
        ),
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildNavCard(
                  context: context,
                  label: 'Process Image',
                  icon: Icons.camera_alt,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => HomeScreen()),
                  ),
                ),
                SizedBox(height: 16),
                _buildNavCard(
                  context: context,
                  label: 'Record Options',
                  icon: Icons.library_music,
                  onTap: () => Navigator.of(context).pushNamed('/records'),
                ),
                SizedBox(height: 16),
                _buildNavCard(
                  context: context,
                  label: 'Motor Control',
                  icon: Icons.settings,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => MotorControlScreen()),
                  ),
                ),
                SizedBox(height: 16),
                _buildNavCard(
                  context: context,
                  label: 'Queue',
                  icon: Icons.queue_music,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => QueueScreen()),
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
