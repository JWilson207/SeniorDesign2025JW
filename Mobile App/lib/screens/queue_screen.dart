import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'stored_album_detail_screen.dart';

class QueueScreen extends StatefulWidget {
  @override
  _QueueScreenState createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  List<dynamic> favoriteAlbums = [];
  List<dynamic> currentQueue = [];
  bool _loadingFavs = false;
  bool _loadingQueue = false;
  bool _isPlaying = false; // Tracks if the current now–playing disk is already playing

  @override
  void initState() {
    super.initState();
    _fetchFavorites().then((_) {
      _fetchQueue().then((_) {
        _playNowPlaying();
      });
    });
  }

  /// Fetch stored albums from the backend that have a favorite slot defined.
  Future<void> _fetchFavorites() async {
    setState(() {
      _loadingFavs = true;
    });
    try {
      List<dynamic> albums = await ApiService.getStoredAlbums();
      setState(() {
        favoriteAlbums = albums.where((album) {
          return album['favoriteSlot'] != null &&
              album['favoriteSlot'].toString().isNotEmpty;
        }).toList();
        // Optional: sort favorites by their slot number.
        favoriteAlbums.sort((a, b) {
          int slotA = int.tryParse(a['favoriteSlot'].toString()) ?? 0;
          int slotB = int.tryParse(b['favoriteSlot'].toString()) ?? 0;
          return slotA.compareTo(slotB);
        });
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching favorites: $e')));
    } finally {
      setState(() {
        _loadingFavs = false;
      });
    }
  }

  /// Fetch the current queue from the backend.
  Future<void> _fetchQueue() async {
    setState(() {
      _loadingQueue = true;
    });
    try {
      List<dynamic> queue = await ApiService.getQueue();
      setState(() {
        currentQueue = queue;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching queue: $e')));
    } finally {
      setState(() {
        _loadingQueue = false;
      });
    }
  }

  /// Add an album to the queue (invoked from the favorites modal).
  Future<void> _queueAlbum(String collectionId, String side) async {
    try {
      await ApiService.addToQueue(collectionId: collectionId, side: side);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Album queued (Side $side).')));
      await _fetchQueue();
      // If this is the only item and nothing is playing yet, process it.
      if (currentQueue.isNotEmpty && !_isPlaying) {
        await _playNowPlaying();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error queuing album: $e')));
    }
  }

  /// Remove a queue item by its index.
  Future<void> _removeQueueItem(String index) async {
    try {
      await ApiService.removeFromQueue(index: int.parse(index));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Queue item removed.')));
      await _fetchQueue();
      if (currentQueue.isNotEmpty) {
        await _playNowPlaying();
      } else {
        setState(() => _isPlaying = false);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error removing queue item: $e')));
    }
  }

  /// Skip the current now–playing item: remove it from the queue and play the next one.
  Future<void> _skipNowPlaying() async {
    if (currentQueue.isNotEmpty) {
      var topItem = currentQueue.first;
      try {
        await ApiService.removeFromQueue(index: int.parse(topItem['index']));
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Skipped now–playing item.')));
        await _fetchQueue();
        if (currentQueue.isNotEmpty) {
          setState(() => _isPlaying = false);
          await _playNowPlaying();
        } else {
          setState(() => _isPlaying = false);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error skipping item: $e')));
      }
    }
  }

  /// Plays the now–playing item only if not already playing.
  Future<void> _playNowPlaying() async {
    if (_isPlaying) {
      print("Disk is already playing. Skipping play command.");
      return;
    }
    if (currentQueue.isNotEmpty) {
      var nowPlaying = currentQueue.first;
      String collectionId = nowPlaying['collectionId'];
      String side = nowPlaying['side'];
      // Look up the corresponding stored album from favorites.
      Map<String, dynamic>? album = favoriteAlbums.firstWhere(
        (a) => a['collectionId'].toString() == collectionId.toString(),
        orElse: () => null,
      );
      if (album != null && album['favoriteSlot'] != null && album['favoriteSlot'].toString().isNotEmpty) {
        int slot = int.tryParse(album['favoriteSlot'].toString()) ?? 1;
        try {
          final response = await ApiService.playDisc(disc: slot, side: side);
          print("Playing disk: Favorite Slot $slot on Side $side, response: $response");
          setState(() {
            _isPlaying = true;
          });
        } catch (e) {
          print("Error playing now–playing item: $e");
        }
      } else {
        print("No stored album found with valid favorite slot for collectionId: $collectionId");
      }
    }
  }

  /// Opens the modal that displays favorites from which to add to the queue.
  void _showFavoritesModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      backgroundColor: Colors.grey[900],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          child: SingleChildScrollView(
            child: Padding(
              padding: MediaQuery.of(context).viewInsets.add(EdgeInsets.all(16)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Add from Favorites',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  SizedBox(height: 16),
                  favoriteAlbums.isEmpty
                      ? Text('No favorites set.', style: TextStyle(color: Colors.white))
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          itemCount: favoriteAlbums.length,
                          itemBuilder: (context, index) {
                            final album = favoriteAlbums[index];
                            return Card(
                              color: Colors.grey[850],
                              margin: EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        album['artworkUrl100'] != null && album['artworkUrl100'].isNotEmpty
                                            ? ClipRRect(
                                                borderRadius: BorderRadius.circular(8),
                                                child: Image.network(
                                                  album['artworkUrl100'],
                                                  width: 50,
                                                  height: 50,
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            : Icon(Icons.album, size: 50, color: Colors.white),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            album['collectionName'] ?? 'Unknown Album',
                                            style: TextStyle(color: Colors.white, fontSize: 16),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _queueAlbum(album['collectionId'], 'A');
                                          },
                                          child: Text('Side A'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Theme.of(context).colorScheme.primary,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _queueAlbum(album['collectionId'], 'B');
                                          },
                                          child: Text('Side B'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Theme.of(context).colorScheme.primary,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _queueAlbum(album['collectionId'], 'Both');
                                          },
                                          child: Text('Both'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Theme.of(context).colorScheme.primary,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                  SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Build the now–playing card that shows the current album.
  Widget _buildNowPlayingCard(Map<String, dynamic> item) {
    String collectionId = item['collectionId'];
    String side = item['side'];
    Map<String, dynamic>? album = favoriteAlbums.firstWhere(
      (a) => a['collectionId'].toString() == collectionId.toString(),
      orElse: () => null,
    );
    String albumName = album != null ? album['collectionName'] : 'Album $collectionId';
    String diskInfo = '';
    if (album != null && album['favoriteSlot'] != null && album['favoriteSlot'].toString().isNotEmpty) {
      diskInfo = 'Disk: ${album['favoriteSlot']}';
    }
    return Card(
      color: Colors.grey[850],
      margin: EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (album != null && album['artworkUrl100'] != null && album['artworkUrl100'].isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  album['artworkUrl100'],
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                ),
              )
            else
              Icon(Icons.album, size: 100, color: Colors.white),
            SizedBox(height: 12),
            Text(
              albumName,
              style: TextStyle(fontSize: 18, color: Colors.white),
            ),
            if (diskInfo.isNotEmpty)
              Text(diskInfo, style: TextStyle(fontSize: 16, color: Colors.white70)),
            SizedBox(height: 12),
            Text('Side: $side', style: TextStyle(color: Colors.white70)),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(
                    !_isPlaying ? Icons.play_circle_filled : Icons.pause_circle_filled,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: () {
                    if (!_isPlaying) {
                      _playNowPlaying();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Disk is already playing.")),
                      );
                    }
                  },
                ),
                SizedBox(width: 20),
                IconButton(
                  icon: Icon(Icons.skip_next,
                      size: 40, color: Theme.of(context).colorScheme.primary),
                  onPressed: _skipNowPlaying,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build a card for queue items (other than now–playing).
  Widget _buildQueueItemCard(Map<String, dynamic> item) {
    String collectionId = item['collectionId'];
    String side = item['side'];
    Map<String, dynamic>? album = favoriteAlbums.firstWhere(
      (a) => a['collectionId'].toString() == collectionId.toString(),
      orElse: () => null,
    );
    return Card(
      color: Colors.grey[850],
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: album != null && album['artworkUrl100'] != null && album['artworkUrl100'].isNotEmpty
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  album['artworkUrl100'],
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                ),
              )
            : Icon(Icons.album, size: 50, color: Colors.white),
        title: Text(
          album != null ? album['collectionName'] : 'Album $collectionId',
          style: TextStyle(color: Colors.white),
        ),
        subtitle: Text('Side: $side', style: TextStyle(color: Colors.white70)),
        trailing: IconButton(
          icon: Icon(Icons.delete, color: Colors.red),
          onPressed: () {
            _removeQueueItem(item['index']);
          },
        ),
        onTap: () {
          if (album != null) {
            Navigator.of(context).push(MaterialPageRoute(
                builder: (context) =>
                    StoredAlbumDetailScreen(record: album as Map<String, dynamic>)));
          }
        },
      ),
    );
  }

  /// Build the app bar with an "Add from Favorites" button.
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text('Album Queue'),
      centerTitle: true,
      backgroundColor: Colors.black,
      actions: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: ElevatedButton.icon(
            onPressed: _showFavoritesModal,
            icon: Icon(Icons.add, size: 24, color: Colors.white),
            label: Text('Add from Favorites', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic>? nowPlaying;
    List<dynamic> upNext = [];
    if (currentQueue.isNotEmpty) {
      nowPlaying = currentQueue.first;
      if (currentQueue.length > 1) {
        upNext = currentQueue.sublist(1);
      }
    }
    return Scaffold(
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: () async {
          await _fetchFavorites();
          await _fetchQueue();
          if (currentQueue.isNotEmpty && !_isPlaying) {
            await _playNowPlaying();
          }
          return; // Explicitly return void
        },
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (nowPlaying != null) ...[
                  Text('Now Playing',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  _buildNowPlayingCard(nowPlaying),
                ],
                SizedBox(height: 20),
                Text('Up Next',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                _loadingQueue
                    ? Center(child: CircularProgressIndicator())
                    : upNext.isEmpty
                        ? Text('Queue is empty.', style: TextStyle(color: Colors.white))
                        : Column(
                            children: upNext.map((item) => _buildQueueItemCard(item)).toList(),
                          ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
