import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/locale_provider.dart';
import '../services/user_facing_error.dart';

/// Simple EN/TR strings for FridgeChef (student-project friendly).
class AppStrings {
  AppStrings(this.appLanguage);

  final AppLanguage appLanguage;

  bool get isTr => appLanguage == AppLanguage.tr;

  static AppStrings of(BuildContext context) {
    return AppStrings(context.watch<LocaleProvider>().language);
  }

  static AppStrings read(BuildContext context) {
    return AppStrings(context.read<LocaleProvider>().language);
  }

  String get appName => 'FridgeChef';
  String get tagline =>
      isTr ? 'Elindekilerle pişir' : 'Cook with what you have';
  String get preparingKitchen =>
      isTr ? 'Mutfak hazırlanıyor…' : 'Preparing your kitchen…';
  String get splashRetry => isTr ? 'Tekrar dene' : 'Try again';

  String get connectingFirebase =>
      isTr ? 'Firebase bağlanıyor...' : 'Connecting to Firebase...';
  String get firebaseFailed =>
      isTr ? 'Firebase bağlantısı başarısız' : 'Firebase connection failed';
  String firebaseConnected(String name) =>
      isTr ? 'Firebase bağlandı: $name' : 'Firebase connected: $name';

  String get welcomeBack => isTr ? 'Tekrar hoş geldin' : 'Welcome back';
  String get signInSubtitle =>
      isTr ? 'FridgeChef hesabına giriş yap' : 'Sign in to FridgeChef';
  String get email => 'Email';
  String get password => isTr ? 'Şifre' : 'Password';
  String get name => isTr ? 'İsim' : 'Name';
  String get confirmPassword => isTr ? 'Şifre tekrar' : 'Confirm password';
  String get login => isTr ? 'Giriş Yap' : 'Login';
  String get register => isTr ? 'Kayıt Ol' : 'Register';
  String get createAccount => isTr ? 'Hesap oluştur' : 'Create account';
  String get createAccountTitle =>
      isTr ? 'Hesabını oluştur' : 'Create your account';
  String get joinSubtitle =>
      isTr ? 'FridgeChef\'e katıl' : 'Join FridgeChef';
  String get noAccount =>
      isTr ? 'Hesabın yok mu? Kayıt ol' : "Don't have an account? Register";
  String get validEmail =>
      isTr ? 'Geçerli e-posta gir' : 'Enter a valid email';
  String get minPassword =>
      isTr ? 'En az 6 karakter' : 'Min 6 characters';
  String get enterName => isTr ? 'İsmini gir' : 'Enter your name';
  String get passwordsMismatch =>
      isTr ? 'Şifreler eşleşmiyor' : 'Passwords do not match';

  String get home => isTr ? 'Ana sayfa' : 'Home';
  String get pantry => isTr ? 'Mutfak' : 'Pantry';
  String get favorites => isTr ? 'Favoriler' : 'Favorites';
  String get profile => isTr ? 'Profil' : 'Profile';
  String get more => isTr ? 'Diğer' : 'More';
  String get moreDestinations =>
      isTr ? 'Diğer mutfak sayfaları' : 'More kitchen pages';

  String hello(String name) => isTr ? 'Merhaba, $name!' : 'Hello, $name!';
  String greetingForHour(int hour, String name) {
    if (hour < 12) {
      return isTr ? 'Günaydın, $name' : 'Good morning, $name';
    }
    if (hour < 18) {
      return isTr ? 'İyi günler, $name' : 'Good afternoon, $name';
    }
    return isTr ? 'İyi akşamlar, $name' : 'Good evening, $name';
  }

