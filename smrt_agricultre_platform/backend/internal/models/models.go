package models

import "time"

type User struct {
	ID        string    `json:"id" bson:"_id"`
	Name      string    `json:"name" bson:"name"`
	Email     string    `json:"email" bson:"email"`
	Password  string    `json:"-" bson:"password"`
	CreatedAt time.Time `json:"created_at" bson:"created_at"`
}

type Farm struct {
	ID         string    `json:"id" bson:"_id"`
	UserID     string    `json:"user_id" bson:"user_id"`
	Name       string    `json:"name" bson:"name"`
	Latitude   float64   `json:"latitude" bson:"latitude"`
	Longitude  float64   `json:"longitude" bson:"longitude"`
	Area       float64   `json:"area" bson:"area"` // Hectares
	CropType   string    `json:"crop_type" bson:"crop_type"`
	Season     string    `json:"season" bson:"season"`
	Boundaries string    `json:"boundaries" bson:"boundaries"` // JSON string representation of polygon coordinates
	CreatedAt  time.Time `json:"created_at" bson:"created_at"`
}

type SatelliteRecord struct {
	ID               string    `json:"id" bson:"_id"`
	FarmID           string    `json:"farm_id" bson:"farm_id"`
	RecordDate       time.Time `json:"record_date" bson:"record_date"`
	NDVIScore        float64   `json:"ndvi_score" bson:"ndvi_score"`
	EVIScore         float64   `json:"evi_score" bson:"evi_score"`
	VegetationHealth string    `json:"vegetation_health" bson:"vegetation_health"` // e.g. "Excellent", "Good", "Stressed"
	MoistureLevel    float64   `json:"moisture_level" bson:"moisture_level"`
	ReportURL        string    `json:"report_url" bson:"report_url"`
	CreatedAt        time.Time `json:"created_at" bson:"created_at"`
}

type Scan struct {
	ID                      string    `json:"id" bson:"_id"`
	FarmID                  string    `json:"farm_id" bson:"farm_id"`
	PlantName               string    `json:"plant_name" bson:"plant_name"`
	CropType                string    `json:"crop_type" bson:"crop_type"`
	HealthStatus            string    `json:"health_status" bson:"health_status"` // "Healthy" or "Unhealthy"
	HealthPercentage        float64   `json:"health_percentage" bson:"health_percentage"`
	DiseaseName             string    `json:"disease_name" bson:"disease_name"` // "None" if healthy
	SeverityLevel           string    `json:"severity_level" bson:"severity_level"` // "Low", "Medium", "High", or "None"
	ConfidenceScore         float64   `json:"confidence_score" bson:"confidence_score"`
	ImageURL                string    `json:"image_url" bson:"image_url"`
	TreatmentRecommendation string    `json:"treatment_recommendations" bson:"treatment_recommendations"`
	FertilizerSuggestion    string    `json:"fertilizer_suggestions" bson:"fertilizer_suggestions"`
	IrrigationSuggestion    string    `json:"irrigation_suggestions" bson:"irrigation_suggestions"`
	AffectedRegions         string    `json:"affected_regions" bson:"affected_regions"` // JSON representation of bounding boxes
	Explanation             string    `json:"explanation" bson:"explanation"`
	CreatedAt               time.Time `json:"created_at" bson:"created_at"`
}

type Notification struct {
	ID        string    `json:"id" bson:"_id"`
	UserID    string    `json:"user_id" bson:"user_id"`
	Type      string    `json:"type" bson:"type"` // "disease", "irrigation", "monitoring", "weather"
	Message   string    `json:"message" bson:"message"`
	Read      bool      `json:"read" bson:"read"`
	CreatedAt time.Time `json:"created_at" bson:"created_at"`
}

type WeatherAlert struct {
	Temp        float64 `json:"temp"`
	Condition   string  `json:"condition"`
	Humidity    float64 `json:"humidity"`
	Alert       string  `json:"alert,omitempty"`
	Description string  `json:"description"`
}

type DashboardSummary struct {
	FarmHealthScore        float64         `json:"farm_health_score"`
	DiseaseAlerts          []Notification  `json:"disease_alerts"`
	CropGrowthProgress     float64         `json:"crop_growth_progress"`
	WeatherRecommendations []string        `json:"weather_recommendations"`
	HistoricalScans        []Scan          `json:"historical_scans"`
	RecentSatelliteRecord  *SatelliteRecord `json:"recent_satellite_record,omitempty"`
}
