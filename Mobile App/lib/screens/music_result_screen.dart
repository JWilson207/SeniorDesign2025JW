import 'package:flutter/material.dart';
import '../constants.dart'; // If needed.
import '../services/api_service.dart';
import '../widgets/record_collection_button.dart';

class MusicResultScreen extends StatefulWidget {
  final Map<String, dynamic> result;
  final String query;
  final bool isStored;

  const MusicResultScreen({
    Key? key,
    required this.result,
    required this.query,
    this.isStored = false,
  }) : super(key: key);

  @override
  _MusicResultScreenState createState() => _MusicResultScreenState();
}

class _MusicResultScreenState extends State<MusicResultScreen> {
  late Map<String, dynamic> _lookupResult;
  bool _loadingLookup = false;

  @override
  void initState() {
    super.initState();
    _lookupResult = widget.result;
    if (_needsLookup()) {
      _fetchLookupDetails();
    }
  }

  bool _needsLookup() {
    if (_lookupResult['results'] is List &&
        _lookupResult['results'].length == 1 &&
        _lookupResult['results'][0]['wrapperType'] == 'collection') {
      return true;
    }
    return false;
  }

  Future<void> _fetchLookupDetails() async {
    setState(() {
      _loadingLookup = true;
    });
    try {
      final albumInfo = _lookupResult['results'][0];
      final collectionId = albumInfo['collectionId'].toString();
      final lookupData = await ApiService.lookupAlbumDetails(collectionId);
      setState(() {
        _lookupResult = lookupData;
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error fetching album details: $e')));
    } finally {
      setState(() {
        _loadingLookup = false;
      });
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    int minutes = duration.inMinutes;
    int seconds = duration.inSeconds.remainder(60);
    return '$minutes:${twoDigits(seconds)}';
  }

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
        // Changed title from 'Results for "album name"' to a simpler title.
        Text('Album Details'),
      ],
    ),
    actions: [RecordCollectionButton()],
  );
}


  @override
  Widget build(BuildContext context) {
    if (_loadingLookup) {
      return Scaffold(
        appBar: _buildAppBar(context),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_lookupResult.containsKey('error')) {
      return Scaffold(
        appBar: _buildAppBar(context),
        body: Center(child: Text('Error: ${_lookupResult['error']}', style: TextStyle(color: Colors.white))),
      );
    }

    if (_lookupResult['resultCount'] == null ||
        _lookupResult['results'] == null ||
        _lookupResult['resultCount'] == 0) {
      return Scaffold(
        appBar: _buildAppBar(context),
        body: Center(child: Text('No album found for "${widget.query}".', style: TextStyle(color: Colors.white))),
      );
    }

    Map<String, dynamic>? albumInfo;
    List<dynamic> tracks = [];
    for (var item in _lookupResult['results']) {
      if (item['wrapperType'] == 'collection') {
        albumInfo = item;
      } else if (item['wrapperType'] == 'track') {
        tracks.add(item);
      }
    }
    albumInfo ??= _lookupResult['results'][0];

    String albumName = albumInfo!['collectionName'] ?? 'Unknown Album';
    String artistName = albumInfo['artistName'] ?? 'Unknown Artist';
    String artworkUrl = albumInfo['artworkUrl100'] ?? '';

    return Scaffold(
      appBar: _buildAppBar(context),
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
            SizedBox(height: 20),
            // Inside MusicResultScreen (in the widget that stores album info)
            if (!widget.isStored)
              Center(
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      final response = await ApiService.storeAlbum(_lookupResult);
                      // Show a dialog pop-up to confirm album saved.
                      showDialog(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            backgroundColor: Colors.grey[850],
                            title: Text("Album Saved", style: TextStyle(color: Colors.white)),
                            content: Text(response['message'] ?? 'Album stored successfully.',
                                style: TextStyle(color: Colors.white70)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: Text("OK", style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          );
                        },
                      );
                    } catch (e) {
                      if (e.toString().contains('Album already stored')) {
                        showDialog(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              backgroundColor: Colors.grey[850],
                              title: Text("Error", style: TextStyle(color: Colors.white)),
                              content: Text("Album already stored.", style: TextStyle(color: Colors.white70)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text("OK", style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            );
                          },
                        );
                      } else {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text('Error storing album: $e')));
                      }
                    }
                  },
                  child: Text('Store Album Info'),
                  style: ElevatedButton.styleFrom(foregroundColor: Colors.white),
                ),
              ),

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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        margin: EdgeInsets.symmetric(vertical: 4),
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
