import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../pantry/models/pantry_item.dart' show dateKey;
import '../../recipes/data/recipe_exceptions.dart';
import '../../recipes/data/recipe_repository.dart' show settleWrite;
import '../../recipes/data/stream_utils.dart';
import '../models/log_entry.dart';

/// Nhật ký bếp (spec 012): `kitchenLogs/{uid}/entries/{id}`, chỉ chủ tài khoản đọc/tạo/xoá (firestore.rules).
abstract class KitchenLogRepository {
  /// Các dòng có ngày trong khoảng [from]..[to] (tính cả hai đầu).
  Stream<List<LogEntry>> watchRange(DateTime from, DateTime to);
  Future<void> add(LogEntry entry);
  Future<void> delete(String id);
}

class FirestoreKitchenLogRepository implements KitchenLogRepository {
  FirestoreKitchenLogRepository({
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

  CollectionReference<Map<String, dynamic>> _entries(String uid) => _firestore.collection('kitchenLogs').doc(uid).collection('entries');

  String _uid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw NotSignedInException();
    return uid;
  }

  @override
  Stream<List<LogEntry>> watchRange(DateTime from, DateTime to) => switchMapStream<String?, List<LogEntry>>(_userIds().distinct(), (uid) {
        if (uid == null) return Stream.value(const []);
        return _entries(uid)
            .where('day', isGreaterThanOrEqualTo: dateKey(from))
            .where('day', isLessThanOrEqualTo: dateKey(to))
            .snapshots()
            .map((snap) => [
                  for (final d in snap.docs)
                    if (LogEntry.fromMap(d.id, d.data()) case final e?) e,
                ]);
      });

  @override
  Future<void> add(LogEntry entry) async {
    final data = entry.toMap(ownerId: _uid())..['createdAt'] = FieldValue.serverTimestamp();
    await settleWrite(_entries(_uid()).doc(entry.id).set(data), offlineGrace);
  }

  @override
  Future<void> delete(String id) => settleWrite(_entries(_uid()).doc(id).delete(), offlineGrace);
}

/// Cài đặt thống kê lưu trên máy (không đồng bộ): giá một suất ăn ngoài.
abstract class StatsPrefs {
  Future<double?> loadEatOutPrice();
  Future<void> saveEatOutPrice(double price);
}

class SharedStatsPrefs implements StatsPrefs {
  static const _key = 'stats.eatOutPrice';

  @override
  Future<double?> loadEatOutPrice() async => (await SharedPreferences.getInstance()).getDouble(_key);

  @override
  Future<void> saveEatOutPrice(double price) async => (await SharedPreferences.getInstance()).setDouble(_key, price);
}
