package handlers

import (
	"fmt"
	"io/ioutil"
	"net/http"
	"path/filepath"
	"time"

	"github.com/gin-gonic/gin"
	"smart_agriculture_ai_platform/backend/internal/models"
	"smart_agriculture_ai_platform/backend/internal/repository"
	"smart_agriculture_ai_platform/backend/internal/service/ai"
)

type Handler struct {
	repo      *repository.Registry
	aiService *ai.AIService
}

func NewHandler(repo *repository.Registry, ai *ai.AIService) *Handler {
	return &Handler{
		repo:      repo,
		aiService: ai,
	}
}

// Helper to get authenticated User ID (defaults to default-user-id for easy testing)
func (h *Handler) getUserID(c *gin.Context) string {
	userID := c.GetHeader("X-User-ID")
	if userID == "" {
		return "default-user-id"
	}
	return userID
}

// RegisterUser handles user registration
func (h *Handler) RegisterUser(c *gin.Context) {
	var input struct {
		Name     string `json:"name" binding:"required"`
		Email    string `json:"email" binding:"required"`
		Password string `json:"password" binding:"required"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	user := &models.User{
		Name:     input.Name,
		Email:    input.Email,
		Password: input.Password,
	}

	if err := h.repo.Users.CreateUser(user); err != nil {
		c.JSON(http.StatusConflict, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, user)
}

// LoginUser handles user login
func (h *Handler) LoginUser(c *gin.Context) {
	var input struct {
		Email    string `json:"email" binding:"required"`
		Password string `json:"password" binding:"required"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	user, err := h.repo.Users.GetUserByEmail(input.Email)
	if err != nil || user.Password != input.Password {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid email or password"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"token": "mock-jwt-token-for-" + user.ID,
		"user":  user,
	})
}

// CreateFarm handles registering a new farm boundary
func (h *Handler) CreateFarm(c *gin.Context) {
	var farm models.Farm
	if err := c.ShouldBindJSON(&farm); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	farm.UserID = h.getUserID(c)
	if err := h.repo.Farms.CreateFarm(&farm); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusCreated, farm)
}

// GetFarms returns all farms for the authenticated user
func (h *Handler) GetFarms(c *gin.Context) {
	userID := h.getUserID(c)
	farms, err := h.repo.Farms.GetFarmsByUserID(userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, farms)
}

// GetFarmDetails returns detailed stats including historical satellite data
func (h *Handler) GetFarmDetails(c *gin.Context) {
	id := c.Param("id")
	farm, err := h.repo.Farms.GetFarmByID(id)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "farm not found"})
		return
	}

	records, _ := h.repo.Satellite.GetSatelliteRecordsByFarmID(id)
	scans, _ := h.repo.Scans.GetScansByFarmID(id)

	c.JSON(http.StatusOK, gin.H{
		"farm":             farm,
		"satellite_record": records,
		"scans":            scans,
	})
}

// DeleteFarm removes a farm registry
func (h *Handler) DeleteFarm(c *gin.Context) {
	id := c.Param("id")
	if err := h.repo.Farms.DeleteFarm(id); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, gin.H{"message": "farm deleted successfully"})
}

// UploadScan processes leaf image upload and disease classification
func (h *Handler) UploadScan(c *gin.Context) {
	farmID := c.PostForm("farm_id")
	cropType := c.PostForm("crop_type")

	file, err := c.FormFile("image")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "image file is required"})
		return
	}

	// Read file contents to bytes
	openedFile, err := file.Open()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to open image"})
		return
	}
	defer openedFile.Close()

	imageBytes, err := ioutil.ReadAll(openedFile)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "failed to read image file"})
		return
	}

	// Run AI Analysis
	scan, err := h.aiService.AnalyzeImage(imageBytes, file.Filename, cropType)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "AI analysis failed: " + err.Error()})
		return
	}

	// Save the image locally so the frontend can download it
	imageFileName := fmt.Sprintf("%d_%s", time.Now().Unix(), file.Filename)
	imagePath := filepath.Join("uploads", imageFileName)
	if err := ioutil.WriteFile(imagePath, imageBytes, 0644); err == nil {
		// Replace localhost with 10.0.2.2 if testing on android emulator, or just use a relative path
		scan.ImageURL = "http://localhost:8080/uploads/" + imageFileName
	}

	// Associate scan with farm
	scan.FarmID = farmID

	// Save scan details
	if err := h.repo.Scans.CreateScan(scan); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// Generate critical notifications if disease is detected
	if scan.HealthStatus == "Unhealthy" {
		userID := h.getUserID(c)
		farmName := "Unknown Farm"
		if farm, err := h.repo.Farms.GetFarmByID(farmID); err == nil {
			farmName = farm.Name
		}

		notif := &models.Notification{
			UserID: userID,
			Type:   "disease",
			Message: "WARNING: " + scan.SeverityLevel + " severity " + scan.DiseaseName +
				" detected in your crop at '" + farmName + "'!",
			Read: false,
		}
		_ = h.repo.Notifications.CreateNotification(notif)
	}

	c.JSON(http.StatusOK, scan)
}

