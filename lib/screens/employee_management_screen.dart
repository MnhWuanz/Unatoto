import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

class EmployeeManagementScreen extends StatefulWidget {
  const EmployeeManagementScreen({super.key});

  @override
  State<EmployeeManagementScreen> createState() => _EmployeeManagementScreenState();
}

class _EmployeeManagementScreenState extends State<EmployeeManagementScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Reset password dialog
  void _showResetPasswordDialog(UserModel user) {
    final passwordController = TextEditingController();
    const primaryColor = Color(0xFFFF6B00);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.key_rounded, color: primaryColor),
              SizedBox(width: 8),
              Text('Đặt lại mật khẩu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tài khoản: ${user.fullName} (${user.username})', style: const TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Mật khẩu mới *',
                  filled: true,
                  fillColor: const Color(0xFFF3F4F5),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final pass = passwordController.text.trim();
                if (pass.isEmpty) return;

                await _authService.resetPassword(user.id, pass);

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã đặt lại mật khẩu thành công!'),
                      backgroundColor: Color(0xFF4CAF50),
                    ),
                  );
                }
              },
              child: const Text('Đồng ý'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final bool isAdmin = _authService.isAdmin;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Quản Lý Nhân Viên', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF191C1D),
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/home');
            }
          },
        ),
      ),
      body: Column(
        children: [
          // Search & Filter header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val.trim().toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm nhân viên theo tên...',
                      prefixIcon: const Icon(Icons.search_rounded, color: primaryColor),
                      filled: true,
                      fillColor: const Color(0xFFF3F4F5),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.tune_rounded, color: Colors.grey),
                    onPressed: () {
                      // Filter options
                    },
                  ),
                ),
              ],
            ),
          ),

          // Employees stream list
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _authService.getUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: primaryColor));
                }

                List<UserModel> users = snapshot.data ?? [];

                if (_searchQuery.isNotEmpty) {
                  users = users.where((u) {
                    return u.fullName.toLowerCase().contains(_searchQuery) ||
                        u.username.toLowerCase().contains(_searchQuery);
                  }).toList();
                }

                if (users.isEmpty) {
                  return const Center(
                    child: Text('Không tìm thấy tài khoản nhân viên nào', style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final String initials = user.fullName.isNotEmpty
                        ? user.fullName.split(' ').map((e) => e[0]).take(2).join().toUpperCase()
                        : 'NV';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade100),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            // Avatar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(25),
                              child: user.avatar.isNotEmpty
                                  ? Image.network(user.avatar, width: 50, height: 50, fit: BoxFit.cover)
                                  : Container(
                                      width: 50,
                                      height: 50,
                                      color: primaryColor.withAlpha(20),
                                      child: Center(
                                        child: Text(
                                          initials,
                                          style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 14),

                            // Personal detail column
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.fullName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF191C1D)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'mã_nv: #${user.id.substring(0, 4)}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 8),

                                  // Badge pills: Role + Active Status
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: user.role == UserRole.admin ? const Color(0xFFFFF3EC) : Colors.grey.shade100,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          user.role.toName(),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: user.role == UserRole.admin ? primaryColor : Colors.black87,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: user.isActive ? const Color(0xFFE2F6E3) : const Color(0xFFFFEBEE),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 5,
                                              height: 5,
                                              decoration: BoxDecoration(
                                                color: user.isActive ? Colors.green : Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              user.isActive ? 'Đang hoạt động' : 'Tạm khóa',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: user.isActive ? Colors.green : Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Actions
                            Row(
                              children: [
                                if (isAdmin)
                                  IconButton(
                                    icon: const Icon(Icons.key_rounded, color: Colors.grey, size: 20),
                                    onPressed: () => _showResetPasswordDialog(user),
                                    tooltip: 'Reset mật khẩu',
                                  ),
                                IconButton(
                                  icon: Icon(
                                    isAdmin ? Icons.edit_outlined : Icons.visibility_outlined,
                                    color: isAdmin ? Colors.blueAccent : Colors.grey,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    Navigator.pushNamed(context, '/add-edit-employee', arguments: user);
                                  },
                                  tooltip: isAdmin ? 'Sửa thông tin' : 'Xem chi tiết',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              backgroundColor: primaryColor,
              onPressed: () {
                Navigator.pushNamed(context, '/add-edit-employee');
              },
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }
}

