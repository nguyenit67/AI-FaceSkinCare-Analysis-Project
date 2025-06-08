import os
import csv
import random
from flask import Flask, request, jsonify
from flask_cors import CORS
import logging

from google import genai
from google.genai import types

from dotenv import load_dotenv
from pydantic import BaseModel


class SkinAnalysisOutput(BaseModel):
    verbal_analysis: str
    skin_types: list[str]
    skin_concern_keywords: list[str]


class RecommendationEngine:
    def __init__(self):
        self.products = []
        self.load_recommendations()

    def load_recommendations(self, filepath="recommendation.csv"):
        with open(filepath, "r", encoding="utf-8") as file:
            csv_reader = csv.DictReader(file)
            for row in csv_reader:
                self.products.append(row)

    def get_recommendations(self, prediction: SkinAnalysisOutput):
        """Get recommended products based on skin analysis prediction."""
        skin_types = set(prediction.skin_types)
        skin_keywords = set(prediction.skin_concern_keywords)

        for skin_type in prediction.skin_types:
            skin_types.add(skin_type.lower().replace("da", "").strip())

        for keyword in prediction.skin_concern_keywords:
            new_keyword = keyword.lower().replace("da", "").replace("to", "").strip()
            if "mụn" not in skin_keywords and "mụn" in new_keyword:
                skin_keywords.add("mụn")
            skin_keywords.add(new_keyword)

        recommended_products = [
            product
            for product in self.products
            if product["product_cosmetic_effects"].lower().replace("da", "").strip() in skin_types
            and any(keyword in product["product_description"].lower() for keyword in skin_keywords)
        ]

        # Get at most 5 random unique elements without replacement
        if len(recommended_products) <= 5:
            return recommended_products
        else:
            return random.sample(recommended_products, 5)


# Load environment variables
load_dotenv()

rcm_engine = RecommendationEngine()
app = Flask(__name__)
CORS(app, resources={r"/*": {"origins": "*"}})

# Configure Gemini API
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
if not GEMINI_API_KEY:
    raise ValueError("GEMINI_API_KEY not found in environment variables")

client = genai.Client(api_key=GEMINI_API_KEY)


