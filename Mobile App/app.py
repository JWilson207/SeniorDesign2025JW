import os
import requests
import json
import csv
from flask import Flask, request, jsonify
from flask_cors import CORS
import serial

# ------------------------------
# Serial initialization for motor control
# ------------------------------
SERIAL_PORT = "/dev/ttyACM0"  # Update to your actual port if needed
BAUD_RATE = 115200

try:
    ser = serial.Serial(SERIAL_PORT, BAUD_RATE)
except Exception as e:
    print(f"Serial connection error: {e}")
    ser = None

# ------------------------------
app = Flask(__name__)
CORS(app)

UPLOAD_FOLDER = 'uploads'
os.makedirs(UPLOAD_FOLDER, exist_ok=True)

CSV_FILE = 'albums.csv'  # CSV file to store album info
if not os.path.exists(CSV_FILE):
    with open(CSV_FILE, mode='w', newline='', encoding='utf-8') as file:
        writer = csv.writer(file)
        writer.writerow(['collectionId', 'collectionName', 'artistName', 'artworkUrl100', 'rawData', 'favoriteSlot'])

# Updated QUEUE_FILE with header using "index" instead of "position"
QUEUE_FILE = 'queue.csv'
if not os.path.exists(QUEUE_FILE):
    with open(QUEUE_FILE, mode='w', newline='', encoding='utf-8') as file:
        writer = csv.writer(file)
        writer.writerow(['index', 'collectionId', 'side'])

@app.route('/upload', methods=['POST'])
def upload_file():
    if 'photo' not in request.files:
        return jsonify({'error': 'No file part'}), 400
    file = request.files['photo']
    if file.filename == '':
        return jsonify({'error': 'No selected file'}), 400
    filepath = os.path.join(UPLOAD_FOLDER, file.filename)
    try:
        file.save(filepath)
    except Exception as e:
        return jsonify({'error': 'File saving error', 'message': str(e)}), 500
    try:
        import imagetest
        data = imagetest.detect_web(filepath)
    except Exception as e:
        return jsonify({'error': 'Image processing error', 'message': str(e)}), 500
    return jsonify({
        'message': 'File uploaded successfully and processing complete.',
        'filepath': filepath,
        'data': data
    }), 200

