import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../recipes/data/recipe_exceptions.dart';
import '../../recipes/data/recipe_repository.dart' show settleWrite;
import '../../recipes/data/stream_utils.dart';
import '../models/pantry_item.dart';

/// Tủ lạnh (spec 011): một tài liệu `pantries/{uid}`, chỉ chủ tài khoản đọc/ghi (firestore.rules).
abstract class PantryRepository {
  Stream<PantryState> watch();
  Future<void> save(PantryState state);
}

class FirestorePantryRepository implements PantryRepository {
  FirestorePantryRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
    this.offlineGrace = const Duration(seconds: 2),
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Khi mất mạng, lần ghi nằm trong hàng đợi cục bộ; không chờ máy chủ quá lâu (xem settleWrite).
  final Duration offlineGrace;

  Stream<String?> _userIds() async* {
    yield _auth.currentUser?.uid;
    yield* _auth.authStateChanges().map((user) => user?.uid);
  }

  @override
  Stream<PantryState> watch() => switchMapStream<String?, PantryState>(_userIds().distinct(), (uid) {
        if (uid == null) return Stream.value(const PantryState());
        return _firestore
            .collection('pantries')
            .doc(uid)
            .snapshots(includeMetadataChanges: true)
            .map((snap) => PantryState.fromMap(snap.data(), isSyncing: snap.metadata.hasPendingWrites));
      });

  @override
  Future<void> save(PantryState state) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw NotSignedInException();
    final data = state.toMap(ownerId: uid)..['updatedAt'] = FieldValue.serverTimestamp();
    await settleWrite(_firestore.collection('pantries').doc(uid).set(data), offlineGrace);
  }
}