# Vietnamese skin analysis prompt
VIETNAMESE_SKIN_ANALYSIS_PROMPT = """
### Mô tả nhiệm vụ:
Bạn là một chuyên gia phân tích da liễu. Nhiệm vụ của bạn là phân tích hình ảnh khuôn mặt hoặc một phần khuôn mặt được cung cấp và đưa ra đánh giá chi tiết về các yếu tố sau. Đưa ra nhận xét chi tiết và trung thực với quan sát, những yếu tố không rõ thì trả lời "không quan sát thấy", không trả lời "có thể có" hoặc "có thể có thể có hoặc không"". Hãy trình bày kết quả một cách rõ ràng, theo từng mục:

## Phân tích toàn diện về tình trạng da khuôn mặt:

### 1. **Loại da:** 
(BẮT BUỘC PHẢI xác định được MỘT trong các loại da sau dựa trên hình ảnh khuôn mặt được cung cấp)

- **Da dầu:** Da bóng nhờn trên diện rộng, đặc biệt ở vùng chữ T (trán, mũi, cằm), lỗ chân lông to, dễ xuất hiện mụn đầu đen, mụn ẩn, da thường dày và xỉn màu.
- **Da khô:** Da căng, thô ráp, bong tróc, dễ xuất hiện nếp nhăn nhỏ, lỗ chân lông nhỏ, ít mụn, bề mặt da thiếu độ bóng.
- **Da thường:** Da cân bằng, không quá nhờn cũng không quá khô, mềm mịn, lỗ chân lông nhỏ, màu da đồng đều, ít gặp vấn đề về mụn hoặc nhạy cảm.
- **Da hỗn hợp:** Kết hợp vùng da dầu (thường ở vùng chữ T: trán, mũi, cằm) và vùng da khô/thường (hai bên má, quanh mắt). Có thể mô tả là "hỗn hợp thiên dầu" nếu vùng dầu chiếm ưu thế, hoặc "hỗn hợp thiên khô" nếu vùng khô chiếm ưu thế. Nếu có thể, hãy mô tả rõ vùng nào dầu, vùng nào khô/thường.


### 2. **Tình trạng da:**
(Đánh giá và mô tả các tình trạng sau nếu có)

- **Mụn:**
    - Mức độ: Không mụn, Mụn nhẹ (1-5 nốt), Mụn vừa phải (6-20 nốt), Mụn nặng (21-50 nốt), Mụn rất nặng (trên 50 nốt).
    - Loại mụn:  
      - **Không viêm:** mụn đầu đen (lỗ chân lông mở, nhân đen), mụn đầu trắng (lỗ chân lông đóng, nhân trắng), mụn ẩn (nốt nhỏ dưới da, không viêm), mụn cám (li ti, trắng đục).
      - **Viêm:** mụn sẩn (nốt đỏ, cứng), mụn mủ (nốt đỏ có mủ trắng/vàng), mụn bọc (to, sưng, đau, có mủ), mụn nang (sưng to, mềm, đau, dễ để lại sẹo), mụn nhọt (sưng, mủ, đau nhiều).

- **Lỗ chân lông to:** Có hoặc Không. Nếu có, mô tả mức độ (nhẹ, vừa, rõ rệt), vị trí (thường ở mũi, trán, cằm), và đặc điểm kèm theo như bề mặt da sần sùi, dễ bám bụi bẩn, có thể đi kèm bóng nhờn hoặc mụn đầu đen.

- **Nếp nhăn:** Có hoặc Không. Nếu có, mô tả vị trí (trán, khóe mắt, khóe miệng, mũi, gò má), mức độ (nông, sâu), hình dạng (đường ngang/dọc, vết chân chim, rãnh lớn), và đặc điểm lão hóa đi kèm (da trùng nhão, thừa da).

- **Sẹo (do mụn hoặc nguyên nhân khác):** Có hoặc Không. Nếu có, mô tả loại sẹo (sẹo rỗ: lõm, bề mặt da lồi lõm, sần sùi; sẹo lồi: nhô cao hơn da; sẹo thâm: vùng da sẫm màu), vị trí (má, cằm, trán...), kích thước và đặc điểm bề mặt da.

- **Đỏ da:** Có hoặc Không. Nếu có, mô tả vị trí (má, mũi, cằm...), mức độ lan tỏa, đặc điểm kèm theo như giãn mao mạch, nổi mẩn, hoặc đỏ kéo dài. Đặc biệt lưu ý các biểu hiện của rosacea như đỏ dai dẳng, giãn mạch, da dày vùng mũi.

- **Viêm da:** Có hoặc Không. Nếu có, mô tả dấu hiệu (sưng, đỏ, bong tróc, phù nề, vảy tiết, mụn nước, vết xước do gãi, vùng da dày thâm, liken hóa), vị trí và mức độ lan tỏa. Có thể nhận biết viêm lỗ chân lông qua dấu hiệu đỏ, sưng, mụn mủ quanh lỗ chân lông, da bóng nhờn hoặc bong tróc.

- **Quầng thâm mắt:** Có hoặc Không. Nếu có, mô tả mức độ (nhẹ, vừa, đậm), màu sắc (xanh tím, nâu đen), vùng lan tỏa quanh mắt, và đặc điểm da dưới mắt (lõm, nhăn, khô ráp).


### 3. **Sắc tố da:**
(Đánh giá và mô tả các vấn đề sau nếu có)

- **Nám:** Có hoặc Không. Nếu có, mô tả màu sắc (nâu nhạt, nâu đậm, xám nâu), hình dạng (mảng lớn, không đều, đối xứng), vị trí (trán, má, mũi, cằm…), mức độ lan tỏa. Thường gặp ở phụ nữ, dễ xuất hiện khi mang thai, dùng thuốc tránh thai hoặc tiếp xúc nhiều với ánh nắng.
- **Tàn nhang:** Có hoặc Không. Nếu có, mô tả màu sắc (nâu nhạt đến nâu đậm), hình dạng (đốm nhỏ, tròn, 1-2mm), mật độ (thưa, dày), vị trí (mũi, má, trán). Đậm màu hơn khi tiếp xúc ánh nắng, thường gặp ở người da sáng màu.
- **Đốm nâu/Vết thâm:** Có hoặc Không. Nếu có, mô tả màu sắc (nâu nhạt đến đen), hình dạng (đốm/mảng không đều), vị trí (vùng tiếp xúc nắng, vùng từng bị tổn thương), số lượng ước tính. Bao gồm đốm nâu do tuổi tác, vết thâm sau mụn, hoặc sau viêm da.
- **Sạm nắng:** Có hoặc Không. Nếu có, mô tả vị trí, màu sắc và mức độ lan tỏa. Thường xuất hiện sau khi phơi nắng lâu, có thể kèm các đốm nhỏ hoặc mảng lớn hơn màu da bình thường.

### 4. **Lời khuyên chăm sóc da và đề xuất sản phẩm:**
(Dựa trên loại da và tình trạng da, cung cấp lời khuyên cụ thể)

- **Lịch trình chăm sóc da:** Đề xuất quy trình chăm sóc phù hợp (sáng/tối), bao gồm các bước cơ bản như làm sạch, dưỡng ẩm, chống nắng và các bước đặc trị nếu cần.
- **Loại sản phẩm phù hợp:** Đề xuất các loại sản phẩm cụ thể (sữa rửa mặt, toner, serum, kem dưỡng, kem chống nắng, mặt nạ) phù hợp với loại da và tình trạng da.
- **Lời khuyên chung:** Các khuyến nghị về chế độ ăn uống, giấc ngủ, hoặc thói quen sinh hoạt có thể giúp cải thiện tình trạng da.

**Hãy trả lời bằng tiếng Việt với format JSON sau:**
{
    "verbal_analysis": "Đánh giá toàn diện về tình trạng da theo định dạng các mục và mô tả ở trên, bao gồm loại da, tình trạng da, sắc tố da và lời chăm sóc da cùng các loại mỹ phẩm đề xuất.",`
    "skin_types": Danh sách chứa TỐI THIỂU 1 loại da (khô, dầu, thường, hỗn hợp), hoặc nhiều loại da nếu là da hỗn hợp thiên dầu hoặc da hỗn hợp thiên khô, ví dự: ["hỗn hợp", "dầu"] hoặc ["hỗn hợp", "khô"],
    "skin_concern_keywords": ["Danh sách các vấn đề tồn tại trên da như nếp nhăn, nám, tàn nhang, không mụn/mụn nhẹ/vừa/nặng/rất nặng, lỗ chân lông to, đỏ da, viêm da, sẹo, quầng thâm mắt,...; nếu không có vấn đề nào hãy trả về danh sách rỗng"]
}
(Lưu ý: Không bao gồm phần này trong câu trả lời. Nếu bạn không làm theo đúng chỉ dẫn của tôi, tôi sẽ không sử dụng bạn nữa.)
"""


