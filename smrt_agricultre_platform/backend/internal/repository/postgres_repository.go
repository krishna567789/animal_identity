package repository

import (
	"database/sql"
	"time"

	"github.com/google/uuid"
	"smart_agriculture_ai_platform/backend/internal/models"
)

type PostgresRegistry struct {
	db *sql.DB
}

func NewPostgresRegistry(db *sql.DB) *Registry {
	r := &PostgresRegistry{db: db}
	return &Registry{
		Users:         r,
		Farms:         r,
		Satellite:     r,
		Scans:         r,
		Notifications: r,
	}
}

// UserRepository PostgreSQL implementation
func (r *PostgresRegistry) CreateUser(u *models.User) error {
	u.ID = uuid.New().String()
	u.CreatedAt = time.Now()
	query := `INSERT INTO users (id, name, email, password, created_at) VALUES ($1, $2, $3, $4, $5)`
	_, err := r.db.Exec(query, u.ID, u.Name, u.Email, u.Password, u.CreatedAt)
	return err
}

func (r *PostgresRegistry) GetUserByEmail(email string) (*models.User, error) {
	u := &models.User{}
	query := `SELECT id, name, email, password, created_at FROM users WHERE email = $1`
	err := r.db.QueryRow(query, email).Scan(&u.ID, &u.Name, &u.Email, &u.Password, &u.CreatedAt)
	if err != nil {
		return nil, err
	}
	return u, nil
}

func (r *PostgresRegistry) GetUserByID(id string) (*models.User, error) {
	u := &models.User{}
	query := `SELECT id, name, email, password, created_at FROM users WHERE id = $1`
	err := r.db.QueryRow(query, id).Scan(&u.ID, &u.Name, &u.Email, &u.Password, &u.CreatedAt)
	if err != nil {
		return nil, err
	}
	return u, nil
}

// FarmRepository PostgreSQL implementation
func (r *PostgresRegistry) CreateFarm(f *models.Farm) error {
	f.ID = uuid.New().String()
	f.CreatedAt = time.Now()
	query := `INSERT INTO farms (id, user_id, name, latitude, longitude, area, crop_type, season, boundaries, created_at) 
	          VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)`
	_, err := r.db.Exec(query, f.ID, f.UserID, f.Name, f.Latitude, f.Longitude, f.Area, f.CropType, f.Season, f.Boundaries, f.CreatedAt)
	return err
}

