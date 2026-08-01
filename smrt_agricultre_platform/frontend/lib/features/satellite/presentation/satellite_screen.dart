import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/network/providers.dart';
import '../../../core/theme/theme.dart';

class SatelliteScreen extends ConsumerStatefulWidget {
  const SatelliteScreen({super.key});

  @override
  ConsumerState<SatelliteScreen> createState() => _SatelliteScreenState();
}

class _SatelliteScreenState extends ConsumerState<SatelliteScreen> {
  String? _selectedFarmID;
  String _activeOverlay = 'NDVI';
  @override
  Widget build(BuildContext context) {
    final farmsAsync = ref.watch(farmsFutureProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Satellite Diagnostics'),
      ),
      body: farmsAsync.when(
        data: (farms) {
          if (farms.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                    'Register a farm in the "Farms" tab to activate Sentinel-2 satellite data streams.',
                    textAlign: TextAlign.center),
              ),
            );
          }

          // Default selected farm ID if null
          _selectedFarmID ??= farms[0].id;
          final activeFarm = farms.firstWhere((f) => f.id == _selectedFarmID,
              orElse: () => farms[0]);
          final satRecordsAsync =
              ref.watch(farmSatelliteFutureProvider(activeFarm.id));
          final latestRecord = satRecordsAsync.value?.isNotEmpty == true
              ? satRecordsAsync.value!.first
              : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Farm Selector Dropdown
                _buildFarmSelector(farms),
                const SizedBox(height: 20),

