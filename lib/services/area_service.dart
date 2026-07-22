import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/area_model.dart';

class AreaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Lấy danh sách tất cả khu vực, sắp xếp theo sort_order
  Stream<List<AreaModel>> getAreas() {
    return _firestore
        .collection('areas')
        .orderBy('sort_order', descending: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => AreaModel.fromFirestore(doc)).toList(),
        );
  }

  // Đếm số món ăn thuộc 1 khu vực
  Future<int> countDishesByArea(String areaId) async {
    final query = await _firestore
        .collection('dishes')
        .where('is_active', isEqualTo: true)
        .where('area_ids', arrayContains: areaId)
        .count()
        .get();
    return query.count ?? 0;
  }

  // Tạo hoặc cập nhật 5 khu vực (Saido 1, Sashimi, Saido 2, Nướng, Công thức)
  Future<void> seedDefaultAreas() async {
    final defaultAreas = [
      {
        'name': 'Saido 1',
        'sort_order': 1,
        'image':
            'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?w=600',
      },
      {
        'name': 'Sashimi',
        'sort_order': 2,
        'image':
            'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=600',
      },
      {
        'name': 'Saido 2',
        'sort_order': 3,
        'image':
            'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600',
      },
      {
        'name': 'Nướng',
        'sort_order': 4,
        'image':
            'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=600',
      },
    ];

    final existing = await _firestore.collection('areas').get();

    // Xóa khu vực 'Công thức' hoặc 'Chuẩn bị đồ' nếu có trong Firestore (vì nó không phải là quầy chế biến)
    for (final doc in existing.docs) {
      final name = doc.data()['name'] as String?;
      if (name == 'Chuẩn bị đồ' || name == 'Công thức') {
        await doc.reference.delete();
      }
    }

    if (existing.docs.isEmpty) {
      final batch = _firestore.batch();
      for (final area in defaultAreas) {
        batch.set(_firestore.collection('areas').doc(), area);
      }
      await batch.commit();
    } else {
      final existingNames = existing.docs
          .where((d) => d.data()['name'] != 'Chuẩn bị đồ' && d.data()['name'] != 'Công thức')
          .map((d) => d.data()['name'] as String? ?? '')
          .toList();

      for (final defaultArea in defaultAreas) {
        final name = defaultArea['name'] as String;
        if (!existingNames.contains(name)) {
          await _firestore.collection('areas').add(defaultArea);
        }
      }
    }
  }
}
