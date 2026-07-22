import 'package:flutter/material.dart';
import '../services/ingredient_service.dart';
import '../services/auth_service.dart';
import '../models/ingredient_model.dart';
import '../models/user_model.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final IngredientService ingredientService = IngredientService();
    final AuthService authService = AuthService();

    // Lấy user từ arguments hoặc từ AuthService (Mặc định nếu chưa đăng nhập thì xem theo quyền Admin)
    final args = ModalRoute.of(context)?.settings.arguments;
    final UserModel? user = args is UserModel ? args : authService.currentUser;

    // Kiểm tra quyền: Admin mới được Thêm & Xóa nguyên liệu
    final bool isAdmin = user?.role == UserRole.admin;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Danh Mục Nguyên Liệu'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF191C1D),
        elevation: 0.5,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Tiêu đề & Nút Thêm (Chỉ Admin mới thấy nút Thêm)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Danh Sách Nguyên Liệu',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (isAdmin)
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/add-ingredient');
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Thêm Nguyên Liệu'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Live Stream Nguyên liệu từ Firestore
            StreamBuilder<List<IngredientModel>>(
              stream: ingredientService.getIngredients(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(color: primaryColor),
                    ),
                  );
                }

                final ingredients = snapshot.data ?? [];
                if (ingredients.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text(
                        'Chưa có nguyên liệu nào trong Firestore',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ingredients.length,
                  itemBuilder: (context, index) {
                    final item = ingredients[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0.5,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: item.image.isNotEmpty
                              ? Image.network(
                                  item.image,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    width: 48,
                                    height: 48,
                                    color: const Color(0xFFFFF3EC),
                                    child: const Icon(Icons.eco, color: primaryColor),
                                  ),
                                )
                              : Container(
                                  width: 48,
                                  height: 48,
                                  color: const Color(0xFFFFF3EC),
                                  child: const Icon(Icons.eco, color: primaryColor),
                                ),
                        ),
                        title: Text(
                          item.displaySpecification,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        // Chỉ Admin mới thấy nút Xóa
                        trailing: isAdmin
                            ? IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                tooltip: 'Xóa nguyên liệu',
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Xác nhận xóa'),
                                      content: Text('Bạn có chắc muốn xóa "${item.name}"?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, false),
                                          child: const Text('Hủy'),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          child: const Text('Xóa', style: TextStyle(color: Colors.red)),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirm == true) {
                                    await ingredientService.deleteIngredient(item.id);
                                  }
                                },
                              )
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

