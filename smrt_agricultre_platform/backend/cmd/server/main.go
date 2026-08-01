package main

import (
	"context"
	"database/sql"
	"fmt"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/gin-gonic/gin"
	_ "github.com/lib/pq"
	"go.mongodb.org/mongo-driver/mongo"
	"go.mongodb.org/mongo-driver/mongo/options"
	"smart_agriculture_ai_platform/backend/internal/config"
	"smart_agriculture_ai_platform/backend/internal/handlers"
	"smart_agriculture_ai_platform/backend/internal/repository"
	"smart_agriculture_ai_platform/backend/internal/service/ai"
)

func main() {
	// 1. Load Configurations
	cfg := config.LoadConfig()
	log.Printf("Starting Smart Agriculture AI Platform Backend in %s mode...", cfg.Env)

	// 2. Initialize Repositories (PostgreSQL vs In-Memory Fallback)
	var repoRegistry *repository.Registry
	var dbConn *sql.DB

	if cfg.MongoURI != "" {
		// MongoDB Connection
		log.Printf("Connecting to MongoDB Atlas...")
		clientOptions := options.Client().ApplyURI(cfg.MongoURI)
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()

		client, err := mongo.Connect(ctx, clientOptions)
		if err != nil || client.Ping(ctx, nil) != nil {
			log.Printf("WARNING: MongoDB Atlas unreachable. Gracefully falling back to in-memory database.")
			repoRegistry = repository.NewMockRegistry()
		} else {
			log.Println("Successfully connected to MongoDB Atlas!")
			db := client.Database(cfg.DbName)
			repoRegistry = repository.NewMongoRegistry(db)
		}

	} else if !cfg.DbFallback {
		// Attempt PostgreSQL Connection
		connStr := fmt.Sprintf("host=%s port=%s user=%s password=%s dbname=%s sslmode=%s",
			cfg.DbHost, cfg.DbPort, cfg.DbUser, cfg.DbPassword, cfg.DbName, cfg.DbSSLMode)
		
		log.Printf("Connecting to PostgreSQL at %s:%s...", cfg.DbHost, cfg.DbPort)
		db, err := sql.Open("postgres", connStr)
		if err != nil {
			log.Fatalf("Failed to open database connection: %v", err)
		}
		
		if err = db.Ping(); err != nil {
			log.Fatalf("Failed to ping database: %v. Set DB_FALLBACK=true in .env to run without PostgreSQL.", err)
		}
		
		log.Println("Successfully connected to PostgreSQL database!")
		dbConn = db
		defer dbConn.Close()

		// Run database migrations on startup
		migrationPath := "migrations/000001_init.up.sql"
		log.Printf("Running database migrations from %s...", migrationPath)
		migrationSQL, err := os.ReadFile(migrationPath)
		if err != nil {
			log.Fatalf("Failed to read migration file: %v", err)
		}

		if _, err = db.Exec(string(migrationSQL)); err != nil {
			log.Fatalf("Failed to execute database migrations: %v", err)
		}
		log.Println("Database migrations executed successfully!")

		repoRegistry = repository.NewPostgresRegistry(dbConn)
	} else {
		// PostgreSQL is bypassed, use mock storage
		log.Println("WARNING: Running with in-memory fallback database. Data will NOT persist across restarts.")
		repoRegistry = repository.NewMockRegistry()
	}

	// 3. Initialize AI Inference Service
	aiService := ai.NewAIService(cfg.AiServiceURL)
	log.Printf("AI Microservice client configured with endpoint: %s", cfg.AiServiceURL)

	// 4. Initialize Handlers
	h := handlers.NewHandler(repoRegistry, aiService)

	// 5. Setup Gin Web Server
	gin.SetMode(gin.ReleaseMode)
	if cfg.Env == "development" {
		gin.SetMode(gin.DebugMode)
	}

	r := gin.Default()

	// Simple CORS Middleware
	r.Use(func(c *gin.Context) {
		c.Writer.Header().Set("Access-Control-Allow-Origin", "*")
		c.Writer.Header().Set("Access-Control-Allow-Credentials", "true")
		c.Writer.Header().Set("Access-Control-Allow-Headers", "Content-Type, Content-Length, Accept-Encoding, X-CSRF-Token, Authorization, accept, origin, Cache-Control, X-Requested-With, X-User-ID")
		c.Writer.Header().Set("Access-Control-Allow-Methods", "POST, OPTIONS, GET, PUT, DELETE")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}

		c.Next()
	})

	// Serve the uploaded images locally
	r.Static("/uploads", "./uploads")

	// 6. Register REST Routes
	api := r.Group("/api/v1")
	{
		// Authentication Routes
		auth := api.Group("/auth")
		{
			auth.POST("/register", h.RegisterUser)
			auth.POST("/login", h.LoginUser)
		}

		// Farm Management Routes
		farms := api.Group("/farms")
		{
			farms.POST("", h.CreateFarm)
			farms.GET("", h.GetFarms)
			farms.GET("/:id", h.GetFarmDetails)
			farms.DELETE("/:id", h.DeleteFarm)
			
			// Sub-routes for specific farms
			farms.GET("/:id/scans", h.GetScans)
			farms.GET("/:id/satellite", h.GetSatelliteRecords)
			farms.GET("/:id/report", h.GenerateMockPDFReport)
		}

		// Leaf Image AI Scan Upload Route
		api.POST("/scans", h.UploadScan)

		// Notifications Routes
		notifs := api.Group("/notifications")
		{
			notifs.GET("", h.GetNotifications)
			notifs.POST("/:id/read", h.MarkNotificationRead)
		}

		// AI Insights Dashboard
		api.GET("/dashboard", h.GetDashboardSummary)
	}

	// Health check endpoint
	r.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"status": "healthy",
			"time":   time.Now().Format(time.RFC3339),
			"database": func() string {
				if cfg.MongoURI != "" {
					return "mongodb"
				}
				if cfg.DbFallback {
					return "in_memory"
				}
				return "postgres"
			}(),
		})
	})

	// 7. Start HTTP Server
	serverAddr := ":" + cfg.Port
	log.Printf("Server listening on %s", serverAddr)
	if err := r.Run(serverAddr); err != nil {
		log.Fatalf("Server failed to run: %v", err)
	}
}