@app.route("/", methods=["GET"])
def index():
    return "Welcome to the Facial Analysis API!!!!!!!"


def add_cors_headers(response):
    response.headers["Access-Control-Allow-Origin"] = "*"  # Allow requests from any domain
    response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    return response


def analyze_skin_with_gemini(image_path):
    """Analyze skin using Gemini Vision API"""
    try:
        if not GEMINI_API_KEY:
            raise Exception("GEMINI_API_KEY not found in environment variables")

        # Read and encode image
        with open(image_path, "rb") as f:
            image_bytes = f.read()
            image_data = types.Part.from_bytes(
                mime_type="image/jpeg",
                data=image_bytes,
            )

        response = client.models.generate_content(
            model="gemini-2.5-flash-preview-04-17",
            contents=[image_data, VIETNAMESE_SKIN_ANALYSIS_PROMPT],
            config={
                "response_mime_type": "application/json",
                "response_schema": SkinAnalysisOutput,
                "temperature": 0.2,
                "top_p": 0.7,
                "thinking_config": {
                    "thinking_budget": 1024,
                },
            },
        )

        result = response.parsed
        if not (result and isinstance(result, SkinAnalysisOutput)):
            raise Exception("No valid response from Gemini")

        thoughts = "".join(part.text for part in response.candidates[0].content.parts if part.text and part.thought)

        return {"result": result, "thoughts": thoughts}

    except Exception as e:
        logging.error(f"Error analyzing skin with Gemini: {str(e)}")
        # Return error as SkinAnalysisOutput
        return SkinAnalysisOutput(
            verbal_analysis=f"Lỗi phân tích: {str(e)}",
            skin_types=["không xác định"],
            skin_concern_keywords=["lỗi phân tích"],
        )


def infer(image_path):
    """Main inference function using Gemini API"""
    try:
        # Analyze skin with Gemini
        prediction = analyze_skin_with_gemini(image_path)
        skin_analysis = prediction["result"]
        thoughts = prediction["thoughts"]

        # Search for Vietnamese cosmetic products
        recommended_products = rcm_engine.get_recommendations(skin_analysis)

        return {
            "skin_prediction": skin_analysis.model_dump(),
            "thoughts": thoughts,
            "recommended_products": recommended_products,
        }

    except Exception as e:
        print(e)
        logging.error(f"Error in inference: {str(e)}")
        return {
            "skin_prediction": SkinAnalysisOutput(
                verbal_analysis=f"Lỗi phân tích: {str(e)}",
                skin_types=["không xác định"],
                skin_concern_keywords=["lỗi phân tích"],
            ).model_dump(),
            "recommended_products": [],
        }


@app.route("/predict", methods=["POST"])
def predict():
    try:
        image_file = request.files["image"]
        temp_path = "temp.jpg"
        image_file.save(temp_path)

        prediction = infer(temp_path)
        response = jsonify(prediction)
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
