import 'package:cloud_firestore/cloud_firestore.dart';

class DishHistoryModel {
  final String id;
  final String dishId;
  final String userId;
  final String userName;
  final String action;
  final String description;
  final DateTime? createdAt;

  DishHistoryModel({
    required this.id,
    required this.dishId,
    required this.userId,
    required this.userName,
    required this.action,
    required this.description,
    this.createdAt,
  });

  factory DishHistoryModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return DishHistoryModel(
      id: snapshot.id,
      dishId: data['dish_id'] ?? '',
      userId: data['user_id'] ?? '',
      userName: data['user_name'] ?? '',
      action: data['action'] ?? '',
      description: data['description'] ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'dish_id': dishId,
      'user_id': userId,
      'user_name': userName,
      'action': action,
      'description': description,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
