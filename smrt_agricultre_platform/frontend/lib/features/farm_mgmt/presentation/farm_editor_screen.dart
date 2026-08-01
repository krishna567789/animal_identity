import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/providers.dart';
import '../../../core/theme/theme.dart';
import 'dart:convert';

class FarmEditorScreen extends ConsumerStatefulWidget {
  const FarmEditorScreen({super.key});

  @override
  ConsumerState<FarmEditorScreen> createState() => _FarmEditorScreenState();
}

class _FarmEditorScreenState extends ConsumerState<FarmEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();

  String _selectedCrop = 'Wheat';
  String _selectedSeason = 'Rabi';
  
  // Boundary plotting coordinate simulation points
  final List<Offset> _drawnPoints = [];
  bool _isDrawing = true;

  final List<String> _crops = ['Wheat', 'Tomato', 'Potato', 'Corn', 'Rice'];
  final List<String> _seasons = ['Rabi', 'Kharif', 'Summer'];

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  void _clearDrawing() {
    setState(() {
      _drawnPoints.clear();
    });
  }

  void _addPoint(Offset localPosition) {
    if (!_isDrawing) return;
    setState(() {
      _drawnPoints.add(localPosition);
    });
  }

  Future<void> _submitFarm() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_drawnPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please tap at least 3 points to complete your farm boundary.')),
      );
      return;
    }

    final double area = double.tryParse(_areaController.text) ?? 5.0;
    
    // Simulate latitude and longitude coordinates
    const double centerLat = 37.7749;
    const double centerLng = -122.4194;

    // Convert screen offsets to mock lat/lng coordinates
    final List<Map<String, double>> boundsList = _drawnPoints.map((offset) {
      return {
        'lat': centerLat + (offset.dy - 150) * 0.00001,
        'lng': centerLng + (offset.dx - 150) * 0.00001,
      };
    }).toList();

    final boundsJson = jsonEncode(boundsList);

    setState(() {
      _isDrawing = false;
    });

    // Save via Riverpod repository
    final repo = ref.read(farmRepositoryProvider);
    await repo.createFarm(
      _nameController.text,
      centerLat,
      centerLng,
      area,
      _selectedCrop,
      _selectedSeason,
      boundsJson,
    );

    // Refresh farms provider and navigate back
    ref.refresh(farmsFutureProvider);
    ref.refresh(dashboardFutureProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully registered ${_nameController.text}!'),
          backgroundColor: AppTheme.healthyGreen,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Farm Plot'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Step 1: Text inputs
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Farm Name',
                          hintText: 'e.g. River Side Fields',
                          prefixIcon: Icon(Icons.business),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a name for the farm';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedCrop,
                              decoration: const InputDecoration(labelText: 'Crop Type'),
                              items: _crops.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedCrop = val);
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedSeason,
                              decoration: const InputDecoration(labelText: 'Season'),
                              items: _seasons.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedSeason = val);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _areaController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Estimated Area (Hectares)',
                          prefixIcon: Icon(Icons.square_foot),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Enter farm area';
                          }
                          if (double.tryParse(value) == null) {
                            return 'Enter a valid decimal number';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Step 2: Boundary mapping grid canvas
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Draw Farm Boundaries', style: theme.textTheme.titleMedium),
                  Row(
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.clear, size: 16),
                        label: const Text('Clear', style: TextStyle(fontSize: 12)),
                        onPressed: _clearDrawing,
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.auto_awesome, size: 16),
                        label: const Text('Auto-Draw', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          setState(() {
                            _drawnPoints.clear();
                            _drawnPoints.addAll([
                              const Offset(50, 50),
                              const Offset(250, 50),
                              const Offset(200, 250),
                              const Offset(80, 200),
                            ]);
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              
              // Interactive plotting canvas
              GestureDetector(
                onTapDown: (details) => _addPoint(details.localPosition),
                child: Container(
                  height: 300,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
                  ),
                  child: Stack(
                    children: [
                      // Satellite backdrop grid mock lines
                      Opacity(
                        opacity: 0.15,
                        child: GridPaper(
                          color: theme.colorScheme.primary,
                          interval: 30,
                          divisions: 1,
                          subdivisions: 1,
                        ),
                      ),
                      const Positioned(
                        top: 10,
                        left: 10,
                        child: Row(
                          children: [
                            Icon(Icons.satellite, size: 12, color: Colors.green),
                            SizedBox(width: 4),
                            Text('Sentinel-2 GPS Overlay Mode', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                      ),
                      if (_drawnPoints.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 40.0),
                            child: Text(
                              'Tap inside this grid box to define boundary points of your agricultural field.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ),
                        ),
                      // Custom canvas painter for polygon lines
                      Positioned.fill(
                        child: CustomPaint(
                          painter: PolygonPainter(_drawnPoints, isDark),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Make sure points form a closed shape bounding your crop field.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 32),

              // Submission Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _submitFarm,
                  icon: const Icon(Icons.cloud_upload_outlined, color: Colors.white),
                  label: const Text('Register Farm & Activate AI', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// Custom Painter to render boundary dots and polygon lines
class PolygonPainter extends CustomPainter {
  final List<Offset> points;
  final bool isDark;

  PolygonPainter(this.points, this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final paintLine = Paint()
      ..color = AppTheme.healthyGreen
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final paintFill = Paint()
      ..color = AppTheme.healthyGreen.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final paintDot = Paint()
      ..color = AppTheme.warningOrange
      ..style = PaintingStyle.fill;

    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    if (points.length >= 3) {
      path.close();
      canvas.drawPath(path, paintFill);
      canvas.drawPath(path, paintLine);
    } else {
      // Just draw the line segment so far
      canvas.drawPath(path, paintLine);
    }

    // Draw the active plotting vertex dots
    for (var point in points) {
      canvas.drawCircle(point, 6.0, paintDot);
      canvas.drawCircle(point, 8.0, Paint()..color = Colors.white.withOpacity(0.5)..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(covariant PolygonPainter oldDelegate) => true;
}
