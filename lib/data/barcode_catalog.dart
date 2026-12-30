/// Common grocery barcodes → ingredient names (demo / offline lookup).
class BarcodeCatalog {
  BarcodeCatalog._();

  static const Map<String, (String name, String category)> products = {
    '8690526091234': ('Tomato', 'Vegetable'),
    '8690526091235': ('Onion', 'Vegetable'),
    '8690526091236': ('Garlic', 'Vegetable'),
    '8690526091237': ('Milk', 'Dairy'),
    '8690526091238': ('Eggs', 'Dairy'),
    '8690526091239': ('Chicken', 'Meat'),
    '8690526091240': ('Rice', 'Grain'),
    '8690526091241': ('Pasta', 'Grain'),
    '8690526091242': ('Banana', 'Fruit'),
    '8690526091243': ('Apple', 'Fruit'),
    '0000000000000': ('Salt', 'Spice'),
  };

  static (String name, String category)? lookup(String code) {
    final cleaned = code.trim();
    return products[cleaned];
  }
}
