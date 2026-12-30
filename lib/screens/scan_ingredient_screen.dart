import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/ingredient_catalog.dart';
import '../l10n/app_strings.dart';
import '../providers/pantry_provider.dart';
import '../services/gemini_service.dart';
import '../widgets/ingredient_image.dart';
import 'scan_temp_file_io.dart'
    if (dart.library.html) 'scan_temp_file_stub.dart';

class ScanIngredientScreen extends StatefulWidget {
  const ScanIngredientScreen({super.key});

  @override
  State<ScanIngredientScreen> createState() => _ScanIngredientScreenState();
}

class _ScanIngredientScreenState extends State<ScanIngredientScreen> {
  final _picker = ImagePicker();
  CameraController? _cameraController;
  int _geminiLoopGen = 0;
  bool _cameraReady = false;
  bool _processingFrame = false;
  bool _geminiLiveScan = false;
  bool _geminiLivePaused = false;
  bool _webLiveAttempted = false;

  /// Show live preview area while starting, when ready, or with a short error.
  bool get _showLiveCameraArea =>
      _cameraReady || !_webLiveAttempted || (_cameraError != null && !kIsWeb);

  Uint8List? _imageBytes;
  String _mimeType = 'image/jpeg';
  bool _analyzing = false;
  bool _saving = false;
  String? _error;
  String? _cameraError;
  List<String> _found = [];
  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    _startLiveCamera();
  }

  @override
  void dispose() {
    _geminiLoopGen++;
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final s = AppStrings.read(context);
    setState(() {
      _error = null;
      _found = [];
      _selected.clear();
    });

    try {
      // Prefer a clear still for Gemini — low quality was dropping detections.
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        imageQuality: 92,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null || !mounted) return;

      // Pause live Gemini while a still is being analyzed.
      _geminiLivePaused = true;

      final bytes = await file.readAsBytes();
      final mime = file.mimeType?.isNotEmpty == true
          ? file.mimeType!
          : _mimeFromPath(file.path);
      setState(() {
        _imageBytes = bytes;
        _mimeType = mime;
        _analyzing = true;
      });

      final catalogNames =
          IngredientCatalog.items.map((e) => e.name).toList();
      final found = await GeminiService.instance.identifyIngredientsFromImage(
        imageBytes: bytes,
        mimeType: _mimeType,
        catalogNames: catalogNames,
      );

      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _found = found;
        _selected
          ..clear()
          ..addAll(found);
        if (found.isEmpty) {
          _error = s.scanNothingFound;
        }
      });

      // Resume live loop after gallery analysis.
      _geminiLivePaused = false;
      final liveController = _cameraController;
      if (liveController != null && liveController.value.isInitialized) {
        unawaited(_runGeminiLiveLoop(liveController));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _error = s.scanError(e);
      });
      _geminiLivePaused = false;
    }
  }

  Future<void> _startLiveCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _cameraError = kIsWeb
              ? 'No camera found. Use Take photo or Gallery below.'
              : 'No camera found on this device.';
          _webLiveAttempted = true;
        });
        return;
      }

      // Prefer back camera on phones; front/built-in on desktop & web.
      final selectedCamera = (!kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.android ||
                  defaultTargetPlatform == TargetPlatform.iOS))
          ? cameras.firstWhere(
              (camera) => camera.lensDirection == CameraLensDirection.back,
              orElse: () => cameras.first,
            )
          : cameras.first;

      // low = smaller upload → faster Gemini round-trips for live scan.
      final controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _cameraReady = true;
        _cameraError = null;
        _webLiveAttempted = true;
      });

      unawaited(_runGeminiLiveLoop(controller));
    } catch (e) {
      if (!mounted) return;
      final text = e.toString();
      final missingPlugin = text.contains('MissingPluginException') ||
          text.contains('availableCameras');
      setState(() {
        _webLiveAttempted = true;
        _cameraReady = false;
        // Web: fall back quietly to Take photo / Gallery (image_picker works).
        _cameraError = kIsWeb
            ? (missingPlugin
                ? 'Live camera plugin unavailable in this browser build. '
                    'Use Take photo or Gallery below — Gemini still works.'
                : 'Camera unavailable in this browser. '
                    'Allow camera access, or use Take photo / Gallery below.')
            : text;
      });
    }
  }

  /// Sequential still-frame Gemini loop — waits for each shot to finish,
  /// then captures again. Avoids Timer.periodic racing a null controller.
  Future<void> _runGeminiLiveLoop(CameraController controller) async {
    final gen = ++_geminiLoopGen;
    // Let the preview settle before the first shutter.
    await Future<void>.delayed(const Duration(milliseconds: 350));

    while (mounted &&
        gen == _geminiLoopGen &&
        identical(_cameraController, controller) &&
        controller.value.isInitialized) {
      if (_geminiLivePaused || _analyzing) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        continue;
      }

      await _captureAndAnalyzeWithGemini(controller);

      if (!mounted || gen != _geminiLoopGen) return;
      // Short gap so the webcam can refocus between shots.
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> _captureAndAnalyzeWithGemini(CameraController controller) async {
    if (_processingFrame ||
        _geminiLivePaused ||
        !mounted ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }

    _processingFrame = true;
    if (mounted) {
      setState(() => _geminiLiveScan = true);
    }

    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      unawaited(deleteTempScanFile(file.path));

      if (!mounted || bytes.isEmpty || bytes.length < 2000) return;

      final catalogNames =
          IngredientCatalog.items.map((e) => e.name).toList();
      final found = await GeminiService.instance.identifyIngredientsFromImage(
        imageBytes: bytes,
        mimeType: 'image/jpeg',
        catalogNames: catalogNames,
        liveCamera: true,
      );

      if (!mounted || found.isEmpty) return;

      setState(() {
        _error = null;
        for (final name in found) {
          if (!_found.contains(name)) {
            _found.add(name);
          }
          _selected.add(name);
        }
      });
    } catch (e) {
      if (mounted && _found.isEmpty) {
        setState(() => _error = AppStrings.read(context).scanError(e));
      }
    } finally {
      _processingFrame = false;
      if (mounted) {
        setState(() => _geminiLiveScan = false);
      }
    }
  }

  String _mimeFromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) {
      return 'image/heic';
    }
    return 'image/jpeg';
  }

  Future<void> _addSelected() async {
    if (_selected.isEmpty || _saving) return;

    final s = AppStrings.read(context);
    setState(() => _saving = true);

    final pantry = context.read<PantryProvider>();
    var added = 0;

    for (final name in _selected) {
      if (pantry.hasIngredient(name)) continue;
      final catalogItem = IngredientCatalog.items.firstWhere(
        (e) => e.name == name,
        orElse: () => CatalogIngredient(
          name: name,
          category: 'Other',
          icon: Icons.kitchen_outlined,
        ),
      );
      final ok = await pantry.add(
        name: catalogItem.name,
        category: catalogItem.category,
      );
      if (ok) added++;
    }

    if (!mounted) return;
    setState(() => _saving = false);

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0 ? s.addedCount(added) : s.nothingAdded,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pantry = context.watch<PantryProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final detectedList = _found;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.scanIngredients),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            s.scanHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          if (_showLiveCameraArea) ...[
            if (_cameraReady && _cameraController != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: _cameraController!.value.aspectRatio == 0
                      ? (16 / 9)
                      : _cameraController!.value.aspectRatio,
                  child: CameraPreview(_cameraController!),
                ),
              )
            else if (!_webLiveAttempted)
              Container(
                height: 220,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: colorScheme.surfaceContainerHighest,
                ),
                child: const CircularProgressIndicator(),
              )
            else if (_cameraError != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: colorScheme.errorContainer.withValues(alpha: 0.35),
                ),
                child: Text(
                  _cameraError!,
                  style: TextStyle(color: colorScheme.onErrorContainer),
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 10),
            if (_geminiLiveScan) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: 8),
              Text(
                s.scanAnalyzing,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (kIsWeb && _webLiveAttempted && !_cameraReady) ...[
            Text(
              s.scanWebFallbackHint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
          ],
          if (_cameraReady) ...[
            Text(
              s.scanDetected,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
          ],
          if (_imageBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _imageBytes!,
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _analyzing
                      ? null
                      : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(s.takePhoto),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _analyzing
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(s.choosePhoto),
                ),
              ),
            ],
          ),
          if (_analyzing) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            Center(
              child: Text(
                s.scanAnalyzing,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
          if (_error != null && !_analyzing) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(color: colorScheme.error),
            ),
          ],
          if (detectedList.isNotEmpty && !_analyzing) ...[
            const SizedBox(height: 20),
            Text(
              s.scanDetected,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...detectedList.map((name) {
              final alreadyIn = pantry.hasIngredient(name);
              final isSelected = _selected.contains(name);
              final catalogItem = IngredientCatalog.items.firstWhere(
                (e) => e.name == name,
                orElse: () => CatalogIngredient(
                  name: name,
                  category: 'Other',
                  icon: Icons.kitchen_outlined,
                ),
              );

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: CheckboxListTile(
                  value: isSelected,
                  onChanged: alreadyIn
                      ? null
                      : (checked) {
                          setState(() {
                            if (checked == true) {
                              _selected.add(name);
                            } else {
                              _selected.remove(name);
                            }
                          });
                        },
                  secondary: IngredientImage(
                    name: catalogItem.mealDbImageName,
                    size: 40,
                    fallbackIcon: catalogItem.icon,
                  ),
                  title: Text(name),
                  subtitle: alreadyIn ? Text(s.inPantry) : null,
                ),
              );
            }),
          ],
        ],
      ),
      bottomNavigationBar: detectedList.isEmpty || _analyzing
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: FilledButton(
                  onPressed: _saving ||
                          _selected.isEmpty ||
                          _selected.every(pantry.hasIngredient)
                      ? null
                      : _addSelected,
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(s.addCount(_selected.length)),
                ),
              ),
            ),
    );
  }
}
