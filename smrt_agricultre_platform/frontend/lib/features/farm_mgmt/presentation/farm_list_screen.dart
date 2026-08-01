import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/providers.dart';
import '../../../core/theme/theme.dart';
import 'farm_editor_screen.dart';
import '../../dashboard/presentation/navigation_shell.dart';

class FarmListScreen extends ConsumerWidget {
  const FarmListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farmsAsync = ref.watch(farmsFutureProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Farm Registries'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const FarmEditorScreen()),
              );
            },
          ),
        ],
      ),
      body: farmsAsync.when(
        data: (farms) {
          if (farms.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.map_outlined, size: 64, color: Colors.grey.withOpacity(0.5)),
                    const SizedBox(height: 16),
                    Text(
                      'No farms registered yet',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Define your farm plots and boundaries to start monitoring NDVI, EVI, and crop conditions.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const FarmEditorScreen()),
                        );
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text('Add Your First Farm', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.refresh(farmsFutureProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: farms.length,
              itemBuilder: (context, index) {
                return _buildFarmCard(context, ref, farms[index]);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const FarmEditorScreen()),
          );
        },
        backgroundColor: AppTheme.primaryGreen,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFarmCard(BuildContext context, WidgetRef ref, Farm farm) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    IconData cropIcon = Icons.grass;
    if (farm.cropType == 'Tomato') cropIcon = Icons.fiber_manual_record;
    if (farm.cropType == 'Potato') cropIcon = Icons.egg;
    if (farm.cropType == 'Corn') cropIcon = Icons.wb_sunny;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
          child: Icon(cropIcon, color: AppTheme.primaryGreen),
        ),
        title: Text(farm.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${farm.cropType} • ${farm.area} Hectares • ${farm.season} Season', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('GPS Location:', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text('${farm.latitude.toStringAsFixed(4)}, ${farm.longitude.toStringAsFixed(4)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Date Registered:', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(farm.createdAt.toString().split(' ')[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.satellite_alt, size: 16, color: AppTheme.primaryGreen),
                        label: const Text('NDVI Map', style: TextStyle(fontSize: 12, color: AppTheme.primaryGreen)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.primaryGreen),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          // Switch to satellite page index
                          ref.read(selectedTabProvider.notifier).state = 3;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.camera_alt, size: 16, color: AppTheme.soilClay),
                        label: const Text('Scan Leaves', style: TextStyle(fontSize: 12, color: AppTheme.soilClay)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.soilClay),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          // Switch to scanner page index
                          ref.read(selectedTabProvider.notifier).state = 2;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.dangerRed),
                    label: const Text('Remove Registry', style: TextStyle(fontSize: 12, color: AppTheme.dangerRed)),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Farm registry?'),
                          content: Text('Are you sure you want to delete ${farm.name}? Historical scans and satellite indices will be cleared.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: AppTheme.dangerRed))),
                          ],
                        ),
                      );
                      if (confirmed == true) {
                        await ref.read(farmRepositoryProvider).deleteFarm(farm.id);
                        ref.refresh(farmsFutureProvider);
                        ref.refresh(dashboardFutureProvider);
                      }
                    },
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
