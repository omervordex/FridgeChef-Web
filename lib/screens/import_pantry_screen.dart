import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/ingredient_catalog.dart';
import '../l10n/app_strings.dart';
import '../providers/pantry_provider.dart';
import '../services/gemini_service.dart';

class _ImportRow {
  _ImportRow({
    required this.name,
    required this.quantity,
    required this.category,
  });

  String name;
  String quantity;
  String category;
  bool selected = true;
}

/// Bulk-add pantry items from a receipt or fridge photo via Gemini Vision.
class ImportPantryScreen extends StatefulWidget {
  const ImportPantryScreen({super.key});

  @override
  State<ImportPantryScreen> createState() => _ImportPantryScreenState();
}

class _ImportPantryScreenState extends State<ImportPantryScreen> {
  final _picker = ImagePicker();
  bool _busy = false;
  String? _error;
  List<_ImportRow> _rows = [];

  Future<void> _pick(ImageSource source) async {
    final s = AppStrings.read(context);
    setState(() {
      _busy = true;
      _error = null;
      _rows = [];
    });

    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) {
        setState(() => _busy = false);
        return;
      }

      final bytes = await file.readAsBytes();
      final mime = file.mimeType ??
          (file.path.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');

      final catalogNames =
          IngredientCatalog.items.map((e) => e.name).toList(growable: false);

      final items = await GeminiService.instance.importPantryFromPhoto(
        imageBytes: bytes,
        mimeType: mime,
        catalogNames: catalogNames,
      );

      if (!mounted) return;
      if (items.isEmpty) {
        setState(() {
          _busy = false;
          _error = s.scanNothingFound;
        });
        return;
      }

      setState(() {
        _busy = false;
        _rows = [
          for (final item in items)
            _ImportRow(
              name: item['name'] ?? '',
              quantity: item['quantity'] ?? '1',
              category: item['category'] ?? 'Other',
            ),
        ];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = s.scanError(e);
      });
    }
  }

  Future<void> _confirm() async {
    final s = AppStrings.read(context);
    final pantry = context.read<PantryProvider>();
    final selected = _rows.where((e) => e.selected && e.name.trim().isNotEmpty);
    var added = 0;
    for (final row in selected) {
      final ok = await pantry.add(
        name: row.name.trim(),
        category: row.category,
        quantity: row.quantity.trim().isEmpty ? '1' : row.quantity.trim(),
      );
      if (ok) added++;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.importedCount(added))),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.importReceipt)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          Text(
            s.importReceiptHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(s.takePhoto),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(s.choosePhoto),
                ),
              ),
            ],
          ),
          if (_busy) ...[
            const SizedBox(height: 28),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 12),
            Center(child: Text(s.scanAnalyzing)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 20),
            Text(_error!, style: TextStyle(color: colorScheme.error)),
          ],
          if (_rows.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              s.importReviewTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _rows.length; i++)
              CheckboxListTile(
                value: _rows[i].selected,
                onChanged: (v) =>
                    setState(() => _rows[i].selected = v ?? false),
                title: Text(_rows[i].name),
                subtitle: Text(
                  '${s.quantity}: ${_rows[i].quantity} · '
                  '${s.categoryLabel(_rows[i].category)}',
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _rows.any((e) => e.selected) ? _confirm : null,
              child: Text(s.importConfirm),
            ),
          ],
        ],
      ),
    );
  }
}
