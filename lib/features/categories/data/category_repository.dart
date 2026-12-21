import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/seed.dart';

class CategoryException implements Exception {
  final String message;
  CategoryException(this.message);
  @override
  String toString() => message;
}

class CategoryRepository {
  final AppDatabase _db;
  CategoryRepository(this._db);

  /// Stream kategori per workspace, urut berdasarkan sortOrder lalu name.
  Stream<List<Category>> watchByWorkspace(
    String workspaceId, {
    String? type,
  }) {
    final q = _db.select(_db.categories)
      ..where((t) => t.workspaceId.equals(workspaceId));
    if (type != null) {
      q.where((t) => t.type.equals(type));
    }
    q.orderBy([
      (t) => OrderingTerm.asc(t.sortOrder),
      (t) => OrderingTerm.asc(t.name),
    ]);
    return q.watch();
  }

  Future<List<Category>> forWorkspace(
    String workspaceId, {
    String? type,
  }) async {
    await ensureCategoriesSeeded(_db, workspaceId);

    final q = _db.select(_db.categories)
      ..where((t) => t.workspaceId.equals(workspaceId));
    if (type != null) {
      q.where((t) => t.type.equals(type));
    }
    q.orderBy([
      (t) => OrderingTerm.asc(t.sortOrder),
      (t) => OrderingTerm.asc(t.name),
    ]);
    return q.get();
  }

  Future<String> create({
    required String workspaceId,
    required String name,
    required String type,
    String? icon,
    int? color,
  }) async {
    if (name.trim().isEmpty) {
      throw CategoryException('Nama kategori tidak boleh kosong');
    }
    final id = const Uuid().v4();
    await _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            id: id,
            workspaceId: workspaceId,
            name: name.trim(),
            type: type,
            icon: Value(icon),
            color: Value(color),
            isSystem: const Value(false),
            createdAt: DateTime.now(),
          ),
        );
    return id;
  }

  Future<void> update({
    required String id,
    required String name,
    String? icon,
    int? color,
  }) async {
    final existing = await (_db.select(_db.categories)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) {
      throw CategoryException('Kategori tidak ditemukan');
    }
    if (existing.isSystem) {
      throw CategoryException('Kategori sistem tidak bisa diubah');
    }
    await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name.trim()),
        icon: Value(icon),
        color: Value(color),
      ),
    );
  }

  /// Update sort_order seluruh kategori dalam satu batch setelah drag & drop.
  Future<void> updateSortOrders(List<Category> orderedList) async {
    await _db.batch((b) {
      for (var i = 0; i < orderedList.length; i++) {
        b.update(
          _db.categories,
          CategoriesCompanion(sortOrder: Value(i)),
          where: (t) => t.id.equals(orderedList[i].id),
        );
      }
    });
  }

  Future<void> delete(String id) async {
    final existing = await (_db.select(_db.categories)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (existing == null) return;
    if (existing.isSystem) {
      throw CategoryException('Kategori sistem tidak bisa dihapus');
    }
    await (_db.delete(_db.categories)..where((t) => t.id.equals(id))).go();
  }
}

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.read(appDatabaseProvider));
});