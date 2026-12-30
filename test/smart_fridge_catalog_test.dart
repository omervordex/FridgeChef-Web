import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/models/ingredient.dart';
import 'package:proje1/smart_fridge/smart_fridge_catalog.dart';
import 'package:proje1/smart_fridge/smart_fridge_payload.dart';
import 'package:proje1/smart_fridge/smart_fridge_preview_data.dart';

void main() {
  test('smart fridge assets stay on the local bundle', () {
    expect(
      SmartFridgeCatalog.webAssetUrl('fridge_scene.js'),
      'assets/assets/smart_fridge/fridge_scene.js',
    );
    expect(
      SmartFridgeCatalog.webModelUrl(),
      'assets/assets/smart_fridge/models/refrigerator.glb',
    );
    expect(SmartFridgeCatalog.license, 'CC0-1.0');
    expect(
      SmartFridgeCatalog.assetGlb,
      'assets/smart_fridge/models/refrigerator.glb',
    );
  });

  test('payload mirrors pantry quantity and expiry without owning data', () {
    final expiry = DateTime.now().add(const Duration(days: 2));
    final item = Ingredient(
      id: 'milk-1',
      name: 'Milk',
      category: 'Dairy',
      quantity: '2 L',
      expiryDate: expiry,
    );
    final payload = SmartFridgePayload.fromIngredient(item);
    expect(payload['id'], 'milk-1');
    expect(payload['quantity'], '2 L');
    expect(payload['category'], 'Dairy');
    expect(payload['expiringSoon'], isTrue);
    expect(payload['expired'], isFalse);
    expect(
      SmartFridgePayload.fingerprint(item),
      contains('2 L'),
    );
  });

  test('preview sample data stays isolated from live pantry ids', () {
    final samples = SmartFridgePreviewData.sampleItems();
    expect(samples, isNotEmpty);
    expect(samples.every((item) => item.id.startsWith('preview-')), isTrue);
  });
}
