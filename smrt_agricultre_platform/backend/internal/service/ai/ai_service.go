package ai

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"math/rand"
	"mime/multipart"
	"net/http"
	"time"

	"smart_agriculture_ai_platform/backend/internal/models"
)

type AIService struct {
	aiServiceURL string
}

func NewAIService(url string) *AIService {
	return &AIService{aiServiceURL: url}
}

// AnalyzeImage calls the Python FastAPI YOLOv11/TF-Lite service with fallback to mock analysis engine.
func (s *AIService) AnalyzeImage(imageBytes []byte, fileName string, preferredCrop string) (*models.Scan, error) {
	scan, err := s.callFastAPIService(imageBytes, fileName, preferredCrop)
	if err != nil {
		fmt.Printf("Python AI service unavailable (%v), using mock analysis fallback.\n", err)
		return s.analyzeMock(preferredCrop), nil
	}
	return scan, nil
}

func (s *AIService) callFastAPIService(imageBytes []byte, fileName string, cropType string) (*models.Scan, error) {
	body := &bytes.Buffer{}
	writer := multipart.NewWriter(body)

	part, err := writer.CreateFormFile("file", fileName)
	if err != nil {
		return nil, err
	}
	if _, err := io.Copy(part, bytes.NewReader(imageBytes)); err != nil {
		return nil, err
	}

	if cropType != "" {
		if err := writer.WriteField("crop_type", cropType); err != nil {
			return nil, err
		}
	}

	if err := writer.Close(); err != nil {
		return nil, err
	}

	req, err := http.NewRequest("POST", s.aiServiceURL+"/analyze", body)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", writer.FormDataContentType())

	client := &http.Client{Timeout: 5 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return nil, fmt.Errorf("AI microservice unreachable: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("AI microservice returned error code: %d", resp.StatusCode)
	}

	var scan models.Scan
	if err := json.NewDecoder(resp.Body).Decode(&scan); err != nil {
		return nil, err
	}

	return &scan, nil
}

// Disease database for mock generation
type mockDisease struct {
	plantName   string
	diseaseName string
	severity    string
	treatment   string
	fertilizer  string
	irrigation  string
	explanation string
}

func (s *AIService) analyzeMock(crop string) *models.Scan {
	rand.Seed(time.Now().UnixNano())

	// Decide health status (70% Unhealthy for demonstration scanning purposes, 30% Healthy)
	isHealthy := rand.Float32() < 0.30

	scan := &models.Scan{
		CropType:        crop,
		ConfidenceScore: 0.82 + rand.Float64()*0.15,
		ImageURL:        "https://images.unsplash.com/photo-1592417817098-8f3d6eb19675?auto=format&fit=crop&q=80&w=400",
		CreatedAt:       time.Now(),
	}

	if crop == "" {
		crops := []string{"Tomato", "Wheat", "Potato", "Corn", "Rice"}
		crop = crops[rand.Intn(len(crops))]
		scan.CropType = crop
	}

	if isHealthy {
		scan.PlantName = crop + " Plant"
		scan.HealthStatus = "Healthy"
		scan.HealthPercentage = 90.0 + rand.Float64()*9.0
		scan.DiseaseName = "None"
		scan.SeverityLevel = "None"
		scan.TreatmentRecommendation = "No current action required. Maintain schedule."
		scan.FertilizerSuggestion = "Continue standard NPK cycle according to crop guidelines."
		scan.IrrigationSuggestion = "Maintain current moisture level. Avoid waterlogging."
		scan.AffectedRegions = "[]"
		scan.Explanation = "Excellent chlorophyll content and leaf turgor detected. No pathogens visible."
		return scan
	}

	// Select crop-specific disease
	var diseases []mockDisease
	switch crop {
	case "Tomato":
		diseases = []mockDisease{
			{
				plantName:   "Tomato Plant",
				diseaseName: "Tomato Late Blight",
				severity:    "High",
				treatment:   "Apply copper-based fungicides immediately. Destroy all heavily infected leaves and stems.",
				fertilizer:  "Reduce nitrogen application, as high nitrogen promotes dense canopy growth favoring blight.",
				irrigation:  "Irrigate early in the morning via drip systems so the leaves dry quickly.",
				explanation: "Phytophthora infestans causes Late Blight. Under high humidity, it can wipe out a crop within days.",
			},
			{
				plantName:   "Tomato Plant",
				diseaseName: "Tomato Leaf Mold",
				severity:    "Medium",
				treatment:   "Improve greenhouse ventilation and apply chlorothalonil fungicide spray.",
				fertilizer:  "Add potassium fertilizers to increase plant resistance.",
				irrigation:  "Drip irrigate to reduce humidity surrounding the lower leaf canopy.",
				explanation: "Passalora fulva causes Leaf Mold, creating olive-green velvet-like growths under the leaves.",
			},
			{
				plantName:   "Tomato Plant",
				diseaseName: "Iron Deficiency",
				severity:    "Low",
				treatment:   "Apply chelated iron foliar sprays to restore leaf color.",
				fertilizer:  "Add sulfur or acidic compost to lower soil pH if it is alkaline, allowing better iron uptake.",
				irrigation:  "Maintain aerated soil. Overwatered soils restrict root iron absorption.",
				explanation: "Interveinal chlorosis (yellowing between leaf veins) on young leaves indicates iron deficiency.",
			},
		}
	case "Wheat":
		diseases = []mockDisease{
			{
				plantName:   "Wheat Crop",
				diseaseName: "Wheat Leaf Rust",
				severity:    "High",
				treatment:   "Spray triazole or strobilurin-based fungicides at the early onset of orange pustules.",
				fertilizer:  "Ensure balanced potassium-phosphate fertilizing. Avoid excessive nitrogen.",
				irrigation:  "Maintain optimal irrigation frequency. Avoid overhead watering to prevent spore spreading.",
				explanation: "Puccinia triticina causes Leaf Rust, creating millions of infectious orange spores on the leaves.",
			},
			{
				plantName:   "Wheat Crop",
				diseaseName: "Wheat Powdery Mildew",
				severity:    "Medium",
				treatment:   "Apply systemic fungicides if the infection covers more than 5% of the flag leaf.",
				fertilizer:  "Apply silica-based soil conditioners to strengthen plant cell walls.",
				irrigation:  "Minimize high moisture contact around late afternoons.",
				explanation: "Blumeria graminis causes powdery white fungal growth, reducing leaf photosynthesis efficiency.",
			},
		}
	case "Potato":
		diseases = []mockDisease{
			{
				plantName:   "Potato Plant",
				diseaseName: "Potato Early Blight",
				severity:    "Medium",
				treatment:   "Spray protectant fungicides (mancozeb). Rotate crops with non-solanaceous plants.",
				fertilizer:  "Ensure high nitrogen and potassium soil ratios to reduce physiological susceptibility.",
				irrigation:  "Keep soil moist but maintain dry foliage using soil-level drip lines.",
				explanation: "Alternaria solani causes target-board dark circles on older leaves, defoliating plants over time.",
			},
			{
				plantName:   "Potato Plant",
				diseaseName: "Potato Late Blight",
				severity:    "High",
				treatment:   "Apply systemic fungicides immediately. Harvest tubers in dry conditions.",
				fertilizer:  "Incorporate compost to support microbial antagonism in soil against pathogens.",
				irrigation:  "Halt overhead irrigation; monitor weather for high-relative humidity alerts.",
				explanation: "Phytophthora infestans attacks potatoes, showing large brown patches that rot the stems and tubers.",
			},
		}
	case "Rice":
		diseases = []mockDisease{
			{
				plantName:   "Rice Canopy",
				diseaseName: "Rice Blast",
				severity:    "High",
				treatment:   "Spray tricyclazole or isoprothiolane at panicle initiation stage.",
				fertilizer:  "Avoid high-nitrogen fertilizers which weaken plant tissue against blast hyphae.",
				irrigation:  "Maintain a consistent shallow water level in fields. Avoid letting fields dry out completely.",
				explanation: "Magnaporthe oryzae causes diamond-shaped leaf lesions, which can snap the necks of rice plants.",
			},
		}
	default:
		diseases = []mockDisease{
			{
				plantName:   crop + " Plant",
				diseaseName: crop + " Nitrogen Deficiency",
				severity:    "Medium",
				treatment:   "Apply fast-acting nitrogenous fertilizers or organic manure tea.",
				fertilizer:  "Apply urea or ammonium sulfate. Top dress according to standard timelines.",
				irrigation:  "Water thoroughly to dissolve nitrogen inputs and allow root absorption.",
				explanation: "General yellowing of older leaves starting from the tips is a classic symptom of Nitrogen starvation.",
			},
		}
	}

	selected := diseases[rand.Intn(len(diseases))]
	scan.PlantName = selected.plantName
	scan.HealthStatus = "Unhealthy"
	scan.HealthPercentage = 30.0 + rand.Float64()*40.0
	scan.DiseaseName = selected.diseaseName
	scan.SeverityLevel = selected.severity
	scan.TreatmentRecommendation = selected.treatment
	scan.FertilizerSuggestion = selected.fertilizer
	scan.IrrigationSuggestion = selected.irrigation
	scan.Explanation = selected.explanation

	// Create a random bounding box in affected regions
	x := 50 + rand.Intn(100)
	y := 80 + rand.Intn(100)
	w := 100 + rand.Intn(150)
	h := 100 + rand.Intn(150)
	scan.AffectedRegions = fmt.Sprintf(`[{"x": %d, "y": %d, "w": %d, "h": %d}]`, x, y, w, h)

	return scan
}
