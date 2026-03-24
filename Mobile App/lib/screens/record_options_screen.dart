import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'stored_album_detail_screen.dart';

class RecordOptionsScreen extends StatefulWidget {
  @override
  _RecordOptionsScreenState createState() => _RecordOptionsScreenState();
}

class _RecordOptionsScreenState extends State<RecordOptionsScreen> {
  List<dynamic> _albums = [];
  List<dynamic> _filteredAlbums = [];
  bool _loading = false;
  String _searchQuery = '';

  Future<void> _fetchAlbums() async {
    setState(() {
      _loading = true;
    });
    try {
      List<dynamic> albums = await ApiService.getStoredAlbums();
      setState(() {
        _albums = albums;
        _applySearch();
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _applySearch() {
    setState(() {
      _filteredAlbums = _albums.where((album) {
        final name = album['collectionName']?.toLowerCase() ?? '';
        final artist = album['artistName']?.toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        return name.contains(query) || artist.contains(query);
      }).toList();

      // Sort so that favorited albums come to the top.
      _filteredAlbums.sort((a, b) {
        bool aFav = a['favoriteSlot'] != null && a['favoriteSlot'].toString().isNotEmpty;
        bool bFav = b['favoriteSlot'] != null && b['favoriteSlot'].toString().isNotEmpty;

        // Favorited albums come first.
        if (aFav && !bFav) return -1;
        if (!aFav && bFav) return 1;
        if (aFav && bFav) {
          int slotA = int.tryParse(a['favoriteSlot'].toString()) ?? 0;
          int slotB = int.tryParse(b['favoriteSlot'].toString()) ?? 0;
          return slotA.compareTo(slotB);
        }
        // Otherwise sort alphabetically by album name.
        String nameA = a['collectionName'] ?? '';
        String nameB = b['collectionName'] ?? '';
        return nameA.compareTo(nameB);
      });
    });
  }

  Future<void> _deleteAlbum(String collectionId) async {
    try {
      await ApiService.deleteAlbum(collectionId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Album deleted successfully.')),
      );
      // Clear the search query so the list refreshes to show all records.
      setState(() {
        _searchQuery = "";
      });
      _fetchAlbums();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error deleting album: $e')));
    }
  }

  /// Shows a dialog to choose a favorite slot for the given album.
  void _showFavoriteDialogForAlbum(Map<String, dynamic> album) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Set Favorite for ${album['collectionName']}'),
          content: Text('Choose a favorite slot (1-4) or remove favorite.'),
          actions: [
            TextButton(
              onPressed: () async {
                // Remove favorite by setting slot to 0.
                await _updateFavorite(album, 0);
                Navigator.of(context).pop();
              },
              child: Text('Remove'),
            ),
            ...List.generate(4, (index) {
              int slot = index + 1;
              return TextButton(
                onPressed: () async {
                  // Check if another album is already using this slot.
                  Map<String, dynamic>? conflict = _getAlbumWithFavoriteSlot(slot, album);
                  if (conflict != null) {
                    // Show confirmation dialog.
                    bool? confirm = await showDialog<bool>(
                      context: context,
                      builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text('Replace Favorite?'),
                          content: Text(
                              'Slot $slot is already used by "${conflict['collectionName']}" by ${conflict['artistName']}. Do you want to replace it?'),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).pop(false);
                              },
                              child: Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).pop(true);
                              },
                              child: Text('Replace'),
                            ),
                          ],
                        );
                      },
                    );
                    if (confirm != true) {
                      return;
                    }
                  }
                  await _updateFavorite(album, slot);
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

  /// Returns the album (other than the given one) that is already using the desired favorite slot.
  Map<String, dynamic>? _getAlbumWithFavoriteSlot(int slot, Map<String, dynamic> currentAlbum) {
    for (var album in _albums) {
      if (album['collectionId'] != currentAlbum['collectionId'] &&
          album['favoriteSlot'] != null &&
          album['favoriteSlot'].toString() == slot.toString()) {
        return album;
      }
    }
    return null;
  }

  /// Calls the API to update the favorite slot for the album and refreshes the list.
  Future<void> _updateFavorite(Map<String, dynamic> album, int slot) async {
    try {
      String collectionId = album['collectionId'];
      final response = await ApiService.favoriteAlbum(
          collectionId: collectionId, favoriteSlot: slot);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Favorite updated')));
      _fetchAlbums();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  /// Custom AppBar with clickable logo.
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          InkWell(
            onTap: () {
              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/', (route) => false);
            },
            child: Image.asset('assets/images/image.png', height: 32),
          ),
          SizedBox(width: 8),
          Text('Stored Album Records'),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchAlbums();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: TextField(
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Search Albums',
                      labelStyle: TextStyle(color: Colors.white70),
                      prefixIcon: Icon(Icons.search, color: Colors.white70),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      _searchQuery = value;
                      _applySearch();
                    },
                  ),
                ),
                Expanded(
                  child: _filteredAlbums.isEmpty
                      ? Center(
                          child: Text('No stored album records found.',
                              style: TextStyle(color: Colors.white)))
                      : ListView.builder(
                          itemCount: _filteredAlbums.length,
                          itemBuilder: (context, index) {
                            final album = _filteredAlbums[index];
                            return Card(
                              color: Colors.grey[850],
                              elevation: 3,
                              margin: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: album['artworkUrl100'] != null &&
                                        album['artworkUrl100'].isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          album['artworkUrl100'],
                                          width: 50,
                                          height: 50,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Icon(Icons.album,
                                        size: 50, color: Colors.white),
                                title: Text(album['collectionName'] ?? 'Unknown Album',
                                    style: TextStyle(color: Colors.white)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(album['artistName'] ?? 'Unknown Artist',
                                        style:
                                            TextStyle(color: Colors.white70)),
                                    if (album['favoriteSlot'] != null &&
                                        album['favoriteSlot'].toString().isNotEmpty)
                                      Text(
                                          'Favorite Slot: ${album['favoriteSlot']}',
                                          style: TextStyle(
                                              color: Colors.amber)),
                                  ],
                                ),
                                onTap: () {
                                  // Navigate to album details and refresh list when returning.
                                  Navigator.of(context)
                                      .push(MaterialPageRoute(
                                          builder: (context) =>
                                              StoredAlbumDetailScreen(
                                                  record: album)))
                                      .then((_) => _fetchAlbums());
                                },
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(Icons.star,
                                          color: (album['favoriteSlot'] != null &&
                                                  album['favoriteSlot']
                                                      .toString()
                                                      .isNotEmpty)
                                              ? Colors.yellow
                                              : Colors.white),
                                      tooltip: 'Set Favorite',
                                      onPressed: () {
                                        _showFavoriteDialogForAlbum(album);
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.delete, color: Colors.red),
                                      tooltip: 'Delete Album',
                                      onPressed: () {
                                        _deleteAlbum(album['collectionId']);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _fetchAlbums,
        child: Icon(Icons.refresh),
        tooltip: 'Refresh Records',
      ),
    );
  }
}