@app.route('/music_search', methods=['GET'])
def music_search():
    album = request.args.get('album')
    artist = request.args.get('artist')
    if not album:
        return jsonify({"error": "Missing album parameter"}), 400
    try:
        itunes_search_url = "https://itunes.apple.com/search"
        params = {
            "term": album,
            "entity": "album",
            "attribute": "albumTerm",
            "limit": 10
        }
        search_response = requests.get(itunes_search_url, params=params)
        search_response.raise_for_status()
        search_result = json.loads(search_response.text.strip())
        if search_result.get('resultCount', 0) == 0:
            return jsonify({"error": "No album found"}), 404
        ListResults = search_result.get('results', [])
        filtered_results = ListResults
        if artist:
            filtered_results = [item for item in ListResults if artist.lower() in item.get('artistName', '').lower()]
            if not filtered_results:
                return jsonify({"error": "No album found matching the specified artist"}), 404
        album_item = filtered_results[0]
        collection_id = album_item.get('collectionId')
        if not collection_id:
            return jsonify({"error": "Album found, but no collectionId returned"}), 404
        itunes_lookup_url = "https://itunes.apple.com/lookup"
        lookup_params = {
            "id": collection_id,
            "entity": "song"
        }
        lookup_response = requests.get(itunes_lookup_url, params=lookup_params)
        lookup_response.raise_for_status()
        lookup_data = json.loads(lookup_response.text.strip())
        return jsonify(lookup_data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/store_album', methods=['POST'])
def store_album():
    album_data = request.get_json()
    if not album_data:
        return jsonify({'error': 'No album data provided'}), 400
    if 'results' in album_data and isinstance(album_data['results'], list) and len(album_data['results']) > 0:
        collection_id = album_data['results'][0].get('collectionId', '')
        collection_name = album_data['results'][0].get('collectionName', '')
        artist_name = album_data['results'][0].get('artistName', '')
        artwork_url = album_data['results'][0].get('artworkUrl100', '')
    else:
        collection_id = album_data.get('collectionId', '')
        collection_name = album_data.get('collectionName', '')
        artist_name = album_data.get('artistName', '')
        artwork_url = album_data.get('artworkUrl100', '')
    raw_data = json.dumps(album_data)
    try:
        with open(CSV_FILE, mode='r', newline='', encoding='utf-8') as file:
            reader = csv.DictReader(file)
            for row in reader:
                if row['collectionId'] == str(collection_id):
                    return jsonify({'error': 'Album already stored.'}), 400
    except Exception as e:
        pass
    try:
        with open(CSV_FILE, mode='a', newline='', encoding='utf-8') as file:
            writer = csv.writer(file)
            writer.writerow([collection_id, collection_name, artist_name, artwork_url, raw_data, ''])
        return jsonify({'message': 'Album information stored successfully.'}), 200
    except Exception as e:
        return jsonify({'error': 'Failed to store album data', 'message': str(e)}), 500

@app.route('/get_albums', methods=['GET'])
def get_albums():
    albums = []
    try:
        with open(CSV_FILE, mode='r', newline='', encoding='utf-8') as file:
            reader = csv.DictReader(file)
            for row in reader:
                albums.append(row)
        return jsonify(albums), 200
    except Exception as e:
        return jsonify({'error': 'Failed to read album data', 'message': str(e)}), 500

@app.route('/delete_album', methods=['POST'])
def delete_album():
    data = request.get_json()
    if not data or 'collectionId' not in data:
         return jsonify({"error": "collectionId required"}), 400
    collectionId = str(data['collectionId'])
    try:
        rows = []
        deleted = False
        with open(CSV_FILE, mode='r', newline='', encoding='utf-8') as file:
            reader = csv.DictReader(file)
            for row in reader:
                if row['collectionId'] == collectionId:
                    deleted = True
                    continue
                rows.append(row)
        if not deleted:
            return jsonify({"error": "Album with given collectionId not found."}), 404
        with open(CSV_FILE, mode='w', newline='', encoding='utf-8') as file:
            fieldnames = ['collectionId', 'collectionName', 'artistName', 'artworkUrl100', 'rawData', 'favoriteSlot']
            writer = csv.DictWriter(file, fieldnames=fieldnames)
            writer.writeheader()
            for row in rows:
                writer.writerow(row)
        return jsonify({"message": "Album deleted successfully."}), 200
    except Exception as e:
        return jsonify({"error": "Failed to delete album", "message": str(e)}), 500

@app.route('/lookup_album', methods=['GET'])
def lookup_album():
    collection_id = request.args.get('collectionId')
    if not collection_id:
         return jsonify({'error': 'Missing collectionId parameter'}), 400
    try:
        itunes_lookup_url = "https://itunes.apple.com/lookup"
        lookup_params = {
            "id": collection_id,
            "entity": "song"
        }
        lookup_response = requests.get(itunes_lookup_url, params=lookup_params)
        lookup_response.raise_for_status()
        lookup_data = json.loads(lookup_response.text.strip())
        return jsonify(lookup_data)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/motor_control', methods=['POST'])
def motor_control():
    data = request.get_json()
    if not data:
         return jsonify({"error": "No data provided"}), 400
    command = data.get("command")
    motor_number = data.get("motor_number")
    value = data.get("value")
    if command not in ["moveTo", "setAccel", "setMaxSpeed", "servoGo", "stop"]:
         return jsonify({"error": "Invalid command"}), 400
    if command != "stop":
         if motor_number is None or value is None:
             return jsonify({"error": "motor_number and value required for this command"}), 400
    if command == "stop":
         cmd_str = "stop\n"
    else:
         try:
             if command in ["moveTo", "servoGo"]:
                 num_value = int(value)
             elif command in ["setAccel", "setMaxSpeed"]:
                 num_value = float(value)
             else:
                 num_value = value
         except ValueError:
             return jsonify({"error": "Invalid value for command"}), 400
         cmd_str = f"{command} {motor_number} {num_value}\n"
    if ser and ser.is_open:
         try:
             ser.write(cmd_str.encode())
         except Exception as e:
             return jsonify({"error": "Failed to send command", "message": str(e)}), 500
    else:
         return jsonify({"error": "Serial connection not available"}), 500
    return jsonify({"message": f"Command '{cmd_str.strip()}' sent successfully."}), 200

@app.route('/favorite_album', methods=['POST'])
def favorite_album():
    data = request.get_json()
    if not data or 'collectionId' not in data:
         return jsonify({"error": "collectionId required"}), 400
    collectionId = str(data['collectionId'])
    favoriteSlot = data.get('favoriteSlot', '')
    updated_rows = []
    found = False
    try:
        with open(CSV_FILE, mode='r', newline='', encoding='utf-8') as file:
            reader = csv.DictReader(file)
            for row in reader:
                if favoriteSlot and row.get('favoriteSlot') == str(favoriteSlot):
                    row['favoriteSlot'] = ''
                if row['collectionId'] == collectionId:
                    row['favoriteSlot'] = str(favoriteSlot) if favoriteSlot else ''
                    found = True
                updated_rows.append(row)
        if not found:
            return jsonify({"error": "Album not found."}), 404
        with open(CSV_FILE, mode='w', newline='', encoding='utf-8') as file:
            fieldnames = ['collectionId', 'collectionName', 'artistName', 'artworkUrl100', 'rawData', 'favoriteSlot']
            writer = csv.DictWriter(file, fieldnames=fieldnames)
            writer.writeheader()
            for row in updated_rows:
                writer.writerow(row)
        return jsonify({"message": "Favorite updated successfully."}), 200
    except Exception as e:
        return jsonify({"error": "Failed to update favorite", "message": str(e)}), 500

# ------------------------------
# Updated Queue Endpoints
# ------------------------------

@app.route('/queue/add', methods=['POST'])
def add_to_queue():
    """
    Adds an album to the queue by appending to the end.
    Expects JSON with:
      - "collectionId": the album's collectionId
      - "side": "A", "B", or "Both"
    """
    data = request.get_json()
    if not data or 'collectionId' not in data or 'side' not in data:
         return jsonify({"error": "collectionId and side required"}), 400
    collectionId = str(data['collectionId'])
    side = data['side']
    try:
        next_index = 1
        queue_list = []
        if os.path.exists(QUEUE_FILE):
            with open(QUEUE_FILE, mode='r', newline='', encoding='utf-8') as file:
                reader = csv.DictReader(file)
                for row in reader:
                    queue_list.append(row)
            if queue_list:
                indices = [int(item['index']) for item in queue_list if item['index'].isdigit()]
                next_index = max(indices) + 1
        if side == "Both":
            with open(QUEUE_FILE, mode='a', newline='', encoding='utf-8') as file:
                fieldnames = ['index', 'collectionId', 'side']
                writer = csv.DictWriter(file, fieldnames=fieldnames)
                writer.writerow({'index': next_index, 'collectionId': collectionId, 'side': 'A'})
                next_index += 1
                writer.writerow({'index': next_index, 'collectionId': collectionId, 'side': 'B'})
        else:
            with open(QUEUE_FILE, mode='a', newline='', encoding='utf-8') as file:
                fieldnames = ['index', 'collectionId', 'side']
                writer = csv.DictWriter(file, fieldnames=fieldnames)
                writer.writerow({'index': next_index, 'collectionId': collectionId, 'side': side})
        return jsonify({"message": "Album queued successfully."}), 200
    except Exception as e:
        return jsonify({"error": "Failed to update queue", "message": str(e)}), 500

@app.route('/queue/remove', methods=['POST'])
def remove_from_queue():
    """
    Removes an album from the queue by its index.
    Expects JSON with:
      - "index": the index of the queue item to remove
    """
    data = request.get_json()
    if not data or 'index' not in data:
         return jsonify({"error": "index required"}), 400
    target_index = str(data['index'])
    try:
        queue_list = []
        removed = False
        if os.path.exists(QUEUE_FILE):
            with open(QUEUE_FILE, mode='r', newline='', encoding='utf-8') as file:
                reader = csv.DictReader(file)
                for row in reader:
                    if row['index'] == target_index:
                        removed = True
                        continue
                    queue_list.append(row)
        if not removed:
            return jsonify({"error": "No queue item with the given index."}), 404
        with open(QUEUE_FILE, mode='w', newline='', encoding='utf-8') as file:
            fieldnames = ['index', 'collectionId', 'side']
            writer = csv.DictWriter(file, fieldnames=fieldnames)
            writer.writeheader()
            for item in queue_list:
                writer.writerow(item)
        return jsonify({"message": "Queue item removed."}), 200
    except Exception as e:
        return jsonify({"error": "Failed to remove from queue", "message": str(e)}), 500

@app.route('/queue/get', methods=['GET'])
def get_queue():
    """
    Retrieves the current queue sorted by index.
    If the 'index' key is missing (legacy 'position'), it will use that value.
    """
    queue_list = []
    try:
        if os.path.exists(QUEUE_FILE):
            with open(QUEUE_FILE, mode='r', newline='', encoding='utf-8') as file:
                reader = csv.DictReader(file)
                for row in reader:
                    if 'index' not in row and 'position' in row:
                        row['index'] = row['position']
                    queue_list.append(row)
        # Robust sort: if index is missing or non-digit, treat as 0.
        queue_list.sort(key=lambda x: int(x['index']) if x['index'] != '' and x['index'].isdigit() else 0)
        return jsonify(queue_list), 200
    except Exception as e:
        return jsonify({"error": "Failed to get queue", "message": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=80)
