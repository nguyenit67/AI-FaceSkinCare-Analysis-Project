import os
import requests
import base64
from dotenv import load_dotenv

load_dotenv()


# Path to your image
image_path = r"D:\Disk\Computer\Downloads\redfaceskin.jpg"

# Read and encode the image as base64
with open(image_path, "rb") as image_file:
    encoded_string = base64.b64encode(image_file.read()).decode("utf-8")

# Roboflow API endpoint and your API key
api_key = os.getenv("ROBOFLOW_API_KEY")  # Replace with your actual API key
url = f"https://serverless.roboflow.com/tugas-akhir-new/4?api_key={api_key}"
headers = {
    "Content-Type": "application/x-www-form-urlencoded",
}

print(headers)
# Send POST request
response = requests.post(url, data=encoded_string, headers=headers)

# Print the response from the server
print(response.status_code)
res = response.json()
boxes = res["predictions"]
print(res)


# Plot boxes to the image and show the result
import matplotlib.pyplot as plt
import cv2

image = cv2.imread(image_path)
for box in boxes:
    x1, y1, width, height = box["x"], box["y"], box["width"], box["height"]
    x2 = x1 + width
    y2 = y1 + height
    label = box["class"]
    confidence = box["confidence"]

    # Draw rectangle and label on the image
    cv2.rectangle(image, (int(x1), int(y1)), (int(x2), int(y2)), (0, 255, 0), 2)
    cv2.putText(
        image, f"{label} {confidence:.2f}", (int(x1), int(y1) - 10), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 0), 2
    )
# Show the image with bounding boxes
plt.imshow(cv2.cvtColor(image, cv2.COLOR_BGR2RGB))
plt.show()
