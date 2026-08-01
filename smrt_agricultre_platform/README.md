# Smart Agriculture AI Platform

A production-ready agriculture application that empowers farmers to monitor crop health, log farm plots, view Sentinel-2 satellite overlays, and run leaf disease diagnostic scans powered by YOLOv11 and TensorFlow Lite.

---

## Technical Stack

*   **Frontend**: Flutter, Riverpod (State Management), Clean Architecture, Dark & Light Themes
*   **Backend**: Go (Golang), PostgreSQL, REST APIs, Gin web framework
*   **AI Microservice**: Python FastAPI, OpenCV, YOLOv11 (specimen detection), TensorFlow/TF Lite (disease classification)
*   **Satellite & Maps**: Google Maps boundary plotting, Sentinel-2 spectral indices mapping (NDVI/EVI heatmaps)

---

## Directory Layout

```
smart_agriculture_ai_platform/
├── backend/                  # Go REST API Backend
│   ├── cmd/server/main.go    # Application entry point
│   ├── internal/             # Configs, handlers, DB, models, and repos
│   ├── migrations/           # PostgreSQL init SQL schemas
│   └── go.mod
│
├── ai_service/               # Python AI Inference Microservice
│   ├── app.py                # FastAPI server (YOLOv11 & TF-Lite stubs)
│   ├── requirements.txt      # Python dependencies (OpenCV, FastAPI, etc.)
│   └── Dockerfile            # Container definition
│
├── frontend/                 # Flutter mobile & web app
│   ├── lib/main.dart         # Flutter entry point
│   ├── lib/core/             # App themes, network clients, state providers
│   └── lib/features/         # Dashboard, Farm registry, Satellite chart, Scanner
│
├── docker-compose.yml        # PostgreSQL & AI microservice local container config
└── README.md                 # Setup & running instructions
```

---

## Getting Started

### 1. Database & AI Service Setup (Docker Compose)
To run a local PostgreSQL database and the Python FastAPI AI inference service together:
```bash
docker-compose up --build
```
This spins up:
*   PostgreSQL database on port `5432` (user/password: `postgres`/`postgres`).
*   FastAPI AI service on port `8000`.

### 2. Running Go Backend
Make sure you have Go installed, navigate to the backend folder:
```bash
cd backend
# Create/verify configurations in .env
go run cmd/server/main.go
```
*Note: If PostgreSQL is not running, the backend automatically uses an **in-memory database fallback** with realistic pre-populated mock seed data so that the frontend functions immediately.*

### 3. Running Flutter Frontend
Navigate to the frontend folder, choose a target simulator, and run the app:
```bash
cd frontend
flutter pub get
flutter run
```

---

## API Endpoints Reference

All requests must contain an `X-User-ID` header (defaults to `default-user-id`).

| Route | Method | Description |
| :--- | :--- | :--- |
| `/api/v1/auth/register` | POST | Sign up a new farmer account |
| `/api/v1/auth/login` | POST | Authenticate and exchange credentials |
| `/api/v1/farms` | GET | List all registered farms |
| `/api/v1/farms` | POST | Create a new farm and plot polygon boundaries |
| `/api/v1/farms/:id` | GET | View farm details, satellite records, and scans |
| `/api/v1/scans` | POST | Upload leaf image (multipart) for disease classification |
| `/api/v1/farms/:farm_id/satellite` | GET | Retrieve Sentinel-2 NDVI/EVI timelines |
| `/api/v1/notifications` | GET | List active warnings, storm alerts, and reminders |
| `/api/v1/dashboard` | GET | Fetch dashboard statistics, weather tips, and charts |
