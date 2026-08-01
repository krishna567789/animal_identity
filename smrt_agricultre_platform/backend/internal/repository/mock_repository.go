package repository

import (
	"errors"
	"sync"
	"time"

	"github.com/google/uuid"
	"smart_agriculture_ai_platform/backend/internal/models"
)

type MockRegistry struct {
	mu            sync.RWMutex
	users         map[string]*models.User
	farms         map[string]*models.Farm
	satellite     map[string][]*models.SatelliteRecord
	scans         map[string][]*models.Scan
	notifications map[string][]*models.Notification
}

func NewMockRegistry() *Registry {
	r := &MockRegistry{
		users:         make(map[string]*models.User),
		farms:         make(map[string]*models.Farm),
		satellite:     make(map[string][]*models.SatelliteRecord),
		scans:         make(map[string][]*models.Scan),
		notifications: make(map[string][]*models.Notification),
	}
	r.seedData()
	return &Registry{
		Users:         r,
		Farms:         r,
		Satellite:     r,
		Scans:         r,
		Notifications: r,
	}
}

func (r *MockRegistry) seedData() {
	// 1. Seed default user
	user := &models.User{
		ID:        "default-user-id",
		Name:      "Krishna Kumar",
		Email:     "farmer@agri.com",
		Password:  "password", // Simplified password checks
		CreatedAt: time.Now().Add(-30 * 24 * time.Hour),
	}
	r.users[user.ID] = user
	r.users[user.Email] = user // Add lookup by email too for convenience

	// 2. Seed default farms
	// Farm 1: Wheat Fields
	farm1 := &models.Farm{
		ID:         "farm-wheat-id",
		UserID:     "default-user-id",
		Name:       "Golden Wheat Fields",
		Latitude:   37.7749, // Center around Northern California region
		Longitude:  -122.4194,
		Area:       12.5,
		CropType:   "Wheat",
		Season:     "Rabi",
		Boundaries: `[{"lat":37.7749,"lng":-122.4194},{"lat":37.7759,"lng":-122.4194},{"lat":37.7759,"lng":-122.4184},{"lat":37.7749,"lng":-122.4184}]`,
		CreatedAt:  time.Now().Add(-60 * 24 * time.Hour),
	}
	r.farms[farm1.ID] = farm1

	// Farm 2: Tomato Orchard
	farm2 := &models.Farm{
		ID:         "farm-tomato-id",
		UserID:     "default-user-id",
		Name:       "Valley Tomato Greenhouse",
		Latitude:   37.7858,
		Longitude:  -122.4008,
		Area:       4.2,
		CropType:   "Tomato",
		Season:     "Kharif",
		Boundaries: `[{"lat":37.7858,"lng":-122.4008},{"lat":37.7868,"lng":-122.4008},{"lat":37.7868,"lng":-122.3998},{"lat":37.7858,"lng":-122.3998}]`,
		CreatedAt:  time.Now().Add(-45 * 24 * time.Hour),
	}
	r.farms[farm2.ID] = farm2

	// 3. Seed satellite history records
	now := time.Now()
	for i := 5; i >= 0; i-- {
		date := now.Add(-time.Duration(i*10) * 24 * time.Hour)
		// Farm 1 Records (Wheat - Growing and healthy)
		ndviVal1 := 0.45 + float64(5-i)*0.07 
		eviVal1 := 0.35 + float64(5-i)*0.06 
		healthStatus1 := "Good"
		if ndviVal1 > 0.7 {
			healthStatus1 = "Excellent"
		}
		rec1 := &models.SatelliteRecord{
			ID:               uuid.New().String(),
			FarmID:           farm1.ID,
			RecordDate:       date,
			NDVIScore:        ndviVal1,
			EVIScore:         eviVal1,
			VegetationHealth: healthStatus1,
			MoistureLevel:    75.0 - float64(i)*2.5,
			ReportURL:        "/api/v1/satellite/report/" + farm1.ID + "/" + date.Format("2006-01-02"),
			CreatedAt:        date,
		}
		r.satellite[farm1.ID] = append(r.satellite[farm1.ID], rec1)

		// Farm 2 Records (Tomato - Stressed recently)
		ndviVal2 := 0.65 - float64(5-i)*0.05 // 0.65 down to 0.40 (stressed)
		eviVal2 := 0.50 - float64(5-i)*0.04  // 0.50 down to 0.30
		healthStatus2 := "Good"
		if ndviVal2 < 0.5 {
			healthStatus2 = "Stressed"
		}
		rec2 := &models.SatelliteRecord{
			ID:               uuid.New().String(),
			FarmID:           farm2.ID,
			RecordDate:       date,
			NDVIScore:        ndviVal2,
			EVIScore:         eviVal2,
			VegetationHealth: healthStatus2,
			MoistureLevel:    60.0 - float64(i)*4.0,
			ReportURL:        "/api/v1/satellite/report/" + farm2.ID + "/" + date.Format("2006-01-02"),
			CreatedAt:        date,
		}
		r.satellite[farm2.ID] = append(r.satellite[farm2.ID], rec2)
	}

	// 4. Seed Scan records
	scan1 := &models.Scan{
		ID:                      "scan-1",
		FarmID:                  farm2.ID,
		PlantName:               "Tomato Plant",
		CropType:                "Tomato",
		HealthStatus:            "Unhealthy",
		HealthPercentage:        45.0,
		DiseaseName:             "Tomato Late Blight",
		SeverityLevel:           "High",
		ConfidenceScore:         0.92,
		ImageURL:                "https://images.unsplash.com/photo-1592417817098-8f3d6eb19675?auto=format&fit=crop&q=80&w=400",
		TreatmentRecommendation: "Apply copper-based fungicides immediately. Remove and destroy infected leaves.",
		FertilizerSuggestion:    "Avoid high nitrogen fertilizers as they promote lush foliage which favors disease.",
		IrrigationSuggestion:    "Use drip irrigation instead of overhead sprinklers to keep foliage dry.",
		AffectedRegions:         `[{"x": 120, "y": 80, "w": 150, "h": 200}]`,
		Explanation:             "Late Blight is caused by the oomycete Phytophthora infestans. It leads to rapid defoliation and fruit rot.",
		CreatedAt:               now.Add(-2 * 24 * time.Hour),
	}
	r.scans[farm2.ID] = append(r.scans[farm2.ID], scan1)

	scan2 := &models.Scan{
		ID:                      "scan-2",
		FarmID:                  farm1.ID,
		PlantName:               "Wheat Plant",
		CropType:                "Wheat",
		HealthStatus:            "Healthy",
		HealthPercentage:        95.0,
		DiseaseName:             "None",
		SeverityLevel:           "None",
		ConfidenceScore:         0.98,
		ImageURL:                "https://images.unsplash.com/photo-1574323347407-f5e1ad6d020b?auto=format&fit=crop&q=80&w=400",
		TreatmentRecommendation: "No treatment necessary. Maintain standard monitoring schedules.",
		FertilizerSuggestion:    "Apply recommended nitrogen dosage (NPK 120:60:40) in splits.",
		IrrigationSuggestion:    "Irrigate at critical growth stages: Crown Root Initiation and Flowering.",
		AffectedRegions:         `[]`,
		Explanation:             "The plant shows optimal chlorophyll concentration and healthy cellular leaf structure.",
		CreatedAt:               now.Add(-4 * 24 * time.Hour),
	}
	r.scans[farm1.ID] = append(r.scans[farm1.ID], scan2)

	// 5. Seed notifications
	notifs := []*models.Notification{
		{
			ID:        uuid.New().String(),
			UserID:    "default-user-id",
			Type:      "disease",
			Message:   "WARNING: High severity Tomato Late Blight detected in Valley Tomato Greenhouse!",
			Read:      false,
			CreatedAt: now.Add(-2 * 3600 * time.Second),
		},
		{
			ID:        uuid.New().String(),
			UserID:    "default-user-id",
			Type:      "weather",
			Message:   "ALERT: Heavy storm forecast in 2 days. Secure greenhouses and check drainage channels.",
			Read:      false,
			CreatedAt: now.Add(-5 * 3600 * time.Second),
		},
		{
			ID:        uuid.New().String(),
			UserID:    "default-user-id",
			Type:      "irrigation",
			Message:   "REMINDER: Soil moisture level in Golden Wheat Fields is dropping. Irrigation advised.",
			Read:      true,
			CreatedAt: now.Add(-1 * 24 * time.Hour),
		},
	}
	r.notifications["default-user-id"] = notifs
}

