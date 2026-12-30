import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/foodsjs/foodsjs_catalog.dart';
import 'package:proje1/foodsjs/foodsjs_official_catalog.dart';

void main() {
  test('unknown dish kinds fall back to the default plated meal', () {
    expect(FoodsJsCatalog.dishFor('missing').kind, FoodsJsCatalog.lambMint);
    expect(FoodsJsCatalog.isKnownKind('nigiri'), isTrue);
    expect(FoodsJsCatalog.isKnownKind('missing'), isFalse);
  });

  test('official FoodsJS catalog lists every describeFood kind', () {
    expect(FoodsJsOfficialCatalog.kindCount, 335);
    expect(FoodsJsOfficialCatalog.dishes.length, 335);
    expect(FoodsJsCatalog.officialKindCount, 335);
    expect(FoodsJsCatalog.isKnownKind('paella'), isTrue);
    expect(FoodsJsCatalog.isKnownKind('pizza'), isTrue);
    expect(FoodsJsCatalog.officialDish('paella')?.en, 'Paella');
    expect(FoodsJsCatalog.officialDish('pizza')?.en, 'Pizza Margherita');
    expect(FoodsJsCatalog.isPrototypeKind('nigiri'), isTrue);
    expect(FoodsJsCatalog.isPrototypeKind('paella'), isFalse);
  });

  test('flutter web asset urls stay on the local foodsjs bundle', () {
    expect(
      FoodsJsCatalog.webAssetUrl('viewer.js'),
      'assets/assets/foodsjs/viewer.js',
    );
    expect(
      FoodsJsCatalog.webAssetUrl('src/webgl.js'),
      'assets/assets/foodsjs/src/webgl.js',
    );
  });
}