// GetScans returns all leaf scans for a farm
func (h *Handler) GetScans(c *gin.Context) {
	farmID := c.Param("id")
	scans, err := h.repo.Scans.GetScansByFarmID(farmID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, scans)
}

// GetSatelliteRecords returns the timeline NDVI reports for a farm
func (h *Handler) GetSatelliteRecords(c *gin.Context) {
	farmID := c.Param("id")
	records, err := h.repo.Satellite.GetSatelliteRecordsByFarmID(farmID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, records)
}

// GetNotifications returns all warning and reminder logs
func (h *Handler) GetNotifications(c *gin.Context) {
	userID := h.getUserID(c)
	notifs, err := h.repo.Notifications.GetNotificationsByUserID(userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, notifs)
}

// MarkNotificationRead marks notifications as read
func (h *Handler) MarkNotificationRead(c *gin.Context) {
	id := c.Param("id")
	if err := h.repo.Notifications.MarkNotificationAsRead(id); err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": err.Error()})
		return
	}
	c.JSON(http.StatusOK, gin.H{"message": "notification marked as read"})
}

// GetDashboardSummary aggregates statistics for the frontend home panel
func (h *Handler) GetDashboardSummary(c *gin.Context) {
	userID := h.getUserID(c)

	// Fetch all user farms
	farms, err := h.repo.Farms.GetFarmsByUserID(userID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	if len(farms) == 0 {
		c.JSON(http.StatusOK, models.DashboardSummary{
			FarmHealthScore:    100.0,
			CropGrowthProgress: 0.0,
			WeatherRecommendations: []string{
				"Add your first farm to see dynamic crop conditions.",
				"Check back once weather satellite mapping is sync'd.",
			},
		})
		return
	}

	var totalNDVI float64
	var countNDVI float64
	var allScans []models.Scan
	var unreadAlerts []models.Notification

	// Gather stats
	for _, farm := range farms {
		if latestSR, _ := h.repo.Satellite.GetLatestSatelliteRecord(farm.ID); latestSR != nil {
			totalNDVI += latestSR.NDVIScore
			countNDVI++
		}
		if farmScans, _ := h.repo.Scans.GetScansByFarmID(farm.ID); len(farmScans) > 0 {
			allScans = append(allScans, farmScans...)
		}
	}

	allNotifs, _ := h.repo.Notifications.GetNotificationsByUserID(userID)
	for _, n := range allNotifs {
		if !n.Read && n.Type == "disease" {
			unreadAlerts = append(unreadAlerts, n)
		}
	}

	// Calculate average health score from NDVI (scale 0-1 mapped to 0-100)
	avgHealth := 85.0 // fallback default
	if countNDVI > 0 {
		avgHealth = (totalNDVI / countNDVI) * 100.0
		if avgHealth > 100 {
			avgHealth = 100
		}
	}

	// Generate weather advice depending on month/season
	now := time.Now()
	weatherTips := []string{
		"High humidity predicted. Inspect lower leaves for early blight.",
		"Optimal solar radiation expected. Standard drip irrigation cycle recommended.",
	}
	if now.Month() >= time.June && now.Month() <= time.September {
		weatherTips = []string{
			"Monsoon season: Ensure proper farm gutter drainage to avoid root rot.",
			"Slightly cooler conditions: Check wheat fields for powdery mildew spots.",
		}
	}

	summary := models.DashboardSummary{
		FarmHealthScore:        avgHealth,
		DiseaseAlerts:          unreadAlerts,
		CropGrowthProgress:     72.4, // Mock overall crop growth state
		WeatherRecommendations: weatherTips,
		HistoricalScans:        allScans,
	}

	// Append the latest satellite record for additional details
	if len(farms) > 0 {
		if latestSR, _ := h.repo.Satellite.GetLatestSatelliteRecord(farms[0].ID); latestSR != nil {
			summary.RecentSatelliteRecord = latestSR
		}
	}

	c.JSON(http.StatusOK, summary)
}

// GenerateMockPDFReport generates a simple response representing a PDF report download
func (h *Handler) GenerateMockPDFReport(c *gin.Context) {
	farmID := c.Param("id")
	farm, err := h.repo.Farms.GetFarmByID(farmID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "farm not found"})
		return
	}

	// Set content type to simulate downloading PDF
	c.Header("Content-Disposition", "attachment; filename=farm_health_report_"+farm.Name+".pdf")
	c.Header("Content-Type", "application/pdf")
	
	// Write dummy bytes representing a PDF
	pdfBytes := []byte("%PDF-1.4 ... [Mock Smart Agriculture Farm Report PDF Data for " + farm.Name + "] ...")
	c.Data(http.StatusOK, "application/pdf", pdfBytes)
}
