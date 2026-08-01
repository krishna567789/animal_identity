package config

import (
	"log"
	"os"
	"strconv"

	"github.com/joho/godotenv"
)

type Config struct {
	Port         string
	Env          string
	DbFallback   bool
	DbHost       string
	DbPort       string
	DbUser       string
	DbPassword   string
	DbName       string
	DbSSLMode    string
	MongoURI     string
	AiServiceURL string
}

func LoadConfig() *Config {
	// Try to load .env, but don't fail if it's missing (e.g. in production env vars are set directly)
	if err := godotenv.Load(); err != nil {
		log.Println("No .env file found, using system environment variables")
	}

	fallback, err := strconv.ParseBool(getEnv("DB_FALLBACK", "true"))
	if err != nil {
		fallback = true
	}

	return &Config{
		Port:         getEnv("PORT", "8080"),
		Env:          getEnv("ENV", "development"),
		DbFallback:   fallback,
		DbHost:       getEnv("DB_HOST", "localhost"),
		DbPort:       getEnv("DB_PORT", "5432"),
		DbUser:       getEnv("DB_USER", "postgres"),
		DbPassword:   getEnv("DB_PASSWORD", "postgres"),
		DbName:       getEnv("DB_NAME", "smart_agriculture"),
		DbSSLMode:    getEnv("DB_SSLMODE", "disable"),
		MongoURI:     getEnv("MONGO_URI", ""),
		AiServiceURL: getEnv("AI_SERVICE_URL", "http://localhost:8000"),
	}
}

func getEnv(key, defaultValue string) string {
	if value, exists := os.LookupEnv(key); exists {
		return value
	}
	return defaultValue
}
