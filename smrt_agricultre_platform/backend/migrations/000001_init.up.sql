CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE TABLE IF NOT EXISTS farms (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    area DOUBLE PRECISION NOT NULL,
    crop_type VARCHAR(255) NOT NULL,
    season VARCHAR(255) NOT NULL,
    boundaries TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE TABLE IF NOT EXISTS satellite_records (
    id VARCHAR(36) PRIMARY KEY,
    farm_id VARCHAR(36) NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
    record_date TIMESTAMP WITH TIME ZONE NOT NULL,
    ndvi_score DOUBLE PRECISION NOT NULL,
    evi_score DOUBLE PRECISION NOT NULL,
    vegetation_health VARCHAR(255) NOT NULL,
    moisture_level DOUBLE PRECISION NOT NULL,
    report_url VARCHAR(512) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE TABLE IF NOT EXISTS scans (
    id VARCHAR(36) PRIMARY KEY,
    farm_id VARCHAR(36) NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
    plant_name VARCHAR(255) NOT NULL,
    crop_type VARCHAR(255) NOT NULL,
    health_status VARCHAR(255) NOT NULL,
    health_percentage DOUBLE PRECISION NOT NULL,
    disease_name VARCHAR(255) NOT NULL,
    severity_level VARCHAR(255) NOT NULL,
    confidence_score DOUBLE PRECISION NOT NULL,
    image_url VARCHAR(512) NOT NULL,
    treatment_recommendations TEXT NOT NULL,
    fertilizer_suggestions TEXT NOT NULL,
    irrigation_suggestions TEXT NOT NULL,
    affected_regions TEXT NOT NULL,
    explanation TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE TABLE IF NOT EXISTS notifications (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);
