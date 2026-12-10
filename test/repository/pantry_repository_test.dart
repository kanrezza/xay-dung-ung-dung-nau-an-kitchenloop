import 'package:btl_ltdd/features/pantry/data/pantry_repository.dart';
import 'package:btl_ltdd/features/pantry/providers/pantry_provider.dart';
import 'package:btl_ltdd/features/planner/domain/shopping_builder.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late PantryProvider provider;
  var n = 0;

  setUp(() async {
    db = FakeFirebaseFirestore();
    final repo = FirestorePantryRepository(firestore: db, auth: MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'an')));
    provider = PantryProvider(repository: repo, now: () => DateTime(2026, 12, 10), newId: () => 'id${n++}')..ensureListening();
    await pumpEventQueue();
  });

  tearDown(() => provider.dispose());

  test('gõ nhanh lưu vào pantries/{uid}, gộp món trùng', () async {
    expect(await provider.addQuick('3 quả trứng'), isTrue);
    expect(await provider.addQuick('2 quả Trứng'), isTrue);
    await pumpEventQueue();
    final data = (await db.collection('pantries').doc('an').get()).data()!;
    expect(data['ownerId'], 'an');
    expect((data['items'] as List).single['quantity'], 5);
    expect(provider.items.single.name, 'trứng');
  });

  test('sửa và xoá một món', () async {
    await provider.addQuick('hành lá');
    await pumpEventQueue();
    final it = provider.items.single;
    await provider.upsert(it.copyWith(expiresOn: DateTime(2026, 12, 11)));
    await pumpEventQueue();
    expect(provider.expiringCount, 1);
    await provider.remove(it.id);
    await pumpEventQueue();
    expect(provider.isEmpty, isTrue);
  });

  test('đồ đã mua vào tủ đúng một lần', () async {
    const bought = [
      ShoppingItem(key: 'trung|qua', name: 'trứng', quantity: 4, unit: 'quả'),
      ShoppingItem(key: 'hanh|', name: 'hành lá'),
    ];
    expect(await provider.importFromShopping('2026-12-07', bought), 2);
    expect(await provider.importFromShopping('2026-12-07', bought), 0, reason: 'bấm lại không cộng thêm');
    await pumpEventQueue();
    expect(provider.items.firstWhere((i) => i.name == 'trứng').ingredient.quantity, 4);
    expect(provider.notImported('2026-12-14', bought), hasLength(2), reason: 'tuần khác là lần mua khác');
  });
}
