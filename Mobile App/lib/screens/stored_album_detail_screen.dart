import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class StoredAlbumDetailScreen extends StatefulWidget {
  final Map<String, dynamic> record;

  const StoredAlbumDetailScreen({Key? key, required this.record}) : super(key: key);

  @override
  _StoredAlbumDetailScreenState createState() => _StoredAlbumDetailScreenState();
}

class _StoredAlbumDetailScreenState extends State<StoredAlbumDetailScreen> {
  Map<String, dynamic>? albumData;

  @override
  void initState() {
    super.initState();
    albumData = widget.record;
  }

  Map<String, dynamic>? _parseRawData() {
    try {
      final raw = widget.record['rawData'];
      if (raw != null && raw is String) {
        return json.decode(raw) as Map<String, dynamic>;
      }
    } catch (e) {
      // If parsing fails, return null.
    }
    return null;
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    int minutes = duration.inMinutes;
    int seconds = duration.inSeconds.remainder(60);
    return '$minutes:${twoDigits(seconds)}';
  }

  void _showFavoriteDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Set Favorite Slot'),
          content: Text('Choose a favorite slot (1-4) or remove favorite.'),
          actions: [
            TextButton(
              onPressed: () async {
                // Remove favorite (set to 0)
                await _updateFavorite(0);
                Navigator.of(context).pop();
              },
              child: Text('Remove'),
            ),
            ...List.generate(4, (index) {
              int slot = index + 1;
              return TextButton(
                onPressed: () async {
                  await _updateFavorite(slot);
                  Navigator.of(context).pop();
                },
                child: Text('Slot $slot'),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _updateFavorite(int slot) async {
    try {
      String collectionId = widget.record['collectionId'];
      final response = await ApiService.favoriteAlbum(
          collectionId: collectionId, favoriteSlot: slot);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Favorite updated')));
      // Optionally update local state:
      setState(() {
        widget.record['favoriteSlot'] = slot == 0 ? '' : slot.toString();
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lookupResult = _parseRawData();
    final albumInfo = (lookupResult != null &&
            lookupResult['results'] is List &&
            lookupResult['results'].isNotEmpty)
        ? lookupResult['results'][0] as Map<String, dynamic>
        : {
            'collectionName': widget.record['collectionName'],
            'artistName': widget.record['artistName'],
            'artworkUrl100': widget.record['artworkUrl100']
          };

    final List<dynamic> tracks = (lookupResult != null &&
            lookupResult['results'] is List &&
            lookupResult['results'].length > 1)
        ? lookupResult['results']
            .where((item) => item['wrapperType'] == 'track')
            .toList()
        : [];

    final String albumName =
        albumInfo['collectionName'] != null ? albumInfo['collectionName'] : 'Unknown Album';
    final String artistName =
        albumInfo['artistName'] != null ? albumInfo['artistName'] : 'Unknown Artist';
    final String artworkUrl =
        albumInfo['artworkUrl100'] != null ? albumInfo['artworkUrl100'] : '';
    String favoriteSlot = widget.record['favoriteSlot'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            InkWell(
              onTap: () {
                Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
              },
              child: Image.asset('assets/images/image.png', height: 32),
            ),
            SizedBox(width: 8),
            Text('Album Details'),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.star, color: favoriteSlot.isNotEmpty ? Colors.yellow : Colors.white),
            onPressed: _showFavoriteDialog,
            tooltip: 'Set Favorite',
          ),
          IconButton(
            icon: Icon(Icons.library_music),
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (artworkUrl.isNotEmpty)
              Center(
                child: Card(
                  color: Colors.grey[850],
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Image.network(artworkUrl, height: 150),
                  ),
                ),
              ),
            SizedBox(height: 10),
            Center(
              child: Text(
                albumName,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            Center(child: Text(artistName, style: TextStyle(color: Colors.white70))),
            if (favoriteSlot.isNotEmpty)
              Center(child: Text('Favorite Slot: $favoriteSlot', style: TextStyle(color: Colors.amber))),
            SizedBox(height: 20),
            Text('Tracks:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            SizedBox(height: 10),
            tracks.isNotEmpty
                ? ListView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemCount: tracks.length,
                    itemBuilder: (context, index) {
                      var track = tracks[index];
                      return Card(
                        color: Colors.grey[850],
                        elevation: 2,
                        margin: EdgeInsets.symmetric(vertical: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        child: ListTile(
                          title: Text(track['trackName'] ?? 'Unknown Track', style: TextStyle(color: Colors.white)),
                          subtitle: track['trackTimeMillis'] != null
                              ? Text(_formatDuration(Duration(milliseconds: track['trackTimeMillis'])), style: TextStyle(color: Colors.white70))
                              : null,
                        ),
                      );
                    },
                  )
                : Text('No tracks found.', style: TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
