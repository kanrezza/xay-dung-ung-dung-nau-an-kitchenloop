import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';
import 'package:btl_ltdd/features/recipes/models/ingredient.dart';
import 'package:btl_ltdd/features/recipes/models/recipe.dart';
import 'package:btl_ltdd/features/recipes/models/recipe_step.dart';
import 'package:btl_ltdd/features/stats/data/kitchen_log_repository.dart';
import 'package:btl_ltdd/features/stats/providers/kitchen_log_provider.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryPrefs implements StatsPrefs {
  double? value;
  @override
  Future<double?> loadEatOutPrice() async => value;
  @override
  Future<void> saveEatOutPrice(double price) async => value = price;
}

void main() {
  late FakeFirebaseFirestore db;
  late KitchenLogProvider provider;
  late MemoryPrefs prefs;
  var now = DateTime(2026, 12, 10, 19);
  var n = 0;

  final recipe = Recipe(
    id: 'tc',
    ownerId: 'an',
    title: 'Trứng chiên',
    baseServings: 1,
    ingredients: const [Ingredient(id: 'a', name: 'trứng', quantity: 2, unit: 'quả', price: 7000, kcal: 150)],
    steps: const [RecipeStep(id: 's', order: 1, text: 'Chiên')],
  );

  setUp(() async {
    db = FakeFirebaseFirestore();
    prefs = MemoryPrefs()..value = 40000;
    final repo = FirestoreKitchenLogRepository(firestore: db, auth: MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'an')));
    provider = KitchenLogProvider(repository: repo, prefs: prefs, now: () => now, newId: () => 'e${n++}')..ensureListening();
    await pumpEventQueue();
  });

  tearDown(() => provider.dispose());

  test('ghi bữa đã nấu vào kitchenLogs/{uid}/entries; thống kê tuần tính lại', () async {
    expect(provider.eatOutPrice, 40000, reason: 'đọc giá ăn ngoài đã lưu trên máy');
    expect(await provider.logCooked(recipe, 3, rescued: 1), isTrue);
    await pumpEventQueue();
    final docs = (await db.collection('kitchenLogs').doc('an').collection('entries').get()).docs;
    final data = docs.single.data();
    expect((data['ownerId'], data['kind'], data['day'], data['servings'], data['cost'], data['kcal'], data['rescued']),
        ('an', 'cooked', '2026-12-10', 3, 21000, 450, 1));
    expect(data['createdAt'], isNotNull);
    final s = provider.current;
    expect((s.meals, s.servings, s.saved), (1, 3, 3 * 40000 - 21000));
  });

  test('ghi đồ bỏ phí, xoá dòng ghi nhầm', () async {
    final milk = PantryItem(ingredient: const Ingredient(id: 'm', name: 'sữa', quantity: 1, unit: 'hộp'));
    await provider.logWaste(milk, 9000);
    await pumpEventQueue();
    expect((provider.current.wasteCount, provider.current.wasteCost), (1, 9000));
    await provider.delete(provider.viewedEntries.single.id);
    await pumpEventQueue();
    expect(provider.current.isEmpty, isTrue);
    expect((await db.collection('kitchenLogs').doc('an').collection('entries').get()).docs, isEmpty);
  });

  test('xem tuần trước; không đi quá tuần này; đổi giá ăn ngoài thì lưu trên máy', () async {
    await db.collection('kitchenLogs').doc('an').collection('entries').doc('old').set({
      'ownerId': 'an',
      'kind': 'cooked',
      'title': 'Canh chua',
      'day': '2026-12-02',
      'servings': 2,
      'cost': 30000,
      'rescued': 0,
    });
    provider.nextWeek();
    expect(provider.isThisWeek, isTrue);
    provider.previousWeek();
    await pumpEventQueue();
    expect(provider.weekStart, DateTime(2026, 11, 30));
    expect(provider.viewed.meals, 1);
    expect(provider.current.meals, 0);
    await provider.setEatOutPrice(50000);
    expect(prefs.value, 50000);
    expect(provider.viewed.saved, 2 * 50000 - 30000);
    await provider.setEatOutPrice(-1);
    expect(provider.eatOutPrice, 50000);
  });
}
