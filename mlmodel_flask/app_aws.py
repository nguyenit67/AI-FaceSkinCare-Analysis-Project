from io import BytesIO
import os
import boto3
from flask import Flask, request, jsonify
from flask_cors import CORS
from fastai.vision.all import load_learner, PILImage
import logging
import json


app = Flask(__name__)
CORS(app, resources={r"/*": {"origins": "*"}})

# Set up AWS S3 for model and recommendation storage
s3 = boto3.client('s3')
BUCKET_NAME = os.environ.get('S3_BUCKET_NAME', 'beautiq-faceskin-analysis-bucket')

# Load the model from S3
def load_model():
    model_file = BytesIO()
    s3.download_fileobj(BUCKET_NAME, 'export.pkl', model_file)
    model_file.seek(0)
    learn = load_learner(model_file)
    return learn

# Load the recommendations from S3
def load_recommendations():
    obj = s3.get_object(Bucket=BUCKET_NAME, Key='recommendation.json')
    recommendations = json.loads(obj['Body'].read().decode('utf-8'))
    return recommendations

# Get labels from the learner
def get_labels(learner):
    return learner.dls.vocab

# Upload image to S3
def upload_image_to_s3(image_file):
    img = image_file.read()
    s3.upload_fileobj(BytesIO(img), BUCKET_NAME, 'temp.jpg')

# Download image from S3
def download_image_from_s3():
    with BytesIO() as data:
        s3.download_fileobj(BUCKET_NAME, 'temp.jpg', data)
        data.seek(0)
        img = PILImage.create(data)
    return img

# Add CORS headers

def add_cors_headers(response):
    response.headers["Access-Control-Allow-Origin"] = "*"  # Allow requests from any domain
    response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    return response


def predict_image(img, learner):
    pred, pred_idx, probs = learner.predict(img)
    labels = get_labels(learner)
    predictions = sorted(((labels[i], float(probs[i])) for i in range(len(labels))), key=lambda x: x[1], reverse=True)
    return predictions


recommendations = load_recommendations()
learner = load_model()

@app.route("/", methods=["GET"])
def index():
    return "Welcome to the AWS Lambda Facial Analysis API!!!!!!!"

@app.route("/predict", methods=["POST"])
def predict():
    try:
        # Upload image to S3
        image_file = request.files["image"]
        upload_image_to_s3(image_file)

        # Download the image from S3 for prediction
        img = download_image_from_s3()
        
        predictions = predict_image(img, learner)

        top_condition = predictions[0][0]
        top_symtomp_name = recommendations[top_condition]["vi_symtomp_name"]
        recommended_products = recommendations[top_condition]["recommended_products"]

        response = jsonify(
            {
                "predictions": {top_symtomp_name: predictions[0][1]},
                "recommendations": {top_symtomp_name: recommended_products},
            }
        )
        response = add_cors_headers(response)
        return response
    except Exception as e:
        logging.error(str(e))
        response = jsonify({"error": str(e)})
        response = add_cors_headers(response)
        return response


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0")
