import 'package:flutter/material.dart';
import '../constants.dart'; // For jumpBoxBlue if needed.
import '../services/api_service.dart';
import 'music_result_screen.dart';

class KeywordsScreen extends StatelessWidget {
  final List<dynamic> webEntities;
  const KeywordsScreen({Key? key, required this.webEntities}) : super(key: key);

  /// Custom AppBar with clickable logo.
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          InkWell(
            onTap: () {
              Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
            },
            child: Image.asset('assets/images/image.png', height: 32),
          ),
          SizedBox(width: 8),
          Text('Select a Keyword'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Convert web entities to a list of keyword strings.
    List<String> keywords = webEntities
        .map<String>((entity) => entity['description'] as String)
        .toList();

    return Scaffold(
      appBar: _buildAppBar(context),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: GridView.builder(
                itemCount: keywords.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  String keyword = keywords[index];
                  return Card(
                    color: Colors.grey[850],
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: InkWell(
                      onTap: () async {
                        try {
                          final result = await ApiService.searchMusic(album: keyword);
                          Navigator.of(context).push(
                            PageRouteBuilder(
                              pageBuilder: (context, animation, secondaryAnimation) =>
                                  MusicResultScreen(
                                    result: result,
                                    query: keyword,
                                  ),
                              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                return FadeTransition(opacity: animation, child: child);
                              },
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text('Error: $e')));
                        }
                      },
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(keyword, textAlign: TextAlign.center, style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                _showManualSearchDialog(context);
              },
              child: Text('Manual Search'),
              style: ElevatedButton.styleFrom(foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  void _showManualSearchDialog(BuildContext context) {
    TextEditingController albumController = TextEditingController();
    TextEditingController artistController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.grey[850],
          title: Text('Manual Search', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: albumController,
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Album (required)',
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: 'Enter album name',
                  hintStyle: TextStyle(color: Colors.white38),
                ),
              ),
              SizedBox(height: 12),
              TextField(
                controller: artistController,
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Artist (optional)',
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: 'Enter artist name',
                  hintStyle: TextStyle(color: Colors.white38),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                String album = albumController.text.trim();
                String artist = artistController.text.trim();
                if (album.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Album name is required.')),
                  );
                  return;
                }
                try {
                  final result = await ApiService.searchMusic(album: album, artist: artist);
                  Navigator.of(context, rootNavigator: true).push(
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          MusicResultScreen(
                              result: result,
                              query: '$album${artist.isNotEmpty ? " - " + artist : ""}'),
                      transitionsBuilder: (context, animation, secondaryAnimation, child) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: Text('Search', style: TextStyle(color: Colors.white)),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
}
