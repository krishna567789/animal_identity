package repository

import (
	"context"
	"time"

	"github.com/google/uuid"
	"go.mongodb.org/mongo-driver/bson"
	"go.mongodb.org/mongo-driver/mongo"
	"go.mongodb.org/mongo-driver/mongo/options"
	"smart_agriculture_ai_platform/backend/internal/models"
)

type MongoRegistry struct {
	db *mongo.Database
}

func NewMongoRegistry(db *mongo.Database) *Registry {
	r := &MongoRegistry{db: db}
	return &Registry{
		Users:         r,
		Farms:         r,
		Satellite:     r,
		Scans:         r,
		Notifications: r,
	}
}

// UserRepository Mongo implementation
func (r *MongoRegistry) CreateUser(u *models.User) error {
	u.ID = uuid.New().String()
	u.CreatedAt = time.Now()
	_, err := r.db.Collection("users").InsertOne(context.Background(), u)
	return err
}

func (r *MongoRegistry) GetUserByEmail(email string) (*models.User, error) {
	var u models.User
	err := r.db.Collection("users").FindOne(context.Background(), bson.M{"email": email}).Decode(&u)
	if err != nil {
		return nil, err
	}
	return &u, nil
}

func (r *MongoRegistry) GetUserByID(id string) (*models.User, error) {
	var u models.User
	err := r.db.Collection("users").FindOne(context.Background(), bson.M{"_id": id}).Decode(&u)
	if err != nil {
		return nil, err
	}
	return &u, nil
}

// FarmRepository Mongo implementation
func (r *MongoRegistry) CreateFarm(f *models.Farm) error {
	f.ID = uuid.New().String()
	f.CreatedAt = time.Now()
	_, err := r.db.Collection("farms").InsertOne(context.Background(), f)
	return err
}

func (r *MongoRegistry) GetFarmsByUserID(userID string) ([]models.Farm, error) {
	opts := options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}})
	cursor, err := r.db.Collection("farms").Find(context.Background(), bson.M{"user_id": userID}, opts)
	if err != nil {
		return nil, err
	}
	var list []models.Farm
	if err = cursor.All(context.Background(), &list); err != nil {
		return nil, err
	}
	if list == nil {
		return []models.Farm{}, nil
	}
	return list, nil
}

func (r *MongoRegistry) GetFarmByID(id string) (*models.Farm, error) {
	var f models.Farm
	err := r.db.Collection("farms").FindOne(context.Background(), bson.M{"_id": id}).Decode(&f)
	if err != nil {
		return nil, err
	}
	return &f, nil
}

func (r *MongoRegistry) DeleteFarm(id string) error {
	_, err := r.db.Collection("farms").DeleteOne(context.Background(), bson.M{"_id": id})
	return err
}

// SatelliteRepository Mongo implementation
func (r *MongoRegistry) CreateSatelliteRecord(sr *models.SatelliteRecord) error {
	sr.ID = uuid.New().String()
	sr.CreatedAt = time.Now()
	_, err := r.db.Collection("satellite_records").InsertOne(context.Background(), sr)
	return err
}

func (r *MongoRegistry) GetSatelliteRecordsByFarmID(farmID string) ([]models.SatelliteRecord, error) {
	opts := options.Find().SetSort(bson.D{{Key: "record_date", Value: 1}})
	cursor, err := r.db.Collection("satellite_records").Find(context.Background(), bson.M{"farm_id": farmID}, opts)
	if err != nil {
		return nil, err
	}
	var list []models.SatelliteRecord
	if err = cursor.All(context.Background(), &list); err != nil {
		return nil, err
	}
	if list == nil {
		return []models.SatelliteRecord{}, nil
	}
	return list, nil
}

func (r *MongoRegistry) GetLatestSatelliteRecord(farmID string) (*models.SatelliteRecord, error) {
	var sr models.SatelliteRecord
	opts := options.FindOne().SetSort(bson.D{{Key: "record_date", Value: -1}})
	err := r.db.Collection("satellite_records").FindOne(context.Background(), bson.M{"farm_id": farmID}, opts).Decode(&sr)
	if err == mongo.ErrNoDocuments {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &sr, nil
}

// ScanRepository Mongo implementation
func (r *MongoRegistry) CreateScan(s *models.Scan) error {
	s.ID = uuid.New().String()
	s.CreatedAt = time.Now()
	_, err := r.db.Collection("scans").InsertOne(context.Background(), s)
	return err
}

func (r *MongoRegistry) GetScansByFarmID(farmID string) ([]models.Scan, error) {
	opts := options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}})
	cursor, err := r.db.Collection("scans").Find(context.Background(), bson.M{"farm_id": farmID}, opts)
	if err != nil {
		return nil, err
	}
	var list []models.Scan
	if err = cursor.All(context.Background(), &list); err != nil {
		return nil, err
	}
	if list == nil {
		return []models.Scan{}, nil
	}
	return list, nil
}

func (r *MongoRegistry) GetScanByID(id string) (*models.Scan, error) {
	var s models.Scan
	err := r.db.Collection("scans").FindOne(context.Background(), bson.M{"_id": id}).Decode(&s)
	if err != nil {
		return nil, err
	}
	return &s, nil
}

// NotificationRepository Mongo implementation
func (r *MongoRegistry) CreateNotification(n *models.Notification) error {
	n.ID = uuid.New().String()
	n.CreatedAt = time.Now()
	_, err := r.db.Collection("notifications").InsertOne(context.Background(), n)
	return err
}

func (r *MongoRegistry) GetNotificationsByUserID(userID string) ([]models.Notification, error) {
	opts := options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}})
	cursor, err := r.db.Collection("notifications").Find(context.Background(), bson.M{"user_id": userID}, opts)
	if err != nil {
		return nil, err
	}
	var list []models.Notification
	if err = cursor.All(context.Background(), &list); err != nil {
		return nil, err
	}
	if list == nil {
		return []models.Notification{}, nil
	}
	return list, nil
}

func (r *MongoRegistry) MarkNotificationAsRead(id string) error {
	_, err := r.db.Collection("notifications").UpdateOne(
		context.Background(),
		bson.M{"_id": id},
		bson.M{"$set": bson.M{"read": true}},
	)
	return err
}
