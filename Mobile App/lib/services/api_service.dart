import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

/// Provides methods to interact with the backend API for image upload, music search,
/// album storage, album lookup, favorites, queue management, and motor control.
class ApiService {
  // Replace with your actual backend URL, including the protocol.
  static const String backendBaseURL = 'http://192.168.100.1:5000';
  static const String uploadURL = '$backendBaseURL/upload';

  /// Upload cropped image bytes to the image recognition endpoint.
  /// This method creates a multipart POST request using the image bytes.
  static Future<Map<String, dynamic>> uploadImageBytes(Uint8List imageBytes) async {
    final uri = Uri.parse(uploadURL);
    final request = http.MultipartRequest('POST', uri);

    // Add image bytes as a file part.
    request.files.add(http.MultipartFile.fromBytes(
      'photo',
      imageBytes,
      filename: 'cropped.png',
      contentType: MediaType('image', 'png'),
    ));

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    if (response.statusCode == 200) {
      return json.decode(responseData);
    } else {
      throw Exception('Upload failed with status: ${response.statusCode}');
    }
  }

  /// Searches for music based on the album and optional artist parameters.
  static Future<Map<String, dynamic>> searchMusic({required String album, String? artist}) async {
    final uri = Uri.parse('$backendBaseURL/music_search').replace(queryParameters: {
      'album': album,
      if (artist != null && artist.trim().isNotEmpty) 'artist': artist.trim(),
    });
    var response = await http.get(uri, headers: {
      "Accept": "application/json",
      "User-Agent": "Mozilla/5.0 (compatible; Flutter)",
    });
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Music search failed with status: ${response.statusCode}');
    }
  }

  /// Sends album information to the backend to be stored in a CSV.
  static Future<Map<String, dynamic>> storeAlbum(Map<String, dynamic> albumData) async {
    final uri = Uri.parse('$backendBaseURL/store_album');
    var response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: json.encode(albumData),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      // Attempt to decode error details from the response.
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Storing album failed with status: ${response.statusCode}');
    }
  }

  /// Retrieves stored album records from the backend.
  static Future<List<dynamic>> getStoredAlbums() async {
    final uri = Uri.parse('$backendBaseURL/get_albums');
    var response = await http.get(uri, headers: {
      "Accept": "application/json",
      "User-Agent": "Mozilla/5.0 (compatible; Flutter)",
    });
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to retrieve stored albums with status: ${response.statusCode}');
    }
  }

  /// Deletes an album record from the backend using its collectionId.
  static Future<Map<String, dynamic>> deleteAlbum(String collectionId) async {
    final uri = Uri.parse('$backendBaseURL/delete_album');
    var response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: json.encode({"collectionId": collectionId}),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Deleting album failed with status: ${response.statusCode}');
    }
  }

  /// Looks up complete album details (including track listing) using the collectionId.
  static Future<Map<String, dynamic>> lookupAlbumDetails(String collectionId) async {
    final uri = Uri.parse('$backendBaseURL/lookup_album').replace(queryParameters: {
      'collectionId': collectionId,
    });
    var response = await http.get(uri, headers: {
      "Accept": "application/json",
      "User-Agent": "Mozilla/5.0 (compatible; Flutter)",
    });
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Lookup failed with status: ${response.statusCode}');
    }
  }

  /// Sends a motor control command to the backend.
  /// For commands other than "stop", the [value] parameter is required.
  static Future<Map<String, dynamic>> sendMotorCommand({
    required String command,
    required int motorNumber,
    dynamic value,
  }) async {
    final uri = Uri.parse('$backendBaseURL/motor_control');
    final Map<String, dynamic> payload = {
      "command": command,
      "motor_number": motorNumber,
    };
    if (command != "stop") {
      payload["value"] = value;
    }
    var response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: json.encode(payload),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Motor command failed with status: ${response.statusCode}');
    }
  }

  /// Updates the favorite slot for an album.
  static Future<Map<String, dynamic>> favoriteAlbum({
    required String collectionId,
    required int favoriteSlot,
  }) async {
    final uri = Uri.parse('$backendBaseURL/favorite_album');
    var response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "collectionId": collectionId,
        "favoriteSlot": favoriteSlot,
      }),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Favorite update failed with status: ${response.statusCode}');
    }
  }

  /// Adds an album to the queue.
  static Future<Map<String, dynamic>> addToQueue({
    required String collectionId,
    required String side,
  }) async {
    final uri = Uri.parse('$backendBaseURL/queue/add');
    var response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "collectionId": collectionId,
        "side": side,
      }),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Queue add failed with status: ${response.statusCode}');
    }
  }

  /// Removes an album from the queue.
  static Future<Map<String, dynamic>> removeFromQueue({
    required int index,
  }) async {
    final uri = Uri.parse('$backendBaseURL/queue/remove');
    var response = await http.post(
      uri,
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "index": index,
      }),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Queue removal failed with status: ${response.statusCode}');
    }
  }

  /// Sends a request to play a disc.
  static Future<dynamic> playDisc({required int disc, required String side}) async {
    final url = Uri.parse("$backendBaseURL/play_disc");
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"disc": disc, "side": side}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('playDisc failed with status: ${response.statusCode}');
    }
  }

  /// Sends the auto home command.
  static Future<dynamic> autoHome() async {
    final url = Uri.parse("$backendBaseURL/auto_home");
    final response = await http.post(url, headers: {"Content-Type": "application/json"});
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('autoHome failed with status: ${response.statusCode}');
    }
  }

  /// Runs the entire queue.
  static Future<dynamic> runQueue() async {
    final url = Uri.parse("$backendBaseURL/queue/run");
    final response = await http.post(url, headers: {"Content-Type": "application/json"});
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('runQueue failed with status: ${response.statusCode}');
    }
  }

  /// Retrieves the current album queue.
  static Future<List<dynamic>> getQueue() async {
    final uri = Uri.parse('$backendBaseURL/queue/get');
    var response = await http.get(uri, headers: {
      "Accept": "application/json",
      "User-Agent": "Mozilla/5.0 (compatible; Flutter)",
    });
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to retrieve queue with status: ${response.statusCode}');
    }
  }
}
