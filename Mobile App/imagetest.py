import os
from googleapiclient.discovery import build

# Set environment variable for Google Cloud Vision credentials
os.environ['GOOGLE_APPLICATION_CREDENTIALS'] = 'service_credentials.json'

def detect_web(path):
    """Detects web annotations in an image using Google Cloud Vision API and returns the result as a dictionary."""
    from google.cloud import vision

    client = vision.ImageAnnotatorClient()

    with open(path, "rb") as image_file:
        content = image_file.read()

    image = vision.Image(content=content)
    response = client.web_detection(image=image)
    annotations = response.web_detection

    result = {}

    best_guess = None
    if annotations.best_guess_labels:
        # Removed printing of best guess labels.
        best_guess = annotations.best_guess_labels[0].label

    if annotations.web_entities:
        entities = sorted(
            [
                {"score": entity.score, "description": entity.description}
                for entity in annotations.web_entities if entity.description
            ],
            key=lambda x: x["score"],
            reverse=True
        )
        if best_guess:
            best_guess_entity = {"score": 1.0, "description": best_guess}
            entities = [e for e in entities if e["description"].lower() != best_guess.lower()]
            entities.insert(0, best_guess_entity)
        result["web_entities"] = entities

    if response.error.message:
        raise Exception(
            f"{response.error.message}\nFor more info on error messages, check: https://cloud.google.com/apis/design/errors"
        )
    
    return result

def main():
    """Main function to run image detection on a sample image."""
    data = detect_web('album.jpg')
    # Removed console printing of detection results.
    return data

if __name__ == "__main__":
    main()
