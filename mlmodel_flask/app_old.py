from enum import Enum
import os
from flask import Flask, request, jsonify
from flask_cors import CORS
from fastai.vision.all import load_learner, PILImage
import logging
import json

from numpy import rec


class ModelName(Enum):
    SKIN_TYPE = "skin_type"
    # ACNE = "acne"


class FastAISkinModel:
    def __init__(self, model_name: ModelName):
        self.learner = load_learner(f"models/{model_name.value}.pkl")

    def predict(self, img):
        pred, pred_idx, probs = self.learner.predict(img)
        return pred


class SkinAttributesAccessor:
    def __getattr__(self, name: str):
        # Provide better linting/autocomplete for enum-based attributes
        if name in ModelName._value2member_map_:
            return self.__dict__[name]
        raise AttributeError(f"'SkinAttibuteAccessor' object has no attribute '{name}'")


class BeautiQAIModel(SkinAttributesAccessor):
    def __init__(self):
        for model_name in ModelName:
            setattr(self, model_name.value, FastAISkinModel(model_name))

    def predict(self, img):
        """
        Predicts the skin type and acne condition from the image.
        :param img: The input image to predict.
        :return: An object with predictions accessible by attribute name as enum ModelName value.
        """

        result = SkinAttributesAccessor()
        for model_name in ModelName:
            model = getattr(self, model_name.value)
            setattr(result, model_name.value, model.predict(img))
        return result


class NameLocalizer:
    def skin_type(self, name):
        name_mapping = {
            "DrySkin": "Da khô",
            "OilySkin": "Da dầu",
            "NormalSkin": "Da thường",
        }
        return name_mapping.get(name, "Da hỗn hợp")


class RecommendationEngine:
    def __init__(self):
        self.load_recommendations()

    def load_recommendations(self):
        with open("recommendation.csv", "r", encoding="utf-8") as file:
            recommendations = json.load(file)
        return recommendations

    def get_recommendations(self, prediction):
        return []


name_localizer = NameLocalizer()
rcm_engine = RecommendationEngine()
model = BeautiQAIModel()

app = Flask(__name__)
CORS(app, resources={r"/*": {"origins": "*"}})


@app.route("/", methods=["GET"])
def index():
    return "Welcome to the Facial Analysis API!!!!!!!"


def add_cors_headers(response):
    response.headers["Access-Control-Allow-Origin"] = "*"  # Allow requests from any domain
    response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    return response


@app.route("/predict", methods=["POST"])
def predict():
    try:
        image_file = request.files["image"]
        temp_path = "temp.jpg"
        image_file.save(temp_path)

        image = PILImage.create(temp_path)
        prediction = model.predict(image)

        response = jsonify(
            {
                "predictions": {
                    "Loại da": name_localizer.skin_type(prediction.skin_type),
                    "Tình trạng da": {
                        "Mụn": name_localizer.acne(prediction.skin_type),
                        # "Sẹo": name_localizer.scars(prediction.scars),
                        # "Đỏ da": name_localizer.redness(prediction.redness),
                        # "Lỗ chân lông": name_localizer.pores(prediction.pores),
                        # "Quầng thâm": name_localizer.dark_circles(prediction.dark_circles),
                        # "Nếp nhăn": name_localizer.wrinkles(prediction.wrinkles),
                    },
                    "Sắc tố da": {
                        # "Màu da": name_localizer.skin_tone(prediction.skin_tone),
                        # "Nám": name_localizer.melasma(prediction.melasma),
                        # "Tàn nhang": name_localizer.freckles(prediction.freckles),
                        # "Đốm nâu/vết thâm da": name_localizer.dark_spots(prediction.dark_spots),
                    },
                },
                "recommendations": [],
            }
        )
        os.remove(temp_path)

        response = add_cors_headers(response)
        return response
    except Exception as e:
        logging.error(str(e))
        response = jsonify({"error": str(e)})
        response = add_cors_headers(response)
        return response


if __name__ == "__main__":
    app.run(debug=True, port=80, host="0.0.0.0")
