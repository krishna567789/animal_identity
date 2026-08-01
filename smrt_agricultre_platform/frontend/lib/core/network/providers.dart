import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'dart:io';
import 'api_client.dart';

// ==========================================
// MODELS
// ==========================================

class Farm {
  final String id;
  final String userId;
  final String name;
  final double latitude;
  final double longitude;
  final double area;
  final String cropType;
  final String season;
  final String boundaries; // Coordinate list JSON string
  final DateTime createdAt;

  Farm({
    required this.id,
    required this.userId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.area,
    required this.cropType,
    required this.season,
    required this.boundaries,
    required this.createdAt,
  });

  factory Farm.fromJson(Map<String, dynamic> json) {
    return Farm(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      name: json['name'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      area: (json['area'] as num?)?.toDouble() ?? 0.0,
      cropType: json['crop_type'] ?? '',
      season: json['season'] ?? '',
      boundaries: json['boundaries'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'area': area,
      'crop_type': cropType,
      'season': season,
      'boundaries': boundaries,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class Scan {
  final String id;
  final String farmID;
  final String plantName;
  final String cropType;
  final String healthStatus;
  final double healthPercentage;
  final String diseaseName;
  final String severityLevel;
  final double confidenceScore;
  final String imageURL;
  final String treatmentRecommendations;
  final String fertilizerSuggestions;
  final String irrigationSuggestions;
  final String affectedRegions;
  final String explanation;
  final DateTime createdAt;

  Scan({
    required this.id,
    required this.farmID,
    required this.plantName,
    required this.cropType,
    required this.healthStatus,
    required this.healthPercentage,
    required this.diseaseName,
    required this.severityLevel,
    required this.confidenceScore,
    required this.imageURL,
    required this.treatmentRecommendations,
    required this.fertilizerSuggestions,
    required this.irrigationSuggestions,
    required this.affectedRegions,
    required this.explanation,
    required this.createdAt,
  });

  factory Scan.fromJson(Map<String, dynamic> json) {
    return Scan(
      id: json['id'] ?? '',
      farmID: json['farm_id'] ?? '',
      plantName: json['plant_name'] ?? '',
      cropType: json['crop_type'] ?? '',
      healthStatus: json['health_status'] ?? '',
      healthPercentage: (json['health_percentage'] as num?)?.toDouble() ?? 0.0,
      diseaseName: json['disease_name'] ?? '',
      severityLevel: json['severity_level'] ?? '',
      confidenceScore: (json['confidence_score'] as num?)?.toDouble() ?? 0.0,
      imageURL: json['image_url'] ?? '',
      treatmentRecommendations: json['treatment_recommendations'] ?? '',
      fertilizerSuggestions: json['fertilizer_suggestions'] ?? '',
      irrigationSuggestions: json['irrigation_suggestions'] ?? '',
      affectedRegions: json['affected_regions'] ?? '[]',
      explanation: json['explanation'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }
}

class SatelliteRecord {
  final String id;
  final String farmID;
  final DateTime recordDate;
  final double ndviScore;
  final double eviScore;
  final String vegetationHealth;
  final double moistureLevel;
  final String reportURL;
  final DateTime createdAt;

  SatelliteRecord({
    required this.id,
    required this.farmID,
    required this.recordDate,
    required this.ndviScore,
    required this.eviScore,
    required this.vegetationHealth,
    required this.moistureLevel,
    required this.reportURL,
    required this.createdAt,
  });

  factory SatelliteRecord.fromJson(Map<String, dynamic> json) {
    return SatelliteRecord(
      id: json['id'] ?? '',
      farmID: json['farm_id'] ?? '',
      recordDate: json['record_date'] != null ? DateTime.parse(json['record_date']) : DateTime.now(),
      ndviScore: (json['ndvi_score'] as num?)?.toDouble() ?? 0.0,
      eviScore: (json['evi_score'] as num?)?.toDouble() ?? 0.0,
      vegetationHealth: json['vegetation_health'] ?? '',
      moistureLevel: (json['moisture_level'] as num?)?.toDouble() ?? 0.0,
      reportURL: json['report_url'] ?? '',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }
}

class NotificationModel {
  final String id;
  final String userID;
  final String type;
  final String message;
  bool read;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userID,
    required this.type,
    required this.message,
    required this.read,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] ?? '',
      userID: json['user_id'] ?? '',
      type: json['type'] ?? '',
      message: json['message'] ?? '',
      read: json['read'] ?? false,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }
}

class DashboardSummary {
  final double farmHealthScore;
  final List<NotificationModel> diseaseAlerts;
  final double cropGrowthProgress;
  final List<String> weatherRecommendations;
  final List<Scan> historicalScans;
  final SatelliteRecord? recentSatelliteRecord;

  DashboardSummary({
    required this.farmHealthScore,
    required this.diseaseAlerts,
    required this.cropGrowthProgress,
    required this.weatherRecommendations,
    required this.historicalScans,
    this.recentSatelliteRecord,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    var alertsList = (json['disease_alerts'] as List?)
            ?.map((x) => NotificationModel.fromJson(x))
            .toList() ??
        [];
    var scansList = (json['historical_scans'] as List?)
            ?.map((x) => Scan.fromJson(x))
            .toList() ??
        [];

    return DashboardSummary(
      farmHealthScore: (json['farm_health_score'] as num?)?.toDouble() ?? 100.0,
      diseaseAlerts: alertsList,
      cropGrowthProgress: (json['crop_growth_progress'] as num?)?.toDouble() ?? 0.0,
      weatherRecommendations: List<String>.from(json['weather_recommendations'] ?? []),
      historicalScans: scansList,
      recentSatelliteRecord: json['recent_satellite_record'] != null
          ? SatelliteRecord.fromJson(json['recent_satellite_record'])
          : null,
    );
  }
}

// ==========================================
// REPOSITORIES
// ==========================================

class FarmRepository {
  final ApiClient _api;
  FarmRepository(this._api);

  final List<Farm> _mockFarms = [
    Farm(
      id: "farm-wheat-id",
      userId: "default-user-id",
      name: "Golden Wheat Fields",
      latitude: 37.7749,
      longitude: -122.4194,
      area: 12.5,
      cropType: "Wheat",
      season: "Rabi",
      boundaries: '[{"lat":37.7749,"lng":-122.4194},{"lat":37.7759,"lng":-122.4194},{"lat":37.7759,"lng":-122.4184},{"lat":37.7749,"lng":-122.4184}]',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
    ),
    Farm(
      id: "farm-tomato-id",
      userId: "default-user-id",
      name: "Valley Tomato Greenhouse",
      latitude: 37.7858,
      longitude: -122.4008,
      area: 4.2,
      cropType: "Tomato",
      season: "Kharif",
      boundaries: '[{"lat":37.7858,"lng":-122.4008},{"lat":37.7868,"lng":-122.4008},{"lat":37.7868,"lng":-122.3998},{"lat":37.7858,"lng":-122.3998}]',
      createdAt: DateTime.now().subtract(const Duration(days: 45)),
    ),
  ];

  Future<List<Farm>> getFarms() async {
    try {
      final res = await _api.dio.get('/farms');
      return (res.data as List).map((x) => Farm.fromJson(x)).toList();
    } catch (e) {
      return _mockFarms;
    }
  }

  Future<Farm> createFarm(String name, double lat, double lng, double area, String crop, String season, String bounds) async {
    final payload = {
      'name': name,
      'latitude': lat,
      'longitude': lng,
      'area': area,
      'crop_type': crop,
      'season': season,
      'boundaries': bounds,
    };
    try {
      final res = await _api.dio.post('/farms', data: payload);
      return Farm.fromJson(res.data);
    } catch (e) {
      final newF = Farm(
        id: 'farm-mock-${DateTime.now().millisecondsSinceEpoch}',
        userId: 'default-user-id',
        name: name,
        latitude: lat,
        longitude: lng,
        area: area,
        cropType: crop,
        season: season,
        boundaries: bounds,
        createdAt: DateTime.now(),
      );
      _mockFarms.insert(0, newF);
      return newF;
    }
  }

  Future<void> deleteFarm(String id) async {
    try {
      await _api.dio.delete('/farms/$id');
    } catch (_) {}
    _mockFarms.removeWhere((f) => f.id == id);
  }
}

class ScanRepository {
  final ApiClient _api;
  ScanRepository(this._api);

  final List<Scan> _mockScans = [
    Scan(
      id: "scan-1",
      farmID: "farm-tomato-id",
      plantName: "Tomato Plant",
      cropType: "Tomato",
      healthStatus: "Unhealthy",
      healthPercentage: 45.0,
      diseaseName: "Tomato Late Blight",
      severityLevel: "High",
      confidenceScore: 0.92,
      imageURL: "https://images.unsplash.com/photo-1592417817098-8f3d6eb19675?auto=format&fit=crop&q=80&w=400",
      treatmentRecommendations: "Apply copper-based fungicides immediately. Remove and destroy infected leaves.",
      fertilizerSuggestions: "Avoid high nitrogen fertilizers as they promote lush foliage which favors disease.",
      irrigationSuggestions: "Use drip irrigation instead of overhead sprinklers to keep foliage dry.",
      affectedRegions: '[{"x": 120, "y": 80, "w": 150, "h": 200}]',
      explanation: "Late Blight is caused by the oomycete Phytophthora infestans. It leads to rapid defoliation and fruit rot.",
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    Scan(
      id: "scan-2",
      farmID: "farm-wheat-id",
      plantName: "Wheat Plant",
      cropType: "Wheat",
      healthStatus: "Healthy",
      healthPercentage: 95.0,
      diseaseName: "None",
      severityLevel: "None",
      confidenceScore: 0.98,
      imageURL: "https://images.unsplash.com/photo-1574323347407-f5e1ad6d020b?auto=format&fit=crop&q=80&w=400",
      treatmentRecommendations: "No treatment necessary. Maintain standard monitoring schedules.",
      fertilizerSuggestions: "Apply recommended nitrogen dosage (NPK 120:60:40) in splits.",
      irrigationSuggestions: "Irrigate at critical growth stages: Crown Root Initiation and Flowering.",
      affectedRegions: '[]',
      explanation: "The plant shows optimal chlorophyll concentration and healthy cellular leaf structure.",
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
    )
  ];

  Future<List<Scan>> getScans(String farmID) async {
    try {
      final res = await _api.dio.get('/farms/$farmID/scans');
      return (res.data as List).map((x) => Scan.fromJson(x)).toList();
    } catch (_) {
      return _mockScans.where((s) => s.farmID == farmID).toList();
    }
  }

  Future<Scan> uploadScan(String farmID, String cropType, File image) async {
    final formData = FormData.fromMap({
      'farm_id': farmID,
      'crop_type': cropType,
      'image': await MultipartFile.fromFile(image.path, filename: 'scan.jpg'),
    });
    final res = await _api.dio.post('/scans', data: formData);
    final scanResult = Scan.fromJson(res.data);
    _mockScans.insert(0, scanResult);
    return scanResult;
  }
}

class SatelliteRepository {
  final ApiClient _api;
  SatelliteRepository(this._api);

  final Map<String, List<SatelliteRecord>> _mockSatelliteMap = {};

  List<SatelliteRecord> _generateMockRecords(String farmID) {
    if (_mockSatelliteMap.containsKey(farmID)) {
      return _mockSatelliteMap[farmID]!;
    }
    List<SatelliteRecord> records = [];
    final now = DateTime.now();
    for (int i = 5; i >= 0; i--) {
      final date = now.subtract(Duration(days: i * 10));
      final ndvi = 0.45 + (5 - i) * 0.06;
      final evi = 0.35 + (5 - i) * 0.05;
      records.add(SatelliteRecord(
        id: 'sat-rec-$farmID-$i',
        farmID: farmID,
        recordDate: date,
        ndviScore: ndvi,
        eviScore: evi,
        vegetationHealth: ndvi > 0.7 ? "Excellent" : "Good",
        moistureLevel: 72.0 - i * 3,
        reportURL: '#',
        createdAt: date,
      ));
    }
    _mockSatelliteMap[farmID] = records;
    return records;
  }

  Future<List<SatelliteRecord>> getSatelliteRecords(String farmID) async {
    try {
      final res = await _api.dio.get('/farms/$farmID/satellite');
      return (res.data as List).map((x) => SatelliteRecord.fromJson(x)).toList();
    } catch (_) {
      return _generateMockRecords(farmID);
    }
  }
}

class NotificationRepository {
  final ApiClient _api;
  NotificationRepository(this._api);

  final List<NotificationModel> _mockNotifs = [
    NotificationModel(
      id: "notif-1",
      userID: "default-user-id",
      type: "disease",
      message: "WARNING: High severity Tomato Late Blight detected in Valley Tomato Greenhouse!",
      read: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    NotificationModel(
      id: "notif-2",
      userID: "default-user-id",
      type: "weather",
      message: "ALERT: Heavy storm forecast in 2 days. Secure greenhouses and check drainage channels.",
      read: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
    NotificationModel(
      id: "notif-3",
      userID: "default-user-id",
      type: "irrigation",
      message: "REMINDER: Soil moisture level in Golden Wheat Fields is dropping. Irrigation advised.",
      read: true,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    )
  ];

  Future<List<NotificationModel>> getNotifications() async {
    try {
      final res = await _api.dio.get('/notifications');
      return (res.data as List).map((x) => NotificationModel.fromJson(x)).toList();
    } catch (_) {
      return _mockNotifs;
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _api.dio.post('/notifications/$id/read');
    } catch (_) {}
    for (var n in _mockNotifs) {
      if (n.id == id) {
        n.read = true;
      }
    }
  }
}

class DashboardRepository {
  final ApiClient _api;
  final FarmRepository _farmRepo;
  final NotificationRepository _notifRepo;
  final ScanRepository _scanRepo;

  DashboardRepository(this._api, this._farmRepo, this._notifRepo, this._scanRepo);

  Future<DashboardSummary> getDashboardSummary() async {
    try {
      final res = await _api.dio.get('/dashboard');
      return DashboardSummary.fromJson(res.data);
    } catch (_) {
      // Assemble local mock dashboard summary
      final farms = await _farmRepo.getFarms();
      final alerts = (await _notifRepo.getNotifications())
          .where((n) => !n.read && n.type == 'disease')
          .toList();
      
      List<Scan> allScans = [];
      if (farms.isNotEmpty) {
        allScans = await _scanRepo.getScans(farms[0].id);
      }

      return DashboardSummary(
        farmHealthScore: 82.5,
        diseaseAlerts: alerts,
        cropGrowthProgress: 72.4,
        weatherRecommendations: [
          "Monsoon season: Ensure proper farm gutter drainage to avoid root rot.",
          "Slightly cooler conditions: Check wheat fields for powdery mildew spots."
        ],
        historicalScans: allScans,
      );
    }
  }
}

// ==========================================
// RIVERPOD PROVIDERS
// ==========================================

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final farmRepositoryProvider = Provider<FarmRepository>((ref) {
  return FarmRepository(ref.watch(apiClientProvider));
});

final scanRepositoryProvider = Provider<ScanRepository>((ref) {
  return ScanRepository(ref.watch(apiClientProvider));
});

final satelliteRepositoryProvider = Provider<SatelliteRepository>((ref) {
  return SatelliteRepository(ref.watch(apiClientProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(apiClientProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  final farm = ref.watch(farmRepositoryProvider);
  final notif = ref.watch(notificationRepositoryProvider);
  final scan = ref.watch(scanRepositoryProvider);
  return DashboardRepository(api, farm, notif, scan);
});

// Auto-refreshing future providers
final farmsFutureProvider = FutureProvider.autoDispose<List<Farm>>((ref) async {
  return ref.watch(farmRepositoryProvider).getFarms();
});

final notificationsFutureProvider = FutureProvider.autoDispose<List<NotificationModel>>((ref) async {
  return ref.watch(notificationRepositoryProvider).getNotifications();
});

final dashboardFutureProvider = FutureProvider.autoDispose<DashboardSummary>((ref) async {
  return ref.watch(dashboardRepositoryProvider).getDashboardSummary();
});

final farmSatelliteFutureProvider = FutureProvider.family.autoDispose<List<SatelliteRecord>, String>((ref, farmID) async {
  return ref.watch(satelliteRepositoryProvider).getSatelliteRecords(farmID);
});

final farmScansFutureProvider = FutureProvider.family.autoDispose<List<Scan>, String>((ref, farmID) async {
  return ref.watch(scanRepositoryProvider).getScans(farmID);
});
