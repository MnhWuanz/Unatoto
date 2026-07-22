import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // User hiện tại đang đăng nhập (lưu trong bộ nhớ)
  static UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;
  bool get isAdmin => _currentUser?.role == UserRole.admin;

  // Kiểm tra tài khoản hiện tại có quyền xem phân khu hay không
  bool canAccessArea(String areaId) {
    if (_currentUser == null) return false;
    if (_currentUser!.role == UserRole.admin) return true;
    if (areaId == 'all') return true;
    return _currentUser!.accessAreas.contains(areaId);
  }

  // Hash mật khẩu bằng SHA-256
  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  // Đăng nhập: tìm username trong Firestore, so sánh password hash
  Future<UserModel?> login(String username, String password) async {
    final query = await _firestore
        .collection('users')
        .where('username', isEqualTo: username)
        .where('is_active', isEqualTo: true)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    final storedPassword = doc.data()['password'] ?? '';
    final hashedInput = _hashPassword(password);

    if (storedPassword != hashedInput) return null;

    _currentUser = UserModel.fromFirestore(doc);
    return _currentUser;
  }

  // Đăng xuất
  void logout() {
    _currentUser = null;
  }

  // Lấy danh sách tất cả tài khoản/nhân viên
  Stream<List<UserModel>> getUsers() {
    return _firestore
        .collection('users')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList());
  }

  // Tạo tài khoản/nhân viên mới
  Future<void> createUser({
    required String username,
    required String password,
    required String fullName,
    required UserRole role,
    required bool isActive,
    String avatar = '',
    List<String> accessAreas = const [],
  }) async {
    await _firestore.collection('users').add({
      'username': username,
      'password': _hashPassword(password),
      'full_name': fullName,
      'role': role.toName(),
      'is_active': isActive,
      'avatar': avatar,
      'access_areas': accessAreas,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Cập nhật tài khoản/nhân viên
  Future<void> updateUser({
    required String userId,
    required String fullName,
    required UserRole role,
    required bool isActive,
    String? password,
    String avatar = '',
    List<String> accessAreas = const [],
  }) async {
    final Map<String, dynamic> updates = {
      'full_name': fullName,
      'role': role.toName(),
      'is_active': isActive,
      'avatar': avatar,
      'access_areas': accessAreas,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (password != null && password.trim().isNotEmpty) {
      updates['password'] = _hashPassword(password);
    }
    await _firestore.collection('users').doc(userId).update(updates);
  }

  // Đổi mật khẩu nhanh (Reset Password)
  Future<void> resetPassword(String userId, String newPassword) async {
    await _firestore.collection('users').doc(userId).update({
      'password': _hashPassword(newPassword),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Xóa tài khoản (xóa mềm hoặc xóa cứng, ở đây dùng xóa cứng)
  Future<void> deleteUser(String userId) async {
    await _firestore.collection('users').doc(userId).delete();
  }

  // Tạo tài khoản admin mặc định nếu chưa có user nào
  Future<void> seedDefaultAdmin() async {
    final existing = await _firestore
        .collection('users')
        .where('username', isEqualTo: 'admin')
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) return;

    await _firestore.collection('users').add({
      'username': 'admin',
      'password': _hashPassword('admin123'),
      'full_name': 'Quản trị viên',
      'role': 'ADMIN',
      'is_active': true,
      'avatar': '',
      'access_areas': ['Recipe Database', 'Inventory Management', 'Financial Reports'],
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
}


