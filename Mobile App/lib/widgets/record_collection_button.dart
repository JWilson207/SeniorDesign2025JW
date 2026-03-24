import 'package:flutter/material.dart';

/// A reusable widget for navigating to the Record Options screen.
class RecordCollectionButton extends StatelessWidget {
  const RecordCollectionButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.library_music, color: Colors.white),
      onPressed: () {
        Navigator.of(context).pushNamed('/records');
      },
    );
  }
}
