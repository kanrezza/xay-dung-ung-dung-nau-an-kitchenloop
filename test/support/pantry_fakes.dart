import 'dart:async';

import 'package:btl_ltdd/features/pantry/data/pantry_repository.dart';
import 'package:btl_ltdd/features/pantry/models/pantry_item.dart';

/// Tủ lạnh giả trong bộ nhớ (quyền được test riêng bằng rules trên emulator).
class FakePantryRepository implements PantryRepository {
  FakePantryRepository([this.state = const PantryState()]);

  PantryState state;
  final _changes = StreamController<PantryState>.broadcast();

  @override
  Stream<PantryState> watch() async* {
    yield state;
    yield* _changes.stream;
  }

  @override
  Future<void> save(PantryState next) async {
    state = next;
    _changes.add(next);
  }
}
