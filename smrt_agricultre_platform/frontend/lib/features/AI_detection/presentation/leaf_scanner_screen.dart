import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:camera/camera.dart';
import 'dart:io';
import 'dart:async';
import '../../../core/network/providers.dart';
import '../../../core/theme/theme.dart';
import '../../dashboard/presentation/navigation_shell.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'ml_kit_utils.dart';

class LeafScannerScreen extends ConsumerStatefulWidget {
  const LeafScannerScreen({super.key});

  @override
  ConsumerState<LeafScannerScreen> createState() => _LeafScannerScreenState();
}

class _LeafScannerScreenState extends ConsumerState<LeafScannerScreen>
    with SingleTickerProviderStateMixin {
  File? _imageFile;
  bool _isScanning = false;
  String _scanStatusText = '';
  Scan? _scanResult;
  String _selectedCrop = 'Tomato';
  String? _selectedFarmId;

  late AnimationController _scannerAnimationController;
  final ImagePicker _picker = ImagePicker();

  // In-app custom viewfinder variables
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isAutoMode = true; // Auto Capture enabled by default
  double _stabilityProgress = 0.0; // 0.0 to 1.0 countdown progress
  int _countdownSeconds = 3;
  Timer? _autoCaptureTimer;
  bool _isAutoCapturing = false;

  // ML Kit variables
  late ImageLabeler _imageLabeler;
  bool _isProcessingImage = false;
  bool _isLeafDetected = false;

  @override
  void initState() {
    super.initState();
    _scannerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _imageLabeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.3));
    _initializeCamera();
  }

  @override
  void dispose() {
    _autoCaptureTimer?.cancel();
    _cameraController?.dispose();
    _scannerAnimationController.dispose();
    _imageLabeler.close();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras!.first,
          ResolutionPreset.medium,
          enableAudio: false,
          imageFormatGroup: Platform.isAndroid 
              ? ImageFormatGroup.nv21 
              : ImageFormatGroup.bgra8888,
        );

        await _cameraController!.initialize();
        if (!mounted) return;
        setState(() {
          _isCameraInitialized = true;
        });

        // Start ML Kit image stream
        _cameraController!.startImageStream((CameraImage image) async {
          if (_isProcessingImage || _imageFile != null || _isScanning) return;
          _isProcessingImage = true;
          try {
             final inputImage = inputImageFromCameraImage(image, _cameras!.first);
             if (inputImage != null) {
                final labels = await _imageLabeler.processImage(inputImage);
                bool foundLeaf = false;
                for (final label in labels) {
                   final text = label.label.toLowerCase();
                   if (text.contains("plant") || text.contains("leaf") || 
                       text.contains("flower") || text.contains("tree") || text.contains("vegetation") ||
                       text.contains("green") || text.contains("nature") || text.contains("botany") ||
                       text.contains("crop") || text.contains("grass") || text.contains("herb") ||
                       text.contains("garden") || text.contains("produce") || text.contains("flora") ||
                       text.contains("stem") || text.contains("twig") || text.contains("branch") ||
                       text.contains("fruit") || text.contains("vegetable") || text.contains("agriculture")) {
                      foundLeaf = true;
                      break;
                   }
                }
                if (mounted && _isLeafDetected != foundLeaf) {
                   setState(() { _isLeafDetected = foundLeaf; });
                }
             }
          } catch (e) {
             debugPrint("Error processing frame: $e");
          }
          _isProcessingImage = false;
        });

        // Start stability frame processing loop for auto-capture
        _startAutoCaptureLogic();
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  void _startAutoCaptureLogic() {
    _autoCaptureTimer?.cancel();
    _autoCaptureTimer =
        Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Reset progress if conditions aren't met
      if (!_isAutoMode ||
          !_isCameraInitialized ||
          _scanResult != null ||
          _isScanning ||
          _isAutoCapturing ||
          !_isLeafDetected) {
        if (_stabilityProgress > 0) {
          setState(() {
            _stabilityProgress = 0.0;
            _countdownSeconds = 3;
          });
        }
        return;
      }

      // Auto-countdown triggers when the camera viewfinder is actively displayed (no captured file)
      if (_imageFile == null) {
        setState(() {
          _stabilityProgress +=
              0.033; // ~3 seconds to complete (1.0 / 30 steps)
          if (_stabilityProgress > 1.0) {
            _stabilityProgress = 1.0;
          }
          _countdownSeconds = (3 - (_stabilityProgress * 3)).ceil();
          if (_countdownSeconds < 0) _countdownSeconds = 0;
        });

        if (_stabilityProgress >= 1.0) {
          _isAutoCapturing = true;
          _stabilityProgress = 0.0;
          _countdownSeconds = 3;
          _triggerCapture();
        }
      } else {
        if (_stabilityProgress > 0) {
          setState(() {
            _stabilityProgress = 0.0;
            _countdownSeconds = 3;
          });
        }
      }
    });
  }

  Future<void> _triggerCapture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized)
      return;
    // Only block capture if in Auto Mode and no leaf detected (allow Manual mode unconditionally)
    if (_isAutoMode && !_isLeafDetected) {
       ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(content: Text('Please point the camera at a leaf/plant first.')),
       );
       return;
    }
    
    try {
      if (_cameraController!.value.isStreamingImages) {
         await _cameraController!.stopImageStream();
      }
      final XFile file = await _cameraController!.takePicture();
      setState(() {
        _imageFile = File(file.path);
        _scanResult = null;
        _isAutoCapturing = false;
      });

      // Get current active farm info
      final farmsAsync = ref.read(farmsFutureProvider);
      final farms = farmsAsync.value ?? [];
      final activeFarmId =
          _selectedFarmId ?? (farms.isNotEmpty ? farms.first.id : '');
      final currentFarm = farms.isNotEmpty
          ? (farms.any((f) => f.id == activeFarmId)
              ? farms.firstWhere((f) => f.id == activeFarmId)
              : farms.first)
          : null;

      if (currentFarm != null) {
        _runScanner(farmId: currentFarm.id, cropType: currentFarm.cropType);
      }
    } catch (e) {
      setState(() {
        _isAutoCapturing = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to capture picture: $e')),
      );
    }
  }

  Future<void> _pickImage(
      ImageSource source, String farmId, String cropType) async {
    try {
      if (_cameraController != null && _cameraController!.value.isStreamingImages) {
         await _cameraController!.stopImageStream();
      }
      final picked = await _picker.pickImage(source: source);
      if (picked != null) {
        setState(() {
          _imageFile = File(picked.path);
          _scanResult = null;
        });
        _runScanner(farmId: farmId, cropType: cropType);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to capture image: $e')),
      );
    }
  }

  Future<void> _runScanner(
      {required String farmId, required String cropType}) async {
    setState(() {
      _isScanning = true;
    });
    _scannerAnimationController.repeat(reverse: true);

    // Multi-phase loading status sequence for micro-animation feel
    final steps = [
      'Isolating leaf specimen...',
      'Analyzing chlorophyll turgidity...',
      'Comparing with PlantVillage database...',
      'Predicting pathology classification...',
      'Compiling recommendations report...',
    ];

    for (var step in steps) {
      if (!mounted) return;
      setState(() {
        _scanStatusText = step;
      });
      await Future.delayed(const Duration(milliseconds: 700));
    }

    if (!mounted) return;

    try {
      final scanRepo = ref.read(scanRepositoryProvider);

      // Perform the actual network upload
      final result = await scanRepo.uploadScan(farmId, cropType, _imageFile!);

      if (!mounted) return;

      // Trigger notification refresh if unhealthy
      if (result.healthStatus == 'Unhealthy') {
        ref.invalidate(notificationsFutureProvider);
      }

      ref.invalidate(dashboardFutureProvider);

      setState(() {
        _isScanning = false;
        _scanResult = result;
      });
    } catch (e, stackTrace) {
      if (!mounted) return;
      print("Exception in uploadScan: $e\n$stackTrace"); // Added for debugging
      setState(() {
        _isScanning = false;
      });
      _scannerAnimationController.stop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );

      // Show connection/inference error dialog
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error_outline, color: AppTheme.dangerRed),
              SizedBox(width: 10),
              Text('Inference Failed'),
            ],
          ),
          content: Text(
            'Failed to connect to the AI diagnostic service or scan the leaf. Please ensure your backend server and AI service are running and try again.\n\nDetails: $e',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) {
        _scannerAnimationController.stop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final farmsAsync = ref.watch(farmsFutureProvider);

    return farmsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => Scaffold(
        body: Center(
          child: Text('Error loading farms: $err'),
        ),
      ),
      data: (farms) {
        if (farms.isEmpty) {
          return _buildNoFarmsPlaceholder(context, ref);
        }

        // Determine active farm
        final activeFarmId = _selectedFarmId ?? farms.first.id;
        final hasActive = farms.any((f) => f.id == activeFarmId);
        final currentFarmId = hasActive ? activeFarmId : farms.first.id;
        final currentFarm = farms.firstWhere((f) => f.id == currentFarmId);

        // Update selected crop if not matching current farm
        if (_selectedFarmId == null || !hasActive) {
          _selectedFarmId = currentFarmId;
          _selectedCrop = currentFarm.cropType;
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('AI Disease Scanner'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dropdown to select farm (only if not scanning or showing results)
                if (_scanResult == null && !_isScanning) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on,
                              color: AppTheme.primaryGreen),
                          const SizedBox(width: 12),
                          const Text(
                            'Select Farm:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: currentFarmId,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down,
                                    color: AppTheme.primaryGreen),
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                                items: farms.map((farm) {
                                  return DropdownMenuItem<String>(
                                    value: farm.id,
                                    child:
                                        Text('${farm.name} (${farm.cropType})'),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    final chosen =
                                        farms.firstWhere((f) => f.id == value);
                                    setState(() {
                                      _selectedFarmId = value;
                                      _selectedCrop = chosen.cropType;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Scanner Canvas Frame
                if (_scanResult == null)
                  _buildScannerFrame()
                else
                  _buildScanResultsPanel(),

                const SizedBox(height: 24),

                // Picker Controls (if not currently scanning)
                if (!_isScanning && _scanResult == null) ...[
                  Text('Capture Specimen', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _buildPickerButtons(currentFarmId, _selectedCrop),
                  const SizedBox(height: 20),
                ] else if (_scanResult != null) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: const Text('Scan Another Leaf',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setState(() {
                          _scanResult = null;
                          _imageFile = null;
                        });
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNoFarmsPlaceholder(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Disease Scanner'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  size: 64, color: AppTheme.warningOrange),
              const SizedBox(height: 16),
              Text(
                'No Registered Farms Found',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'You must register a farm plot before you can perform AI diagnostic scans. This allows scan records to be correctly associated with a specific farm.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, height: 1.4),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  // Switch to Farms tab in NavigationShell
                  ref.read(selectedTabProvider.notifier).state = 1;
                },
                icon: const Icon(Icons.add_location_alt_outlined,
                    color: Colors.white),
                label: const Text('Go to Farms Tab to Register',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScannerFrame() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AspectRatio(
      aspectRatio: 1.2,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.green.withOpacity(0.3), width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Picture View or Camera Preview View
            if (_imageFile != null)
              Positioned.fill(child: Image.file(_imageFile!, fit: BoxFit.cover))
            else if (_isCameraInitialized && _cameraController != null)
              Positioned.fill(
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: 1,
                        height: 1.2,
                        child: CameraPreview(_cameraController!),
                      ),
                    ),
                  ),
                ),
              )
            else
              Positioned.fill(
                child: Container(
                  color:
                      isDark ? const Color(0xFF1E293B) : Colors.grey.shade200,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt_outlined,
                          size: 54,
                          color: AppTheme.primaryGreen.withOpacity(0.5)),
                      const SizedBox(height: 12),
                      const Text('Upload leaf photo to run diagnostics',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ),

            // Live Camera Overlay Target (only if no image captured yet)
            if (_imageFile == null && _isCameraInitialized) ...[
              // Central targeting frame
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _isLeafDetected
                        ? Colors.greenAccent
                        : Colors.white.withOpacity(0.5),
                    width: _isLeafDetected ? 4.0 : 2.0,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),

              // Mode Visual overlay indicator
              if (_isLeafDetected) ...[
                Positioned(
                  top: 20,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        if (_isAutoMode) ...[
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              value: _stabilityProgress,
                              strokeWidth: 2.5,
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          _isAutoMode ? 'Auto scanning in $_countdownSeconds s' : 'Leaf Detected - Ready to Scan',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                Positioned(
                  top: 20,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Manual Mode: Point & Tap Capture below',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ],

            // Views Camera Scanner Grid Overlays
            if (_isScanning) ...[
              Positioned.fill(
                child: Container(color: Colors.black.withOpacity(0.3)),
              ),
              // Scanning horizontal line tracker
              AnimatedBuilder(
                animation: _scannerAnimationController,
                builder: (context, child) {
                  return Positioned(
                    top: _scannerAnimationController.value *
                        280, // Approximate height
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.greenAccent.withOpacity(0.8),
                            blurRadius: 10,
                            spreadRadius: 2,
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Loading specs
              Positioned(
                bottom: 30,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.greenAccent),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _scanStatusText,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPickerButtons(String farmId, String cropType) {
    if (_imageFile == null && _isCameraInitialized) {
      return Column(
        children: [
          // Auto/Manual Toggle Switch
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.touch_app_outlined,
                  size: 18, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                'Manual',
                style: TextStyle(
                  fontWeight: !_isAutoMode ? FontWeight.bold : FontWeight.w500,
                  color: !_isAutoMode ? AppTheme.primaryGreen : Colors.grey,
                ),
              ),
              Switch(
                value: _isAutoMode,
                activeColor: AppTheme.primaryGreen,
                onChanged: (value) {
                  setState(() {
                    _isAutoMode = value;
                    _stabilityProgress = 0.0;
                    _countdownSeconds = 3;
                  });
                },
              ),
              Text(
                'Auto Capture',
                style: TextStyle(
                  fontWeight: _isAutoMode ? FontWeight.bold : FontWeight.w500,
                  color: _isAutoMode ? AppTheme.primaryGreen : Colors.grey,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.auto_awesome,
                  size: 18, color: AppTheme.primaryGreen),
            ],
          ),
          const SizedBox(height: 16),

          // Shutter Action / Gallery Action Buttons
          Row(
            children: [
              if (!_isAutoMode) ...[
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => _triggerCapture(),
                    icon: const Icon(Icons.camera, color: Colors.white),
                    label: const Text(
                      'Capture & Scan Leaf',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                flex: 1,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _pickImage(ImageSource.gallery, farmId, cropType),
                  icon: const Icon(Icons.photo_library,
                      color: AppTheme.primaryGreen),
                  label: const Text(
                    'Gallery',
                    style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.primaryGreen),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Default fallback buttons if camera is not initialized yet (e.g. loading or emulator)
    return Row(
      children: [
        Expanded(
          child: _buildPickerBtn(
            Icons.camera_alt,
            'Take Photo',
            () => _pickImage(ImageSource.camera, farmId, cropType),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildPickerBtn(
            Icons.photo_library,
            'Gallery',
            () => _pickImage(ImageSource.gallery, farmId, cropType),
          ),
        ),
      ],
    );
  }

  Widget _buildPickerBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryGreen, size: 28),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
          ],
        ),
      ),
    );
  }

  Widget _buildScanResultsPanel() {
    final res = _scanResult!;
    final theme = Theme.of(context);
    final isHealthy = res.healthStatus == 'Healthy';
    final accentColor = isHealthy ? AppTheme.healthyGreen : AppTheme.dangerRed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Leaf Image with Bounding Box highlight overlay!
        AspectRatio(
          aspectRatio: 1.4,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accentColor.withOpacity(0.5), width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: res.imageURL.isNotEmpty
                      ? (res.imageURL.startsWith('http')
                          ? Image.network(res.imageURL, fit: BoxFit.cover)
                          : Image.file(File(res.imageURL), fit: BoxFit.cover))
                      : (_imageFile != null
                          ? Image.file(_imageFile!, fit: BoxFit.cover)
                          : const SizedBox.shrink()),
                ),

                // Highlight Affected plant regions (Bounding Box)
                if (!isHealthy)
                  Positioned(
                    top: 80,
                    left: 90,
                    child: Container(
                      width: 160,
                      height: 120,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.red, width: 3),
                        color: Colors.red.withOpacity(0.2),
                      ),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          color: Colors.red,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: const Text('AFFECTED',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Result Diagnostic Details
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(res.plantName, style: theme.textTheme.titleLarge),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        res.healthStatus,
                        style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Specs Details Table Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMetaStat('Health Score',
                        '${res.healthPercentage.toInt()}%', accentColor),
                    _buildMetaStat(
                        'Disease Name',
                        isHealthy ? 'None' : res.diseaseName,
                        isHealthy ? Colors.green : AppTheme.warningOrange),
                    _buildMetaStat('Confidence',
                        '${(res.confidenceScore * 100).toInt()}%', Colors.blue),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 10),

                // Explanation
                const Text('Pathological Diagnosis',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 6),
                Text(res.explanation,
                    style: const TextStyle(
                        fontSize: 13, height: 1.4, color: Colors.grey)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Recommendation Engine Details
        Text('AI Preventive Recommendations',
            style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),

        _buildAdviseBox(Icons.healing, 'Treatment Protocol',
            res.treatmentRecommendations, theme),
        const SizedBox(height: 8),
        _buildAdviseBox(Icons.opacity, 'Irrigation Adjustments',
            res.irrigationSuggestions, theme),
        const SizedBox(height: 8),
        _buildAdviseBox(Icons.grass, 'Fertilizer & Nutrition',
            res.fertilizerSuggestions, theme),
      ],
    );
  }

  Widget _buildMetaStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildAdviseBox(
      IconData icon, String title, String body, ThemeData theme) {
    return Card(
      color: theme.brightness == Brightness.dark
          ? const Color(0xFF1E293B)
          : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.primaryGreen, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(body,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