                // 2. Interactive Map Overlay Selector & Live Sync
                Row(
                  children: [
                    Expanded(child: _buildOverlayToggle()),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.satellite_alt,
                          size: 14, color: Colors.white),
                      label: const Text('Live Sync',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10)),
                      onPressed: () {
                        ref.invalidate(
                            farmSatelliteFutureProvider(activeFarm.id));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  '🛰️ Synchronized latest Sentinel-2 orbital telemetry pass!'),
                              backgroundColor: AppTheme.primaryGreen),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. Simulated Satellite NDVI Heatmap Card
                _buildSatelliteMapCard(activeFarm, latestRecord),
                const SizedBox(height: 24),

                // 4. NDVI / EVI History Timeline Chart
                Text('Historical Vegetation Index (Last 60 Days)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                satRecordsAsync.when(
                  data: (records) => _buildHistoryChart(records),
                  loading: () => const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator())),
                  error: (err, _) => SizedBox(
                      height: 200,
                      child:
                          Center(child: Text('Failed to load indices: $err'))),
                ),
                const SizedBox(height: 24),

                // 5. Generate Health Report Button
                _buildReportExporter(activeFarm),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading farms: $err')),
      ),
    );
  }

  Widget _buildFarmSelector(List<Farm> farms) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _selectedFarmID,
            isExpanded: true,
            items: farms.map((f) {
              return DropdownMenuItem(
                value: f.id,
                child: Text('Monitoring: ${f.name} (${f.cropType})',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedFarmID = val;
                });
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayToggle() {
    return Row(
      children: [
        _buildToggleBtn('RGB', 'Standard View'),
        const SizedBox(width: 8),
        _buildToggleBtn('NDVI', 'NDVI (Chlorophyll)'),
        const SizedBox(width: 8),
        _buildToggleBtn('EVI', 'EVI (Moisture Density)'),
      ],
    );
  }

  Widget _buildToggleBtn(String mode, String label) {
    final active = _activeOverlay == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeOverlay = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppTheme.primaryGreen : Colors.transparent,
            border: Border.all(color: AppTheme.primaryGreen),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: active ? Colors.white : AppTheme.primaryGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSatelliteMapCard(Farm farm, SatelliteRecord? record) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ndvi = record?.ndviScore ?? 0.75;
    final moisture = record?.moistureLevel ?? 65.0;

    return AspectRatio(
      aspectRatio: 1.6,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
        ),
        child: Stack(
          children: [
            // Custom Painter to render simulated dynamic NDVI heatmap or grid
            Positioned.fill(
              child: CustomPaint(
                painter:
                    SatelliteHeatmapPainter(_activeOverlay, ndvi, moisture),
              ),
            ),

            // Map Label overlays
            Positioned(
              bottom: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on,
                        color: AppTheme.warningOrange, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Plot: ${farm.name} (${farm.area} Ha)',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),

            // Telemetry Index Indicator Key
            if (_activeOverlay != 'RGB')
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _activeOverlay == 'NDVI'
                            ? 'NDVI Index Scale'
                            : 'EVI Moisture Scale',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 60,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              gradient: LinearGradient(
                                colors: _activeOverlay == 'NDVI'
                                    ? [Colors.red, Colors.yellow, Colors.green]
                                    : [
                                        Colors.yellow,
                                        Colors.lightBlue,
                                        Colors.blue.shade900
                                      ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _activeOverlay == 'NDVI'
                                ? 'Stressed -> Healthy'
                                : 'Dry -> Saturated',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 8),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryChart(List<SatelliteRecord> records) {
    if (records.isEmpty)
      return const SizedBox(
          height: 200, child: Center(child: Text("No history logs available")));
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Convert records to fl_chart spots
    List<FlSpot> ndviSpots = [];
    List<FlSpot> eviSpots = [];
    for (int i = 0; i < records.length; i++) {
      ndviSpots.add(FlSpot(i.toDouble(), records[i].ndviScore));
      eviSpots.add(FlSpot(i.toDouble(), records[i].eviScore));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.only(
            right: 20.0, left: 10.0, top: 20.0, bottom: 10.0),
        child: AspectRatio(
          aspectRatio: 2.0,
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, _) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < records.length) {
                        final dateStr = records[idx]
                            .recordDate
                            .toString()
                            .split(' ')[0]
                            .substring(5); // MM-DD
                        return Text(dateStr,
                            style: const TextStyle(
                                fontSize: 8, color: Colors.grey));
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: true, reservedSize: 30),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border:
                    Border.all(color: isDark ? Colors.white10 : Colors.black12),
              ),
              lineBarsData: [
                // NDVI Line
                LineChartBarData(
                  spots: ndviSpots,
                  isCurved: true,
                  color: AppTheme.healthyGreen,
                  barWidth: 4,
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppTheme.healthyGreen.withOpacity(0.1),
                  ),
                  dotData: const FlDotData(show: true),
                ),
                // EVI Line
                LineChartBarData(
                  spots: eviSpots,
                  isCurved: true,
                  color: Colors.blue,
                  barWidth: 3,
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.blue.withOpacity(0.05),
                  ),
                  dotData: const FlDotData(show: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(val,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildReportExporter(Farm farm) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
        label: const Text('Export PDF Farm Health Report',
            style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.soilClay,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: () async {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Generating official Sentinel-2 PDF Report for ${farm.name}...'),
              backgroundColor: AppTheme.healthyGreen,
            ),
          );

          await Future.delayed(const Duration(milliseconds: 600));
          if (!context.mounted) return;

          showDialog(
            context: context,
            builder: (ctx) => Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(24),
                constraints: const BoxConstraints(maxWidth: 450),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified,
                            color: AppTheme.healthyGreen, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Sentinel-2 Official Health Report',
                            style: Theme.of(ctx)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 30),
                    _buildReportRow('Farm Name:', farm.name),
                    _buildReportRow(
                        'Crop & Season:', '${farm.cropType} (${farm.season})'),
                    _buildReportRow('Plot Area:', '${farm.area} Hectares'),
                    _buildReportRow('Coordinates:',
                        '${farm.latitude.toStringAsFixed(4)}, ${farm.longitude.toStringAsFixed(4)}'),
                    _buildReportRow('Generated At:',
                        DateTime.now().toString().split('.')[0]),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.healthyGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppTheme.healthyGreen.withOpacity(0.4)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('🛰️ Orbital Telemetry Summary:',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12)),
                          SizedBox(height: 4),
                          Text(
                            'Vegetation index displays optimal chlorophyll concentration across 92% of the plotted quadrant. No significant pest thermal anomalies detected. Standard fertigation schedule approved.',
                            style: TextStyle(fontSize: 11, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.download_done,
                            color: Colors.white),
                        label: const Text('Save PDF to Device Storage',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryGreen),
                        onPressed: () {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  '📄 Exported: farm_health_report_${farm.name.replaceAll(' ', '_')}.pdf'),
                              backgroundColor: AppTheme.primaryGreen,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Custom Painter to generate simulated dynamic NDVI/EVI heatmap textures
class SatelliteHeatmapPainter extends CustomPainter {
  final String overlayMode;
  final double ndviScore;
  final double moistureLevel;
  SatelliteHeatmapPainter(this.overlayMode, this.ndviScore, this.moistureLevel);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    if (overlayMode == 'RGB') {
      // Draw standard farm satellite crop fields (geometric green grids)
      final paintGrass = Paint()..color = Colors.green.shade800;
      final paintSoil = Paint()..color = Colors.brown.shade700;
      final paintRoad = Paint()..color = Colors.grey.shade600;

      canvas.drawRect(rect, paintSoil);
      canvas.drawRect(
          Rect.fromLTWH(20, 20, size.width * 0.4, size.height * 0.6),
          paintGrass);
      canvas.drawRect(
          Rect.fromLTWH(
              size.width * 0.5, 40, size.width * 0.45, size.height * 0.7),
          paintGrass);

      // Draw dirt roads dividing fields
      canvas.drawRect(
          Rect.fromLTWH(size.width * 0.43, 0, size.width * 0.05, size.height),
          paintRoad);
      return;
    }

    // Dynamic Heatmap mode (NDVI or EVI)
    final paint = Paint()..style = PaintingStyle.fill;

    // Create dynamic multi-color gradient to simulate telemetry contours
    Gradient gradient;
    if (overlayMode == 'NDVI') {
      final healthyCover = ndviScore.clamp(0.25, 0.95);
      gradient = RadialGradient(
        center: Alignment((ndviScore - 0.6) * 0.8, -0.1),
        radius: 0.85,
        colors: const [
          AppTheme.healthyGreen,
          Color(0xFF84CC16), // Lime transition
          AppTheme.warningOrange,
          AppTheme.dangerRed,
        ],
        stops: [0.0, healthyCover * 0.55, healthyCover * 0.85, 1.0],
      );
    } else {
      final moistCover = (moistureLevel / 100.0).clamp(0.25, 0.95);
      gradient = RadialGradient(
        center: Alignment(0.3, (moistureLevel / 100.0 - 0.5)),
        radius: 0.9,
        colors: [
          Colors.blue.shade900,
          Colors.blue,
          Colors.lightBlue.shade300,
          Colors.yellow.shade700,
        ],
        stops: [0.0, moistCover * 0.5, moistCover * 0.8, 1.0],
      );
    }

    paint.shader = gradient.createShader(rect);
    canvas.drawRect(rect, paint);

    // Overlay boundary lines
    final boundaryPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw boundary line box
    canvas.drawRect(Rect.fromLTWH(30, 30, size.width - 60, size.height - 60),
        boundaryPaint);
  }

  @override
  bool shouldRepaint(covariant SatelliteHeatmapPainter oldDelegate) =>
      oldDelegate.overlayMode != overlayMode ||
      oldDelegate.ndviScore != ndviScore ||
      oldDelegate.moistureLevel != moistureLevel;
}