func (r *PostgresRegistry) GetFarmsByUserID(userID string) ([]models.Farm, error) {
	query := `SELECT id, user_id, name, latitude, longitude, area, crop_type, season, boundaries, created_at 
	          FROM farms WHERE user_id = $1 ORDER BY created_at DESC`
	rows, err := r.db.Query(query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var list []models.Farm
	for rows.Next() {
		var f models.Farm
		err := rows.Scan(&f.ID, &f.UserID, &f.Name, &f.Latitude, &f.Longitude, &f.Area, &f.CropType, &f.Season, &f.Boundaries, &f.CreatedAt)
		if err != nil {
			return nil, err
		}
		list = append(list, f)
	}
	return list, nil
}

func (r *PostgresRegistry) GetFarmByID(id string) (*models.Farm, error) {
	f := &models.Farm{}
	query := `SELECT id, user_id, name, latitude, longitude, area, crop_type, season, boundaries, created_at 
	          FROM farms WHERE id = $1`
	err := r.db.QueryRow(query, id).Scan(&f.ID, &f.UserID, &f.Name, &f.Latitude, &f.Longitude, &f.Area, &f.CropType, &f.Season, &f.Boundaries, &f.CreatedAt)
	if err != nil {
		return nil, err
	}
	return f, nil
}

func (r *PostgresRegistry) DeleteFarm(id string) error {
	query := `DELETE FROM farms WHERE id = $1`
	_, err := r.db.Exec(query, id)
	return err
}

// SatelliteRepository PostgreSQL implementation
func (r *PostgresRegistry) CreateSatelliteRecord(sr *models.SatelliteRecord) error {
	sr.ID = uuid.New().String()
	sr.CreatedAt = time.Now()
	query := `INSERT INTO satellite_records (id, farm_id, record_date, ndvi_score, evi_score, vegetation_health, moisture_level, report_url, created_at) 
	          VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)`
	_, err := r.db.Exec(query, sr.ID, sr.FarmID, sr.RecordDate, sr.NDVIScore, sr.EVIScore, sr.VegetationHealth, sr.MoistureLevel, sr.ReportURL, sr.CreatedAt)
	return err
}

func (r *PostgresRegistry) GetSatelliteRecordsByFarmID(farmID string) ([]models.SatelliteRecord, error) {
	query := `SELECT id, farm_id, record_date, ndvi_score, evi_score, vegetation_health, moisture_level, report_url, created_at 
	          FROM satellite_records WHERE farm_id = $1 ORDER BY record_date ASC`
	rows, err := r.db.Query(query, farmID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var list []models.SatelliteRecord
	for rows.Next() {
		var sr models.SatelliteRecord
		err := rows.Scan(&sr.ID, &sr.FarmID, &sr.RecordDate, &sr.NDVIScore, &sr.EVIScore, &sr.VegetationHealth, &sr.MoistureLevel, &sr.ReportURL, &sr.CreatedAt)
		if err != nil {
			return nil, err
		}
		list = append(list, sr)
	}
	return list, nil
}

func (r *PostgresRegistry) GetLatestSatelliteRecord(farmID string) (*models.SatelliteRecord, error) {
	sr := &models.SatelliteRecord{}
	query := `SELECT id, farm_id, record_date, ndvi_score, evi_score, vegetation_health, moisture_level, report_url, created_at 
	          FROM satellite_records WHERE farm_id = $1 ORDER BY record_date DESC LIMIT 1`
	err := r.db.QueryRow(query, farmID).Scan(&sr.ID, &sr.FarmID, &sr.RecordDate, &sr.NDVIScore, &sr.EVIScore, &sr.VegetationHealth, &sr.MoistureLevel, &sr.ReportURL, &sr.CreatedAt)
	if err == sql.ErrNoRows {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return sr, nil
}

// ScanRepository PostgreSQL implementation
func (r *PostgresRegistry) CreateScan(s *models.Scan) error {
	s.ID = uuid.New().String()
	s.CreatedAt = time.Now()
	query := `INSERT INTO scans (id, farm_id, plant_name, crop_type, health_status, health_percentage, disease_name, severity_level, confidence_score, image_url, treatment_recommendations, fertilizer_suggestions, irrigation_suggestions, affected_regions, explanation, created_at) 
	          VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16)`
	_, err := r.db.Exec(query, s.ID, s.FarmID, s.PlantName, s.CropType, s.HealthStatus, s.HealthPercentage, s.DiseaseName, s.SeverityLevel, s.ConfidenceScore, s.ImageURL, s.TreatmentRecommendation, s.FertilizerSuggestion, s.IrrigationSuggestion, s.AffectedRegions, s.Explanation, s.CreatedAt)
	return err
}

func (r *PostgresRegistry) GetScansByFarmID(farmID string) ([]models.Scan, error) {
	query := `SELECT id, farm_id, plant_name, crop_type, health_status, health_percentage, disease_name, severity_level, confidence_score, image_url, treatment_recommendations, fertilizer_suggestions, irrigation_suggestions, affected_regions, explanation, created_at 
	          FROM scans WHERE farm_id = $1 ORDER BY created_at DESC`
	rows, err := r.db.Query(query, farmID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var list []models.Scan
	for rows.Next() {
		var s models.Scan
		err := rows.Scan(&s.ID, &s.FarmID, &s.PlantName, &s.CropType, &s.HealthStatus, &s.HealthPercentage, &s.DiseaseName, &s.SeverityLevel, &s.ConfidenceScore, &s.ImageURL, &s.TreatmentRecommendation, &s.FertilizerSuggestion, &s.IrrigationSuggestion, &s.AffectedRegions, &s.Explanation, &s.CreatedAt)
		if err != nil {
			return nil, err
		}
		list = append(list, s)
	}
	return list, nil
}

func (r *PostgresRegistry) GetScanByID(id string) (*models.Scan, error) {
	s := &models.Scan{}
	query := `SELECT id, farm_id, plant_name, crop_type, health_status, health_percentage, disease_name, severity_level, confidence_score, image_url, treatment_recommendations, fertilizer_suggestions, irrigation_suggestions, affected_regions, explanation, created_at 
	          FROM scans WHERE id = $1`
	err := r.db.QueryRow(query, id).Scan(&s.ID, &s.FarmID, &s.PlantName, &s.CropType, &s.HealthStatus, &s.HealthPercentage, &s.DiseaseName, &s.SeverityLevel, &s.ConfidenceScore, &s.ImageURL, &s.TreatmentRecommendation, &s.FertilizerSuggestion, &s.IrrigationSuggestion, &s.AffectedRegions, &s.Explanation, &s.CreatedAt)
	if err != nil {
		return nil, err
	}
	return s, nil
}

// NotificationRepository PostgreSQL implementation
func (r *PostgresRegistry) CreateNotification(n *models.Notification) error {
	n.ID = uuid.New().String()
	n.CreatedAt = time.Now()
	query := `INSERT INTO notifications (id, user_id, type, message, read, created_at) 
	          VALUES ($1, $2, $3, $4, $5, $6)`
	_, err := r.db.Exec(query, n.ID, n.UserID, n.Type, n.Message, n.Read, n.CreatedAt)
	return err
}

func (r *PostgresRegistry) GetNotificationsByUserID(userID string) ([]models.Notification, error) {
	query := `SELECT id, user_id, type, message, read, created_at 
	          FROM notifications WHERE user_id = $1 ORDER BY created_at DESC`
	rows, err := r.db.Query(query, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var list []models.Notification
	for rows.Next() {
		var n models.Notification
		err := rows.Scan(&n.ID, &n.UserID, &n.Type, &n.Message, &n.Read, &n.CreatedAt)
		if err != nil {
			return nil, err
		}
		list = append(list, n)
	}
	return list, nil
}

func (r *PostgresRegistry) MarkNotificationAsRead(id string) error {
	query := `UPDATE notifications SET read = TRUE WHERE id = $1`
	_, err := r.db.Exec(query, id)
	return err
}