// UserRepository implementation
func (r *MockRegistry) CreateUser(u *models.User) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	if _, exists := r.users[u.Email]; exists {
		return errors.New("user already exists")
	}
	u.ID = uuid.New().String()
	u.CreatedAt = time.Now()
	r.users[u.ID] = u
	r.users[u.Email] = u
	return nil
}

func (r *MockRegistry) GetUserByEmail(email string) (*models.User, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	u, exists := r.users[email]
	if !exists {
		return nil, errors.New("user not found")
	}
	return u, nil
}

func (r *MockRegistry) GetUserByID(id string) (*models.User, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	u, exists := r.users[id]
	if !exists {
		return nil, errors.New("user not found")
	}
	return u, nil
}

// FarmRepository implementation
func (r *MockRegistry) CreateFarm(f *models.Farm) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	f.ID = uuid.New().String()
	f.CreatedAt = time.Now()
	r.farms[f.ID] = f

	// Populate initial satellite record for the farm
	initialSatellite := &models.SatelliteRecord{
		ID:               uuid.New().String(),
		FarmID:           f.ID,
		RecordDate:       time.Now(),
		NDVIScore:        0.65,
		EVIScore:         0.50,
		VegetationHealth: "Good",
		MoistureLevel:    65.0,
		ReportURL:        "/api/v1/satellite/report/" + f.ID + "/" + time.Now().Format("2006-01-02"),
		CreatedAt:        time.Now(),
	}
	r.satellite[f.ID] = []*models.SatelliteRecord{initialSatellite}

	return nil
}