  String homeDate(DateTime date) {
    const enDays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const trDays = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];
    const enMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const trMonths = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    final weekday = date.weekday - 1;
    final month = date.month - 1;
    if (isTr) {
      return '${date.day} ${trMonths[month]} ${trDays[weekday]}';
    }
    return '${enDays[weekday]}, ${enMonths[month]} ${date.day}';
  }

  String get whatCook =>
      isTr ? 'Bugün ne pişirelim?' : 'What can we cook today?';
  String get searchRecipes =>
      isTr ? 'Tarif ara' : 'Search recipes';
  String get searchRecipesAndIngredients => isTr
      ? 'Tarif veya malzeme ara'
      : 'Search recipes and ingredients';
  String get featuredRecipe =>
      isTr ? 'Öne çıkan tarif' : 'Featured recipe';
  String get viewRecipe => isTr ? 'Tarifi gör' : 'View recipe';
  String get smartPantry => isTr ? 'Akıllı mutfak' : 'Smart Pantry';
  String get openPantry => isTr ? 'Mutfağı aç' : 'Open pantry';
  String expiringCount(int n) => isTr
      ? (n == 1 ? '1 malzeme yakında bitecek' : '$n malzeme yakında bitecek')
      : (n == 1 ? '1 ingredient expiring soon' : '$n ingredients expiring soon');
  String get noExpiringItems =>
      isTr ? 'Yakında bitecek malzeme yok' : 'Nothing expiring soon';
  String get recommendedRecipes =>
      isTr ? 'Önerilen tarifler' : 'Recommended recipes';
  String get popularCategories =>
      isTr ? 'Popüler kategoriler' : 'Popular categories';
  String get pantryMatches =>
      isTr ? 'Mutfağındaki eşleşmeler' : 'Matches in your pantry';
  String get askAssistant =>
      isTr ? 'Asistana sor' : 'Ask the assistant';
  String get refresh => isTr ? 'Yenile' : 'Refresh';
  String get yourPantry => isTr ? 'Mutfağın' : 'Your pantry';
  String itemsCount(int n) => isTr ? '$n malzeme' : '$n items';
  String get pantryEmptyHint => isTr
      ? 'Daha iyi eşleşme için Mutfak’tan malzeme ekle.'
      : 'Add ingredients for better recipe matches.';
  String get suggestedRecipes =>
      isTr ? 'Önerilen tarifler' : 'Suggested recipes';
  String get searchResults =>
      isTr ? 'Arama sonuçları' : 'Search results';
  String get almostCookable =>
      isTr ? 'Az eksik' : 'Almost cookable';
  String get loadRecipesFailed =>
      isTr ? 'Tarifler yüklenemedi' : 'Could not load recipes';
  String get retry => isTr ? 'Tekrar dene' : 'Retry';
  String get noRecipesFound =>
      isTr ? 'Tarif bulunamadı' : 'No recipes found';
  String get noSuggestions => isTr ? 'Öneri yok' : 'No suggestions';
  String get tryAnotherSearch =>
      isTr ? 'Başka bir kelime dene.' : 'Try another search term.';
  String get changeFilters => isTr
      ? 'Filtreyi değiştir veya malzeme ekle.'
      : 'Change filters or add pantry items.';
  String get pantryEmptyTitle =>
      isTr ? 'Mutfak boş' : 'Pantry is empty';

  String get add => isTr ? 'Ekle' : 'Add';
  String get addIngredients =>
      isTr ? 'Malzeme ekle' : 'Add ingredients';
  String get select => isTr ? 'Seç' : 'Select';
  String get cancel => isTr ? 'İptal' : 'Cancel';
  String get delete => isTr ? 'Sil' : 'Delete';
  String get clearAll => isTr ? 'Tümünü sil' : 'Clear all';
  String get selectAll => isTr ? 'Tümünü seç' : 'Select all';
  String selectedCount(int n) =>
      isTr ? '$n seçildi' : '$n selected';
  String get searchPantry =>
      isTr ? 'Mutfakta ara' : 'Search pantry';
  String get smartFridge => isTr ? 'Akıllı buzdolabı' : 'Smart Fridge';
  String get smartFridgeHint => isTr
      ? 'Kapılara dokunarak açıp kapat. Malzemeler raflarda görünür.'
      : 'Tap a door to open or close it. Your ingredients sit on the shelves.';
  String get smartFridgeFallback => isTr
      ? '3D görünüm yok; 2D raf görünümü kullanılıyor.'
      : '3D is unavailable, showing the 2D shelf view.';
  String get smartFridgeLoading =>
      isTr ? 'Buzdolabı yükleniyor…' : 'Loading the fridge…';
  String get searchCatalog =>
      isTr ? 'Katalogda ara' : 'Search catalog';
  String get noMatches => isTr ? 'Sonuç yok' : 'No matches';
  String get tapToSelect =>
      isTr ? 'Seçmek için dokun' : 'Tap to select';
  String get inPantry => isTr ? 'Mutfakta' : 'In pantry';
  String get customIngredient =>
      isTr ? 'Özel malzeme' : 'Custom ingredient';
  String get category => isTr ? 'Kategori' : 'Category';
  String get alreadyInPantry =>
      isTr ? 'Zaten mutfakta' : 'Already in pantry';
  String get quantity => isTr ? 'Miktar' : 'Qty';
  String get pantryEmptyBody => isTr
      ? 'Ekle’ye bas, kategori seç, kutulardan işaretle.'
      : 'Tap Add, filter by category, then pick boxes.';
  String get deleteIngredient =>
      isTr ? 'Malzeme silinsin mi?' : 'Delete ingredient?';
  String removeNamed(String name) =>
      isTr ? '"$name" kaldırılsın mı?' : 'Remove "$name"?';
  String get deleteSelected =>
      isTr ? 'Seçilenleri sil?' : 'Delete selected?';
  String deleteSelectedBody(int n) => isTr
      ? '$n malzeme silinecek.'
      : 'Remove $n ingredient(s)?';
  String get clearPantry =>
      isTr ? 'Mutfağı temizle?' : 'Clear pantry?';
  String clearPantryBody(int n) => isTr
      ? 'Tüm $n malzeme silinecek.'
      : 'Delete all $n ingredients?';
  String deletedCount(int n) =>
      isTr ? '$n silindi' : 'Deleted $n';
  String deleteN(int n) => isTr ? '$n sil' : 'Delete $n';
  String get pantryCleared =>
      isTr ? 'Mutfak temizlendi' : 'Pantry cleared';
  String get failed => isTr ? 'Başarısız' : 'Failed';
  String get deleteFailed => isTr ? 'Silinemedi' : 'Delete failed';
  String userFacingError(Object error) =>
      UserFacingError.message(error, turkish: isTr);
  String firestoreError(String error) => userFacingError(error);
  String errorMessage(Object error) => userFacingError(error);
  String authError(Object error) =>
      UserFacingError.auth(error, turkish: isTr);
  String qtyLine(String categoryKey, String qty) =>
      '${categoryLabel(categoryKey)} · $quantity: $qty';
  String addCount(int n) =>
      isTr ? '$n ekle' : 'Add $n';
  String get selectItems =>
      isTr ? 'Malzeme seç' : 'Select items';
  String addedCount(int n) =>
      isTr ? '$n malzeme eklendi' : 'Added $n item(s)';
  String get nothingAdded =>
      isTr ? 'Yeni bir şey eklenmedi' : 'Nothing new added';
  String addedNamed(String name) =>
      isTr ? 'Eklendi: $name' : 'Added: $name';

  // Scan ingredients
  String get scanIngredients =>
      isTr ? 'Malzeme tara' : 'Scan ingredients';
  String get importReceipt =>
      isTr ? 'Fatura / dolap fotoğrafı' : 'Receipt / fridge photo';
  String get importReceiptHint => isTr
      ? 'Fiş veya buzdolabı fotoğrafından malzemeleri toplu ekle.'
      : 'Bulk-add ingredients from a receipt or fridge photo.';
  String get importReviewTitle =>
      isTr ? 'Eklenecek malzemeler' : 'Items to add';
  String get importConfirm =>
      isTr ? 'Seçilenleri ekle' : 'Add selected';
  String importedCount(int n) =>
      isTr ? '$n malzeme eklendi' : 'Added $n item(s)';
  String get scanHint => isTr
      ? 'Canlı kamera açılır ve Gemini malzemeleri tarar (web’de tarayıcı kamera izni gerekir). Bir veya birden fazla ürün tut. Fotoğraf çek / galeri de kullanabilirsin.'
      : 'Live camera opens and Gemini scans ingredients (on web, allow browser camera permission). Hold one or several items. You can also Take photo or pick from Gallery.';
  String get scanWebFallbackHint => isTr
      ? 'Web’de canlı önizleme yoksa aşağıdaki Fotoğraf çek veya Galeri ile ürünü gönder — AI yine tanır.'
      : 'If live preview is unavailable on web, use Take photo or Gallery below — AI still identifies ingredients.';
  String get takePhoto => isTr ? 'Fotoğraf çek' : 'Take photo';
  String get choosePhoto => isTr ? 'Galeriden seç' : 'Choose photo';
  String get scanAnalyzing =>
      isTr ? 'AI analiz ediyor...' : 'AI is analyzing...';
  String get scanDetected =>
      isTr ? 'Tanınan malzemeler' : 'Detected ingredients';
  String get scanNothingFound => isTr
      ? 'Görüntüde tanınan malzeme yok. Daha net bir fotoğraf dene.'
      : 'No ingredients detected. Try a clearer photo.';
  String get scanPluginError => isTr
      ? 'Kamera kullanılamıyor. Fotoğraf çekmeyi veya galeriyi dene.'
      : 'Camera unavailable. Try taking a photo or choosing one from the gallery.';
  String scanError(Object error) {
    final text = error.toString();
    if (text.contains('MissingPluginException')) {
      return scanPluginError;
    }
    return geminiError(error);
  }

  String get noFavorites =>
      isTr ? 'Henüz favori yok' : 'No favorites yet';
  String get noFavoritesHint => isTr
      ? 'Bir tarife girip Favorilere ekle’ye bas.'
      : 'Open a recipe and tap Add to favorites.';
  String get recipeNotFound =>
      isTr ? 'Bu tarifi bulamadık.' : "We couldn't find this recipe.";
  String get remove => isTr ? 'Kaldır' : 'Remove';

  String get ingredients => isTr ? 'Malzemeler' : 'Ingredients';
  String get instructions => isTr ? 'Hazırlanış' : 'Instructions';
  String get watchVideo => isTr ? 'Video izle' : 'Watch video';
  String get videoFailed =>
      isTr ? 'Video açılamadı' : 'Could not open video';
  String get shareRecipe => isTr ? 'Tarifi paylaş' : 'Share recipe';
  String get startCooking => isTr ? 'Pişirmeye başla' : 'Start cooking';
  String ingredientCount(int n) =>
      isTr ? '$n malzeme' : '$n ingredients';
  String stepCount(int n) => isTr ? '$n adım' : '$n steps';
  String get pantryReady =>
      isTr ? 'Mutfak bu tarife hazır' : 'Your pantry covers this recipe';
  String missingIngredientsTitle(int n) => isTr
      ? (n == 1 ? '1 eksik malzeme' : '$n eksik malzeme')
      : (n == 1 ? '1 missing ingredient' : '$n missing ingredients');
  String get recipeDetails => isTr ? 'Tarif bilgisi' : 'Recipe details';
  String get viewIn3d => isTr ? '3D görüntüle' : 'View in 3D';
  String get threeDBadge => '3D';
  String get threeDAvailable => isTr ? '3D mevcut' : '3D available';
  String get backToRecipe => isTr ? 'Tarife dön' : 'Back to recipe';
  String get threeDUnavailableTitle =>
      isTr ? '3D görselleştirme yok' : '3D visualization unavailable';
  String get threeDUnavailableBody => isTr
      ? 'Bu tarif için uygun bir FoodsJS tabağı yok. Tarif fotoğrafı duruyor.'
      : 'No suitable FoodsJS dish is mapped for this recipe. The recipe photo stays in place.';
  String get threeDControlsHint =>
      isTr ? 'Döndürmek için sürükleyin. Yakınlaştırmak için kaydırın.' : 'Drag to rotate. Scroll to zoom.';
  String threeDVisualMatch(String dishTitle) => isTr
      ? 'FoodsJS görseli: $dishTitle. Bu, tarif fotoğrafının birebir kopyası değildir.'
      : 'FoodsJS visual: $dishTitle. This is not an exact copy of the recipe photo.';
  String threeDApproximate(String dishTitle) => isTr
      ? 'Yaklaşık FoodsJS görseli: $dishTitle. Tarifin birebir 3D modeli değildir.'
      : 'Approximate FoodsJS visual: $dishTitle. This is not an exact 3D model of the recipe.';
  String get foodsJsDishUnavailable =>
      isTr ? '3D yemek görüntülenemiyor' : '3D dish unavailable';
  String get foodsJsDishFailed => isTr
      ? 'FoodsJS yemeği gösterilemedi.'
      : 'The FoodsJS dish could not be displayed.';
  String get foodsJsWebOnly => isTr
      ? 'FoodsJS görüntüleyici Chrome üzerinde Flutter Web ile kullanılabilir.'
      : 'The FoodsJS viewer is available in Chrome on Flutter Web.';
  String get foodsJsViewerError =>
      isTr ? 'FoodsJS görüntüleyici hatası' : 'FoodsJS viewer error';
  String get foodsJsWebGlUnavailable => isTr
      ? 'Bu tarayıcıda WebGL kullanılamıyor.'
      : 'WebGL is not available in this browser.';
  String get foodsJsNeedsWebGl2 => isTr
      ? 'FoodsJS için WebGL 2 gerekli, ancak burada kullanılamıyor.'
      : 'FoodsJS needs WebGL 2, which is not available here.';
  String get foodsJsHostMissing => isTr
      ? 'FoodsJS görüntüleyici alanı oluşturulamadı.'
      : 'The FoodsJS viewer host element was not created.';
  String get foodsJsModuleFailed => isTr
      ? 'FoodsJS görüntüleyici modülü başlatılamadı.'
      : 'The FoodsJS viewer module did not start.';
  String get foodsJsLoadTimeout => isTr
      ? 'Yerel FoodsJS görüntüleyici modülü zaman aşımına uğradı.'
      : 'Timed out loading the local FoodsJS viewer module.';
  String get foodsJsDishGenerateFailed => isTr
      ? 'FoodsJS yemeği oluşturulamadı.'
      : 'The FoodsJS dish could not be generated.';
  String get foodsJsStartFailed => isTr
      ? 'FoodsJS görüntüleyici başlatılamadı.'
      : 'The FoodsJS viewer failed to start.';
  String get foodsJsStageMissing => isTr
      ? 'FoodsJS görüntüleyici sahnesi eksik.'
      : 'The FoodsJS viewer stage is missing.';
  String foodsJsNeedsThreeR185(String revision) => isTr
      ? 'FoodsJS için Three.js r185 gerekli, ancak bu görüntüleyici r$revision yükledi.'
      : 'FoodsJS needs Three.js r185, but this viewer loaded r$revision.';

  String localizeFoodsJsError(String? raw) {
    final message = (raw ?? '').trim();
    if (message.isEmpty) return foodsJsDishFailed;
    if (message.contains('WebGL 2')) return foodsJsNeedsWebGl2;
    if (message.contains('WebGL is not available')) {
      return foodsJsWebGlUnavailable;
    }
    if (message.contains('host element was not created')) {
      return foodsJsHostMissing;
    }
    if (message.contains('module did not start')) return foodsJsModuleFailed;
    if (message.contains('Timed out loading')) return foodsJsLoadTimeout;
    if (message.contains('could not be generated')) {
      return foodsJsDishGenerateFailed;
    }
    if (message.contains('failed to start')) return foodsJsStartFailed;
    if (message.contains('stage is missing')) return foodsJsStageMissing;
    final threeMatch = RegExp(r'loaded r(\d+)').firstMatch(message);
    if (message.contains('Three.js r185') && threeMatch != null) {
      return foodsJsNeedsThreeR185(threeMatch.group(1)!);
    }
    if (message == 'FoodsJS viewer error') return foodsJsViewerError;
    return foodsJsDishFailed;
  }
  String get addFavorite =>
      isTr ? 'Favorilere ekle' : 'Add to favorites';
  String get removeFavorite =>
      isTr ? 'Favoriden çıkar' : 'Remove from favorites';
  String get favoriteAdded =>
      isTr ? 'Favorilere eklendi' : 'Added to favorites';
  String get favoriteRemoved =>
      isTr ? 'Favorilerden çıkarıldı' : 'Removed from favorites';
  String get favoriteFailed =>
      isTr ? 'Favori güncellenemedi' : 'Could not update favorite';
  String get missing => isTr ? 'Eksik' : 'Missing';
  String matchPercent(int n) => isTr ? '%$n uyum' : '$n% match';

  String get editName => isTr ? 'İsmi düzenle' : 'Edit name';
  String get save => isTr ? 'Kaydet' : 'Save';
  String get nameUpdated =>
      isTr ? 'İsim güncellendi' : 'Name updated';
  String get language => isTr ? 'Dil' : 'Language';
  String get theme => isTr ? 'Tema' : 'Theme';
  String get auto => isTr ? 'Otomatik' : 'Auto';
  String get light => isTr ? 'Açık' : 'Light';
  String get dark => isTr ? 'Koyu' : 'Dark';
  String get english => 'English';
  String get turkish => 'Türkçe';
  String get selected => isTr ? 'Seçili' : 'Selected';
  String get comingSoon => isTr ? 'Yakında' : 'Coming soon';

  // Chatbot
  String get chatbot => isTr ? 'Yemek Asistanı' : 'Chef Assistant';
  String get chatbotShort => isTr ? 'Asistan' : 'AI';
  String get openChatbotCard =>
      isTr ? 'AI yemek asistanına sor' : 'Ask the AI chef assistant';
  String get openChatbotCardHint => isTr
      ? 'Tarif öner, pişirme ipucu al veya malzeme alternatifi sor.'
      : 'Get recipe ideas, cooking tips, or ingredient substitutions.';
  String get chatbotWelcome =>
      isTr ? 'Merhaba! Ben FridgeChef asistanınım.' : 'Hi! I\'m your FridgeChef assistant.';
  String get chatbotHint => isTr
      ? 'Yemek tarifleri, pişirme ipuçları veya malzeme alternatifleri hakkında sorabilirsin.'
      : 'Ask me about recipes, cooking tips, or ingredient substitutions.';
  String get clearChat => isTr ? 'Sohbeti temizle' : 'Clear chat';
  String get typeMessage => isTr ? 'Mesaj yaz...' : 'Type a message...';
  String get suggestFromPantry =>
      isTr ? 'Mutfağımla tarif öner' : 'Suggest from my pantry';
  String get chipCookingTip => isTr ? 'Pişirme ipucu' : 'Cooking tip';
  String get chipSubstitute => isTr ? 'Malzeme alternatifi' : 'Substitution';
  String geminiError(Object error) => userFacingError(error);

  // Cook Now
  String get cookNow => isTr ? 'Şimdi Pişir' : 'Cook Now';
  String get cookWithSelected =>
      isTr ? 'Seçilenlerle pişir' : 'Cook with selected';
  String get selectedIngredientsTitle =>
      isTr ? 'Seçilen malzemeler' : 'Selected ingredients';
  String get aiSuggest =>
      isTr ? 'AI ile tarif öner' : 'AI recipe suggestion';
  String get matchingRecipes =>
      isTr ? 'Eşleşen tarifler' : 'Matching recipes';
  String recipesFoundCount(int n) =>
      isTr ? '$n tarif bulundu' : '$n recipes found';
  String get readyToCook => isTr ? 'Hazır' : 'Ready';
  String get cookNowHint => isTr
      ? 'Seçtiğin malzemeleri en çok kullanan ve en az ek malzeme isteyen tarifler üstte.'
      : 'Recipes using the most selected ingredients with the fewest extras appear first.';
  String get noRecipesForSelection => isTr
      ? 'Bu filtreyle tarif bulunamadı. Filtreyi değiştirmeyi dene.'
      : 'No recipes for this filter. Try changing the filter.';
  String selectedUsedCount(int used, int total) =>
      isTr ? '$used/$total seçilen kullanıldı' : '$used/$total selected used';
  String missingEssentialCount(int n) =>
      isTr ? '$n eksik malzeme' : '$n missing items';
  String get selectToCook =>
      isTr ? 'Pişirmek için malzeme seç' : 'Select ingredients to cook';
  String get logout => isTr ? 'Çıkış Yap' : 'Logout';
  String get logoutConfirmTitle => isTr ? 'Çıkış?' : 'Logout?';
  String get logoutConfirmBody => isTr
      ? 'Çıkış yapmak istediğine emin misin?'
      : 'Are you sure you want to sign out?';

  String get skip => isTr ? 'Atla' : 'Skip';
  String get next => isTr ? 'İleri' : 'Next';
  String get getStarted => isTr ? 'Başla' : 'Get started';
  String get onboarding1Title =>
      isTr ? 'Mutfağını oluştur' : 'Build your pantry';
  String get onboarding1Body => isTr
      ? 'Malzemeleri görsel kartlardan ekle.'
      : 'Add ingredients from visual cards.';
  String get onboarding2Title =>
      isTr ? 'Tarif uyumunu gör' : 'See recipe matches';
  String get onboarding2Body => isTr
      ? 'Tarifler mutfağına göre uyum yüzdesi gösterir.'
      : 'Find what you can cook with match %.';
  String get onboarding3Title =>
      isTr ? 'Favorileri kaydet' : 'Save favorites';
  String get onboarding3Body => isTr
      ? 'Beğendiğin tarifleri kaydet, sonra pişir.'
      : 'Save meals and cook later.';

  String get onboardingDemoTitle =>
      isTr ? 'Hızlı deneme' : 'Quick demo';
  String get onboardingDemoBody => isTr
      ? 'Malzeme seç, örnek tarif önerisini gör.'
      : 'Pick ingredients and see a sample recipe match.';
  String get onboardingDemoPick =>
      isTr ? 'Malzemelerini seç' : 'Pick your ingredients';
  String get onboardingDemoSuggest =>
      isTr ? 'Tarif öner' : 'Suggest recipe';
  String get onboardingDemoResult =>
      isTr ? 'Örnek eşleşme' : 'Sample match';
  String onboardingDemoMatch(String name, int pct) => isTr
      ? '$name · %$pct uyum'
      : '$name · $pct% match';

  String get mealPlan => isTr ? 'Plan' : 'Plan';
  String get mealPlanTitle => isTr ? 'Haftalık plan' : 'Weekly plan';
  String get shoppingList => isTr ? 'Alışveriş' : 'Shopping';
  String get shoppingListTitle =>
      isTr ? 'Alışveriş listesi' : 'Shopping list';
  String get addToMealPlan =>
      isTr ? 'Haftalık plana ekle' : 'Add to meal plan';
  String get planEmptyHint => isTr
      ? 'Tarif detayından “Haftalık plana ekle”ye bas, veya favorilerden seç.'
      : 'Open a recipe and tap “Add to meal plan”, or pick from favorites.';
  String get browseRecipes =>
      isTr ? 'Tariflere git' : 'Browse recipes';
  String get addFromFavorites =>
      isTr ? 'Favorilerden ekle' : 'Add from favorites';
  String get noFavoritesForPlan => isTr
      ? 'Önce favorilere tarif ekle.'
      : 'Save some favorites first.';
  String get pickMealForPlan =>
      isTr ? 'Plana tarif seç' : 'Pick a recipe for the plan';
  String get previousWeek => isTr ? 'Önceki hafta' : 'Previous week';
  String get nextWeek => isTr ? 'Sonraki hafta' : 'Next week';
  String get addMeal => isTr ? 'Öğün ekle' : 'Add meal';
  String get changeMealSlot => isTr ? 'Öğünü değiştir' : 'Change meal';
  String get removeFromPlan => isTr ? 'Plandan çıkar' : 'Remove from plan';
  String weekdayShort(int weekday) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const tr = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    final index = (weekday - 1).clamp(0, 6);
    return isTr ? tr[index] : en[index];
  }

  String weekRangeLabel(DateTime start, DateTime end) {
    if (isTr) {
      return '${start.day}.${start.month} – ${end.day}.${end.month}';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    if (start.month == end.month) {
      return '${months[start.month - 1]} ${start.day} – ${end.day}';
    }
    return '${months[start.month - 1]} ${start.day} – ${months[end.month - 1]} ${end.day}';
  }

  String get cookToday => isTr ? 'Bugün pişir' : 'Cook today';
  String get cookTodayHint => isTr
      ? 'Mutfağına en uygun tarif'
      : 'Best match for your pantry';
  String get recentlyViewed =>
      isTr ? 'Son bakılanlar' : 'Recently viewed';
  String get expiringTodayBanner =>
      isTr ? 'Bugün bozulacak' : 'Expires today';
  String get expiringHomeBanner =>
      isTr ? 'Yakında bitecek malzemeler' : 'Expiring soon';
  String get lowStockBanner =>
      isTr ? 'Stok düşük' : 'Low stock';
  String get stockConsumed =>
      isTr ? 'Stok güncellendi' : 'Pantry updated';
  String consumedSummary(int n, int shop) => isTr
      ? '$n malzeme düşüldü'
          '${shop > 0 ? ', $shop eksik alışverişe eklendi' : ''}'
      : '$n item(s) deducted'
          '${shop > 0 ? ', $shop missing added to shopping' : ''}';
  String get skipConsume =>
      isTr ? 'Stok düşürme' : 'Skip stock update';
  String get confirmConsume =>
      isTr ? 'Stoku düş ve bitir' : 'Deduct & finish';
  String get consumeTitle =>
      isTr ? 'Pişirme tamamlandı' : 'Cooking finished';
  String get consumeBody => isTr
      ? 'Kullanılan malzemeler mutfaktan düşülsün mü? Eksikler alışveriş listesine eklenir.'
      : 'Deduct used ingredients from pantry? Missing items go to the shopping list.';
  String get rateRecipe => isTr ? 'Tarifi puanla' : 'Rate recipe';
  String get cookedHistory =>
      isTr ? 'Pişirme geçmişi' : 'Cooked history';
  String cookedTimes(int n) =>
      isTr ? '$n kez pişirildi' : 'Cooked $n time(s)';
  String get noCookHistory =>
      isTr ? 'Henüz pişirme yok' : 'No cooks yet';
  String get addMissingOneTap =>
      isTr ? 'Eksikleri listeye ekle' : 'Add missing to list';
  String missingFromPlan(int n) => isTr
      ? '$n eksik malzeme eklendi'
      : 'Added $n missing item(s)';
  String get noMissingFromPlan => isTr
      ? 'Eksik malzeme yok — mutfak yeterli'
      : 'Nothing missing — pantry covers the plan';
  String get substituted => isTr ? 'Alternatifle' : 'Substituted';
  String get bulkEditQty =>
      isTr ? 'Toplu miktar' : 'Bulk edit qty';
  String get scanBarcode =>
      isTr ? 'Barkod gir' : 'Enter barcode';
  String get barcodeHint => isTr
      ? 'Barkod numarası yaz (demo ürünler desteklenir)'
      : 'Type a barcode (demo products supported)';
  String get barcodeNotFound =>
      isTr ? 'Barkod bulunamadı' : 'Barcode not found';
  String get copyNextWeek =>
      isTr ? 'Haftayı kopyala' : 'Copy to next week';
  String copiedMeals(int n) =>
      isTr ? '$n öğün kopyalandı' : 'Copied $n meals';
  String get sharePlan => isTr ? 'Planı paylaş' : 'Share plan';
  String get shareShopping =>
      isTr ? 'Listeyi paylaş' : 'Share list';
  String get sortNewest => isTr ? 'En yeni' : 'Newest';
  String get sortLeastUsed =>
      isTr ? 'Az bakılan' : 'Least opened';
  String get collections => isTr ? 'Koleksiyonlar' : 'Collections';
  String get newCollection =>
      isTr ? 'Yeni koleksiyon' : 'New collection';
  String get addToCollection =>
      isTr ? 'Koleksiyona ekle' : 'Add to collection';
  String get notifications =>
      isTr ? 'Bildirimler' : 'Notifications';
  String get notifyExpiry =>
      isTr ? 'SKT uyarıları' : 'Expiry alerts';
  String get notifyPlan =>
      isTr ? 'Plan hatırlatmaları' : 'Plan reminders';
  String get notifyLowStock =>
      isTr ? 'Düşük stok uyarıları' : 'Low stock alerts';
  String get dietPrefs =>
      isTr ? 'Diyet tercihleri' : 'Diet preferences';
  String get dietPrefsHint => isTr
      ? 'Home filtrelerine varsayılan olarak uygulanır.'
      : 'Applied as Home filter defaults.';
  String get defaultCuisine =>
      isTr ? 'Varsayılan mutfak' : 'Default cuisine';
  String get defaultCuisineHint => isTr
      ? 'Ana sayfada başlangıç mutfağı olarak kullanılır.'
      : 'Used as the starting cuisine on Home.';
  String get yourKitchen => isTr ? 'Mutfağın özeti' : 'Your kitchen';
  String get quickAccess => isTr ? 'Hızlı erişim' : 'Quick access';
  String get preferenceSummary =>
      isTr ? 'Tercih özeti' : 'Preference summary';
  String get noCollectionsYet =>
      isTr ? 'Henüz koleksiyon yok' : 'No collections yet';
  String get noRecentYet =>
      isTr ? 'Henüz bakılan tarif yok' : 'No recipes viewed yet';
  String get thisWeek => isTr ? 'Bu hafta' : 'This week';
  String get recipesOpened =>
      isTr ? 'Açılan tarif' : 'Opened';
  String collectionCount(int n) =>
      isTr ? '$n tarif' : '$n recipes';
  String get servings => isTr ? 'Porsiyon' : 'Servings';
  String get addToThisWeek =>
      isTr ? 'Bu haftaya ekle' : 'Add to this week';
  String get storeSection => isTr ? 'Reyon' : 'Aisle';
  String get shoppingEmptySections => isTr
      ? 'Liste boş — bölümler burada görünür.'
      : 'List is empty — aisles appear here.';

  String get dashboard => isTr ? 'Panel' : 'Dashboard';
  String get myPantry => isTr ? 'Mutfağım' : 'My Pantry';
  String get discoverRecipes =>
      isTr ? 'Tarif keşfet' : 'Discover Recipes';
  String get mealPlanner => isTr ? 'Öğün planı' : 'Meal Planner';
  String get aiAssistant => isTr ? 'AI Asistan' : 'AI Assistant';
  String get profileAndSettings =>
      isTr ? 'Profil ve ayarlar' : 'Profile and Settings';
  String get profileSettingsHint => isTr
      ? 'Hesap, görünüm ve mutfak tercihlerini yönet.'
      : 'Manage your account, appearance, and kitchen preferences.';
  String get account => isTr ? 'Hesap' : 'Account';
  String get appearance => isTr ? 'Görünüm' : 'Appearance';
  String get activity => isTr ? 'Aktivite' : 'Activity';
  String get collapseSidebar =>
      isTr ? 'Menüyü daralt' : 'Collapse sidebar';
  String get expandSidebar => isTr ? 'Menüyü aç' : 'Expand sidebar';
  String get collapseAssistant =>
      isTr ? 'Asistanı gizle' : 'Collapse assistant';
  String get expandAssistant =>
      isTr ? 'Asistanı göster' : 'Expand assistant';
  String get openAssistant =>
      isTr ? 'Asistanı tam ekran aç' : 'Open assistant';
  String get kitchenWorkspace =>
      isTr ? 'Mutfak çalışma alanı' : 'Kitchen workspace';
  String get totalPantryIngredients =>
      isTr ? 'Mutfak malzemesi' : 'Pantry ingredients';
  String get availableRecipes =>
      isTr ? 'Mevcut tarifler' : 'Available recipes';
  String get favoriteRecipes =>
      isTr ? 'Favori tarifler' : 'Favorite recipes';
  String get upcomingMealPlans =>
      isTr ? 'Yaklaşan öğünler' : 'Upcoming meal plans';
  String get pantryManagement =>
      isTr ? 'Mutfak yönetimi' : 'Pantry management';
  String get pantryManagementHint => isTr
      ? 'Malzemeleri ekle, tara ve stokları güncelle.'
      : 'Add, scan, and update the ingredients you have.';
  String get recipeDiscovery =>
      isTr ? 'Tarif keşfi' : 'Recipe discovery';
  String get recipeDiscoveryHint => isTr
      ? 'Mutfağına uyan tarifleri fotoğraflarıyla incele.'
      : 'Browse recipes that match your pantry, with photography.';
  String get mealPlanning => isTr ? 'Öğün planlama' : 'Meal planning';
  String get mealPlanningHint => isTr
      ? 'Haftalık öğünlerini düzenle ve alışverişi hazırla.'
      : 'Organize the week and prepare the shopping list.';
  String get viewAllRecipes =>
      isTr ? 'Tüm tarifler' : 'View all recipes';
  String get addToFavorites =>
      isTr ? 'Favorilere ekle' : 'Add to favorites';
  String get dishes3d => isTr ? '3D Yemekler' : '3D Dishes';
  String get dishes3dHint => isTr
      ? 'FoodsJS eşlemesi olan tarifleri aç. Görselleştirme yalnızca seçince yüklenir.'
      : 'Open recipes with a FoodsJS mapping. The visualization loads only when you choose a dish.';
  String get exploreDishes3d =>
      isTr ? 'Yemekleri 3D keşfet' : 'Explore Dishes in 3D';
  String get exploreDishes3dHint => isTr
      ? 'Eşleşen tabakları fotoğraflarıyla gör, sonra 3D aç.'
      : 'Browse mapped dishes with photography, then open them in 3D.';
  String get viewAll3dDishes =>
      isTr ? 'Tüm 3D yemekler' : 'View all 3D dishes';
  String get no3dDishes =>
      isTr ? '3D yemek bulunamadı' : 'No 3D dishes found';
  String get no3dDishesHint => isTr
      ? 'FoodsJS eşlemesi olan tarifler burada görünür.'
      : 'Recipes with a FoodsJS mapping appear here.';
  String get exact3dMatch => isTr ? 'Tam eşleşme' : 'Exact match';
  String get approximate3dMatch =>
      isTr ? 'Yaklaşık eşleşme' : 'Approximate match';
  String get dishes3dManagementHint => isTr
      ? 'FoodsJS ile eşleşen tarifleri 3D görüntüle.'
      : 'View FoodsJS-mapped recipes in 3D.';
  String kitchenOverviewMessage({
    required int pantryCount,
    required int recipeCount,
    required bool recipesReady,
  }) {
    if (isTr) {
      if (pantryCount == 0) {
        return 'Mutfağın henüz boş. Malzeme ekleyerek tarif eşleşmelerini başlatabilirsin.';
      }
      if (!recipesReady) {
        return 'Mutfağında $pantryCount malzeme var. Tarifler yükleniyor.';
      }
      return 'Mutfağında $pantryCount malzeme var. Şu an $recipeCount tarif önerisi hazır.';
    }
    if (pantryCount == 0) {
      return 'Your pantry is empty. Add ingredients to start matching recipes.';
    }
    if (!recipesReady) {
      return 'You have $pantryCount ingredients in the pantry. Recipes are loading.';
    }
    return 'You have $pantryCount ingredients in the pantry, with $recipeCount recipe suggestions ready.';
  }


  String get addedToMealPlan =>
      isTr ? 'Plana eklendi' : 'Added to meal plan';
  String get addMissingToShopping =>
      isTr ? 'Eksikleri alışverişe ekle' : 'Add missing to shopping';
  String get addedToShopping =>
      isTr ? 'Alışveriş listesine eklendi' : 'Added to shopping list';
  String get shoppingEmpty =>
      isTr ? 'Liste boş' : 'List is empty';
  String get shoppingEmptyHint => isTr
      ? 'Tarif detayından eksik malzemeleri ekle.'
      : 'Add missing items from a recipe detail.';
  String get shoppingHint => isTr
      ? 'Eksikleri tariflerden ekle veya malzemeyi elle yaz.'
      : 'Add missing items from recipes, or type an ingredient.';
  String get addShoppingItem =>
      isTr ? 'Malzeme ekle' : 'Add ingredient';
  String get shoppingItemName =>
      isTr ? 'Malzeme adı' : 'Ingredient name';
  String get shoppingUnit => isTr ? 'Birim' : 'Unit';
  String get alreadyOnShoppingList => isTr
      ? 'Bu malzeme zaten listede.'
      : 'This ingredient is already on the list.';
  String get restoredToShopping => isTr
      ? 'Malzeme yeniden alınacaklara alındı.'
      : 'Ingredient moved back to the to-buy list.';
  String shoppingAddedCount(int n) => isTr
      ? (n == 1 ? '1 malzeme eklendi' : '$n malzeme eklendi')
      : (n == 1 ? 'Added 1 item' : 'Added $n items');
  String get removedFromShopping =>
      isTr ? 'Listeden çıkarıldı' : 'Removed from the list';
  String get markedPurchased =>
      isTr ? 'Alındı olarak işaretlendi' : 'Marked as purchased';
  String get markedUnpurchased =>
      isTr ? 'Alınmadı olarak işaretlendi' : 'Marked as not purchased';
  String shoppingRemaining(int n) =>
      isTr ? '$n alınacak' : '$n to buy';
  String shoppingPurchased(int n) =>
      isTr ? '$n alındı' : '$n purchased';
  String get shoppingNeedName =>
      isTr ? 'Malzeme adı gerekli.' : 'Enter an ingredient name.';
  String get clearChecked =>
      isTr ? 'İşaretlenenleri sil' : 'Clear checked';
  String get planEmptyDay =>
      isTr ? 'Bu gün için plan yok' : 'Nothing planned';
  String get breakfast => isTr ? 'Kahvaltı' : 'Breakfast';
  String get lunch => isTr ? 'Öğle' : 'Lunch';
  String get dinner => isTr ? 'Akşam' : 'Dinner';
  String get filters => isTr ? 'Filtreler' : 'Filters';
  String get prepTime => isTr ? 'Süre' : 'Time';
  String get difficulty => isTr ? 'Zorluk' : 'Difficulty';
  String get vegetarian => isTr ? 'Vejetaryen' : 'Vegetarian';
  String get allergens => isTr ? 'Alerjen hariç' : 'Exclude allergens';
  String get under30min => isTr ? '< 30 dk' : '< 30 min';
  String get under60min => isTr ? '< 60 dk' : '< 60 min';
  String get over60min => isTr ? '60+ dk' : '60+ min';
  String get easy => isTr ? 'Kolay' : 'Easy';
  String get medium => isTr ? 'Orta' : 'Medium';
  String get hard => isTr ? 'Zor' : 'Hard';
  String get dairyAllergen => isTr ? 'Süt' : 'Dairy';
  String get eggAllergen => isTr ? 'Yumurta' : 'Egg';
  String get glutenAllergen => 'Gluten';
  String get nutAllergen => isTr ? 'Kuruyemiş' : 'Nuts';
  String get shellfishAllergen => isTr ? 'Kabuklu' : 'Shellfish';
  String get soyAllergen => isTr ? 'Soya' : 'Soy';
  String get clearFilters =>
      isTr ? 'Filtreleri temizle' : 'Clear filters';
  String get tags => isTr ? 'Etiketler' : 'Tags';
  String get addTag => isTr ? 'Etiket ekle' : 'Add tag';
  String get allTags => isTr ? 'Tüm etiketler' : 'All tags';
  String get untagged => isTr ? 'Etiketsiz' : 'Untagged';
  String minutesShort(int n) => isTr ? '$n dk' : '$n min';
  String caloriesShort(int n) => '~$n kcal';
  String get openRecipe => isTr ? 'Tarifi aç' : 'Open recipe';
  String get cookNowFromChat =>
      isTr ? 'Şimdi pişir' : 'Cook now';
  String get saveFavoriteFromChat =>
      isTr ? 'Favoriye ekle' : 'Save favorite';
  String get searchingRecipe =>
      isTr ? 'Tarif aranıyor...' : 'Searching recipe...';
  String get pickDay => isTr ? 'Gün seç' : 'Pick a day';
  String get pickSlot => isTr ? 'Öğün seç' : 'Pick a meal';
  String get generateShoppingFromPlan => isTr
      ? 'Plandan alışveriş listesi'
      : 'Shopping from plan';

  String get expiryDate => isTr ? 'Son kullanma' : 'Expiry';
  String get setExpiry => isTr ? 'SKT ayarla' : 'Set expiry';
  String get noExpiry => isTr ? 'SKT yok' : 'No expiry';
  String get editStock => isTr ? 'Stok düzenle' : 'Edit stock';
  String get expired => isTr ? 'Süresi geçti' : 'Expired';
  String expiresInDays(int n) => isTr
      ? (n == 0 ? 'Bugün bitiyor' : '$n gün kaldı')
      : (n == 0 ? 'Expires today' : '$n days left');
  String get expiringSoonBanner => isTr
      ? 'Yakında bitecek / geçmiş malzemeler'
      : 'Expiring or expired items';
  String get moveToPantry =>
      isTr ? 'Mutfağa taşı' : 'Move to pantry';
  String get moveAllToPantry =>
      isTr ? 'Tümünü mutfağa taşı' : 'Move all to pantry';
  String movedToPantryCount(int n) =>
      isTr ? '$n malzeme mutfağa eklendi' : 'Moved $n item(s) to pantry';
  String get cookMode => isTr ? 'Pişirme modu' : 'Cook mode';
  String get startCookMode =>
      isTr ? 'Adım adım pişir' : 'Start step-by-step';
  String get nextStep => isTr ? 'Sonraki adım' : 'Next step';
  String get prevStep => isTr ? 'Önceki adım' : 'Previous';
  String get finishCooking => isTr ? 'Bitir' : 'Finish';
  String get startTimer => isTr ? 'Zamanlayıcı' : 'Start timer';
  String get timerDone => isTr ? 'Süre doldu!' : 'Timer done!';
  String stepOf(int current, int total) =>
      isTr ? 'Adım $current / $total' : 'Step $current of $total';
  String get substitutes =>
      isTr ? 'Alternatif malzemeler' : 'Substitutes';
  String get substitutesHint => isTr
      ? 'Eksik veya değiştirmek istediğin malzemeler için öneriler.'
      : 'Ideas if you need to swap an ingredient.';
  String get noSubstitutes =>
      isTr ? 'Bu tarif için kayıtlı alternatif yok.' : 'No substitutes listed.';
  String get cookingProgress =>
      isTr ? 'Hazırlanış ilerlemesi' : 'Cooking progress';
  String stepsDone(int done, int total) =>
      isTr ? '$done / $total adım' : '$done / $total steps';
  String get markStepDone => isTr ? 'Tamamlandı' : 'Done';

  String get all => isTr ? 'Tümü' : 'All';
  String get cuisine => isTr ? 'Mutfak' : 'Cuisine';
  String get vegetable => isTr ? 'Sebze' : 'Vegetable';
  String get fruit => isTr ? 'Meyve' : 'Fruit';
  String get meat => isTr ? 'Et' : 'Meat';
  String get dairy => isTr ? 'Süt' : 'Dairy';
  String get grain => isTr ? 'Tahıl' : 'Grain';
  String get spice => isTr ? 'Baharat' : 'Spice';
  String get other => isTr ? 'Diğer' : 'Other';

  String categoryLabel(String key) {
    switch (key) {
      case 'All':
        return all;
      case 'Vegetable':
        return vegetable;
      case 'Fruit':
        return fruit;
      case 'Meat':
        return meat;
      case 'Dairy':
        return dairy;
      case 'Grain':
        return grain;
      case 'Spice':
        return spice;
      case 'Other':
        return other;
      default:
        return key;
    }
  }

  /// Friendly labels for MealDB area / cuisine keys.
  String areaLabel(String key) {
    if (key == 'All') return all;
    if (isTr) {
      switch (key) {
        case 'Turkish':
          return 'Türk';
        case 'Italian':
          return 'İtalyan';
        case 'Japanese':
          return 'Japon';
        case 'United States':
          return 'ABD';
        case 'Chinese':
          return 'Çin';
        case 'Thai':
          return 'Tayland';
        case 'Mexican':
          return 'Meksika';
        case 'Indian':
        case 'India':
          return 'Hint';
        case 'France':
        case 'French':
          return 'Fransız';
        case 'British':
          return 'İngiliz';
        case 'Spanish':
          return 'İspanyol';
        case 'Greek':
          return 'Yunan';
        case 'Moroccan':
          return 'Fas';
        case 'Vietnamese':
          return 'Vietnam';
        case 'Canadian':
          return 'Kanada';
        case 'Jamaican':
          return 'Jamaika';
        case 'Polish':
          return 'Polonya';
        case 'Portuguese':
          return 'Portekiz';
        case 'Egyptian':
          return 'Mısır';
        case 'Irish':
          return 'İrlanda';
        case 'Filipino':
          return 'Filipin';
        case 'Malaysian':
          return 'Malezya';
        case 'Russian':
          return 'Rus';
        case 'Ukrainian':
          return 'Ukrayna';
        case 'Tunisian':
          return 'Tunus';
        case 'Croatian':
          return 'Hırvat';
        case 'Kenyan':
          return 'Kenya';
        case 'Australian':
          return 'Avustralya';
        case 'Netherlands':
        case 'Dutch':
          return 'Hollanda';
        case 'Norway':
          return 'Norveç';
        case 'Argentina':
          return 'Arjantin';
        case 'Algerian':
          return 'Cezayir';
        case 'Saudi Arabian':
          return 'Suudi';
        case 'Venezuela':
          return 'Venezuela';
        case 'Uruguayan':
          return 'Uruguay';
        case 'Syrian':
          return 'Suriye';
        case 'Slovakia':
          return 'Slovakya';
        default:
          return key;
      }
    }
    switch (key) {
      case 'United States':
        return 'USA';
      case 'France':
        return 'French';
      case 'India':
        return 'Indian';
      case 'Netherlands':
        return 'Dutch';
      case 'Norway':
        return 'Norwegian';
      case 'Argentina':
        return 'Argentine';
      case 'Saudi Arabian':
        return 'Saudi';
      default:
        return key;
    }
  }
}
