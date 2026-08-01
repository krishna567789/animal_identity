import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/providers.dart';
import '../../../core/theme/theme.dart';
import 'navigation_shell.dart';

import '../../AI_detection/presentation/scan_detail_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardFutureProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.grass, color: theme.colorScheme.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SmartAgri AI',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                Text(
                  'Platform Active',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.green),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.refresh(dashboardFutureProvider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: dashboardAsync.when(
        data: (summary) {
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(dashboardFutureProvider),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Health Dial Banner
                  _buildHealthScoreBanner(context, summary.farmHealthScore),
                  const SizedBox(height: 24),

                  // 2. Weather Alert Advice
                  if (summary.weatherRecommendations.isNotEmpty) ...[
                    Text('Weather-Based Tips', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    _buildWeatherAdviceCard(context, summary.weatherRecommendations),
                    const SizedBox(height: 24),
                  ],

                  // 3. Active Disease Alerts
                  if (summary.diseaseAlerts.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Disease Alerts', style: theme.textTheme.titleMedium?.copyWith(color: AppTheme.dangerRed)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerRed.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${summary.diseaseAlerts.length} Active',
                            style: const TextStyle(color: AppTheme.dangerRed, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...summary.diseaseAlerts.map((n) => _buildAlertCard(context, n)).toList(),
                    const SizedBox(height: 24),
                  ],

                  // 4. Crop Growth Progress
                  Text('Overall Crop Growth Progress', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _buildGrowthTracker(context, summary.cropGrowthProgress),
                  const SizedBox(height: 24),

                  // 5. Recent Scans
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Recent AI Crop Scans', style: theme.textTheme.titleMedium),
                      TextButton(
                        onPressed: () {
                          ref.read(selectedTabProvider.notifier).state = 2; // Route to scanning/history tab
                        },
                        child: const Text('New Scan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (summary.historicalScans.isEmpty)
                    _buildEmptyScansCard(context)
                  else
                    ...summary.historicalScans.take(3).map((s) => _buildRecentScanCard(context, s)).toList(),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error loading dashboard: $err')),
      ),
    );
  }

  Widget _buildHealthScoreBanner(BuildContext context, double score) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color dialColor = AppTheme.healthyGreen;
    String status = "Excellent";
    String description = "Your crops show prime chlorophyll density and moisture retention.";

    if (score < 60) {
      dialColor = AppTheme.dangerRed;
      status = "Stressed";
      description = "Critical anomalies detected. Review disease alerts and soil moisture logs.";
    } else if (score < 80) {
      dialColor = AppTheme.warningOrange;
      status = "Moderate";
      description = "Minor crop stress detected. Localized spots require attention.";
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark 
              ? [AppTheme.darkCard, AppTheme.darkCard.withOpacity(0.8)]
              : [Colors.white, Colors.white.withOpacity(0.95)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.grey.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          // Circular Progress Radial Dial
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 90,
                height: 90,
                child: CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 8,
                  backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
                  color: dialColor,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${score.toInt()}%',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text('Health', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Farm Health Score',
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: dialColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? Colors.white60 : Colors.black54,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildWeatherAdviceCard(BuildContext context, List<String> tips) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.soilClay.withOpacity(isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.soilClay.withOpacity(0.2)),
      ),
      child: Column(
        children: tips.map((tip) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.wb_sunny_outlined, color: AppTheme.warningOrange, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tip,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.3,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAlertCard(BuildContext context, NotificationModel notif) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppTheme.dangerRed, width: 0.8),
      ),
      color: AppTheme.dangerRed.withOpacity(0.04),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppTheme.dangerRed,
          child: Icon(Icons.warning_amber, color: Colors.white),
        ),
        title: Text(
          notif.message,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            'Received: ${_formatTime(notif.createdAt)}',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  Widget _buildGrowthTracker(BuildContext context, double progress) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Current Season Progress (Rabi/Wheat)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                Text('${progress.toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress / 100,
                minHeight: 12,
                backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('Sowing (Oct)', style: TextStyle(fontSize: 10, color: Colors.grey)),
                Text('Vegetative', style: TextStyle(fontSize: 10, color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
                Text('Harvest (Apr)', style: TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentScanCard(BuildContext context, Scan scan) {
    final isHealthy = scan.healthStatus == 'Healthy';
    final cardColor = isHealthy ? AppTheme.healthyGreen : AppTheme.dangerRed;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ScanDetailScreen(scan: scan),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: scan.imageURL.startsWith('http')
                    ? Image.network(scan.imageURL, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildFallbackImage())
                    : Image.asset('assets/images/leaf_placeholder.jpg', width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _buildFallbackImage()),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(scan.plantName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: cardColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            scan.healthStatus,
                            style: TextStyle(color: cardColor, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!isHealthy)
                          Expanded(
                            child: Text(
                              scan.diseaseName,
                              style: const TextStyle(fontSize: 12, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackImage() {
    return Container(
      width: 60,
      height: 60,
      color: Colors.green.withOpacity(0.1),
      child: const Icon(Icons.image, color: Colors.green),
    );
  }

  Widget _buildEmptyScansCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Column(
            children: const [
              Icon(Icons.camera_alt_outlined, color: Colors.grey, size: 36),
              SizedBox(height: 10),
              Text('No leaf scans recorded yet.', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