func (r *MockRegistry) GetFarmsByUserID(userID string) ([]models.Farm, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	var list []models.Farm
	for _, f := range r.farms {
		if f.UserID == userID {
			list = append(list, *f)
		}
	}
	return list, nil
}

func (r *MockRegistry) GetFarmByID(id string) (*models.Farm, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	f, exists := r.farms[id]
	if !exists {
		return nil, errors.New("farm not found")
	}
	return f, nil
}

func (r *MockRegistry) DeleteFarm(id string) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	delete(r.farms, id)
	delete(r.satellite, id)
	delete(r.scans, id)
	return nil
}

// SatelliteRepository implementation
func (r *MockRegistry) CreateSatelliteRecord(sr *models.SatelliteRecord) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	sr.ID = uuid.New().String()
	sr.CreatedAt = time.Now()
	r.satellite[sr.FarmID] = append(r.satellite[sr.FarmID], sr)
	return nil
}

func (r *MockRegistry) GetSatelliteRecordsByFarmID(farmID string) ([]models.SatelliteRecord, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	recs, exists := r.satellite[farmID]
	if !exists {
		return []models.SatelliteRecord{}, nil
	}
	var out []models.SatelliteRecord
	for _, rec := range recs {
		out = append(out, *rec)
	}
	return out, nil
}

func (r *MockRegistry) GetLatestSatelliteRecord(farmID string) (*models.SatelliteRecord, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	recs, exists := r.satellite[farmID]
	if !exists || len(recs) == 0 {
		return nil, nil
	}
	return recs[len(recs)-1], nil
}

// ScanRepository implementation
func (r *MockRegistry) CreateScan(s *models.Scan) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	s.ID = uuid.New().String()
	s.CreatedAt = time.Now()
	r.scans[s.FarmID] = append(r.scans[s.FarmID], s)
	return nil
}

func (r *MockRegistry) GetScansByFarmID(farmID string) ([]models.Scan, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	scans, exists := r.scans[farmID]
	if !exists {
		return []models.Scan{}, nil
	}
	var out []models.Scan
	for _, scan := range scans {
		out = append(out, *scan)
	}
	return out, nil
}

func (r *MockRegistry) GetScanByID(id string) (*models.Scan, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	for _, scansList := range r.scans {
		for _, s := range scansList {
			if s.ID == id {
				return s, nil
			}
		}
	}
	return nil, errors.New("scan not found")
}

// NotificationRepository implementation
func (r *MockRegistry) CreateNotification(n *models.Notification) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	n.ID = uuid.New().String()
	n.CreatedAt = time.Now()
	r.notifications[n.UserID] = append(r.notifications[n.UserID], n)
	return nil
}

func (r *MockRegistry) GetNotificationsByUserID(userID string) ([]models.Notification, error) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	notifs, exists := r.notifications[userID]
	if !exists {
		return []models.Notification{}, nil
	}
	var out []models.Notification
	for _, n := range notifs {
		out = append(out, *n)
	}
	return out, nil
}

func (r *MockRegistry) MarkNotificationAsRead(id string) error {
	r.mu.Lock()
	defer r.mu.Unlock()
	for _, notifs := range r.notifications {
		for _, n := range notifs {
			if n.ID == id {
				n.Read = true
				return nil
			}
		}
	}
	return errors.New("notification not found")
}
