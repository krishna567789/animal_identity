package main

import (
	"context"
	"fmt"
	"log"
	"time"

	"go.mongodb.org/mongo-driver/bson"
	"go.mongodb.org/mongo-driver/mongo"
	"go.mongodb.org/mongo-driver/mongo/options"
	"smart_agriculture_ai_platform/backend/internal/config"
)

func main() {
	cfg := config.LoadConfig()
	clientOptions := options.Client().ApplyURI(cfg.MongoURI)
	ctx, _ := context.WithTimeout(context.Background(), 10*time.Second)
	client, _ := mongo.Connect(ctx, clientOptions)
	db := client.Database(cfg.DbName)

	count, err := db.Collection("scans").CountDocuments(ctx, bson.M{})
	if err != nil {
		log.Fatal(err)
	}
	fmt.Printf("Total scans in DB '%s': %d\n", cfg.DbName, count)

	var result bson.M
	db.Collection("scans").FindOne(ctx, bson.M{}).Decode(&result)
	fmt.Printf("One scan: %+v\n", result)
}
