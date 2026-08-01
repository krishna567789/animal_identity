package repository

import "smart_agriculture_ai_platform/backend/internal/models"

type UserRepository interface {
	CreateUser(user *models.User) error
	GetUserByEmail(email string) (*models.User, error)
	GetUserByID(id string) (*models.User, error)
}

type FarmRepository interface {
	CreateFarm(farm *models.Farm) error
	GetFarmsByUserID(userID string) ([]models.Farm, error)
	GetFarmByID(id string) (*models.Farm, error)
	DeleteFarm(id string) error
}

type SatelliteRepository interface {
	CreateSatelliteRecord(record *models.SatelliteRecord) error
	GetSatelliteRecordsByFarmID(farmID string) ([]models.SatelliteRecord, error)
	GetLatestSatelliteRecord(farmID string) (*models.SatelliteRecord, error)
}

type ScanRepository interface {
	CreateScan(scan *models.Scan) error
	GetScansByFarmID(farmID string) ([]models.Scan, error)
	GetScanByID(id string) (*models.Scan, error)
}

type NotificationRepository interface {
	CreateNotification(n *models.Notification) error
	GetNotificationsByUserID(userID string) ([]models.Notification, error)
	MarkNotificationAsRead(id string) error
}

// Registry bundles all repositories together
type Registry struct {
	Users         UserRepository
	Farms         FarmRepository
	Satellite     SatelliteRepository
	Scans         ScanRepository
	Notifications NotificationRepository
}
