import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/dish_service.dart';
import '../services/area_service.dart';
import '../services/ingredient_service.dart';
import '../services/auth_service.dart';
import '../services/cloudinary_service.dart';
import '../models/dish_model.dart';
import '../models/area_model.dart';
import '../models/ingredient_model.dart';
import '../models/user_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final DishService _dishService = DishService();
  final AreaService _areaService = AreaService();
  final IngredientService _ingredientService = IngredientService();
  final AuthService _authService = AuthService();
  final CloudinaryService _cloudinaryService = CloudinaryService();

  UserModel? _currentUser;
  String _selectedAreaFilterId = 'all'; // 'all' hoặc areaId

  // Icon & màu cho 5 khu vực (theo thứ tự sort_order)
  final List<Map<String, dynamic>> _areaStyles = const [
    {'icon': Icons.rice_bowl_rounded, 'color': Color(0xFF13677B)},
    {'icon': Icons.set_meal_rounded, 'color': Color(0xFFFF6B00)},
    {'icon': Icons.soup_kitchen_rounded, 'color': Color(0xFF2D2D2D)},
    {'icon': Icons.local_fire_department_rounded, 'color': Color(0xFFBA1A1A)},
    {'icon': Icons.auto_stories_rounded, 'color': Color(0xFF9C27B0)},
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is UserModel) {
      _currentUser = args;
    } else {
      _currentUser = _authService.currentUser;
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final bool isAdmin =
        _currentUser != null && _currentUser!.role == UserRole.admin;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),

      // 🛑 HEADER DÙNG CHUNG CHO TẤT CẢ CÁC TRANG 🛑
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: primaryColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'UNATOTO RECIPE',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF191C1D),
                  ),
                ),
                Text(
                  _currentUser != null
                      ? 'Xin chào, ${_currentUser!.fullName}'
                      : 'Bếp Chế Biến & Công Thức',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (isAdmin)
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/add-dish'),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text(
                'Thêm Món',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF191C1D)),
            tooltip: 'Đăng xuất',
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      // 🛑 BODY CHUYỂN ĐỔI THEO TAB 🛑
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(primaryColor, isAdmin),
          _buildDishesTab(primaryColor),
          _buildIngredientsTab(primaryColor, isAdmin),
          _buildAdminTab(primaryColor, isAdmin),
        ],
      ),

      // 🛑 NÚT NỔI THÊM MÓN ĂN (FAB) 🛑
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.pushNamed(context, '/add-dish'),
              backgroundColor: primaryColor,
              elevation: 4,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text(
                'Thêm Món Ăn',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            )
          : null,

      // 🛑 BOTTOM NAVIGATION BAR DÙNG CHUNG 🛑
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Trang chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Món ăn',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.eco_outlined),
            activeIcon: Icon(Icons.eco_rounded),
            label: 'Nguyên liệu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.admin_panel_settings_outlined),
            activeIcon: Icon(Icons.admin_panel_settings_rounded),
            label: 'Quản trị',
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // TAB 0: TRANG CHỦ (Home Content)
  // --------------------------------------------------------------------------
  Widget _buildHomeTab(Color primaryColor, bool isAdmin) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(8),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              decoration: InputDecoration(
                icon: Icon(Icons.search_rounded, color: primaryColor),
                hintText: 'Tìm kiếm món ăn, công thức, nguyên liệu...',
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Section Title: Quầy Chế Biến & Khu Vực Chuẩn Bị Đồ
          const Text(
            'Quầy Chế Biến & Khu Vực Chuẩn Bị Đồ',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF191C1D),
            ),
          ),
          const SizedBox(height: 12),

          // Area Grid (5 Khu vực)
          StreamBuilder<List<AreaModel>>(
            stream: _areaService.getAreas(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: primaryColor),
                );
              }

              final areas = snapshot.data ?? [];
              if (areas.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Text(
                      'Chưa có khu vực nào trong Firestore',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                ),
                itemCount: areas.length,
                itemBuilder: (context, index) {
                  final area = areas[index];
                  final style = index < _areaStyles.length
                      ? _areaStyles[index]
                      : {
                          'icon': Icons.restaurant_rounded,
                          'color': primaryColor,
                        };

                  return _buildAreaCard(area, style, primaryColor);
                },
              );
            },
          ),
          const SizedBox(height: 28),

          // Quick Add Dish Banner
          if (isAdmin) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6B00), Color(0xFFFF8E3C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withAlpha(76),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Thêm Món Ăn Mới',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tạo công thức, tải ảnh Cloudinary & chia sẻ với Bếp',
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/add-dish');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Tạo món ngay',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.soup_kitchen_outlined,
                    size: 70,
                    color: Colors.white24,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          const SizedBox(height: 28),

          // Live Firestore - TẤT CẢ MÓN ĂN
          const Text(
            'Tất Cả Món Ăn (Mới Nhất)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF191C1D),
            ),
          ),
          const SizedBox(height: 12),
          _buildDishListView(_dishService.getAllDishes(), primaryColor),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // TAB 1: MÓN ĂN (Dishes List Content with Filter Chips)
  // --------------------------------------------------------------------------
  Widget _buildDishesTab(Color primaryColor) {
    return Column(
      children: [
        // Area Filter Chips Header
        StreamBuilder<List<AreaModel>>(
          stream: _areaService.getAreas(),
          builder: (context, snapshot) {
            final areas = snapshot.data ?? [];
            return Container(
              height: 56,
              color: Colors.white,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: _selectedAreaFilterId == 'all',
                    selectedColor: primaryColor,
                    labelStyle: TextStyle(
                      color: _selectedAreaFilterId == 'all'
                          ? Colors.white
                          : Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (selected) {
                      if (selected)
                        setState(() => _selectedAreaFilterId = 'all');
                    },
                  ),
                  const SizedBox(width: 8),
                  ...areas.map((area) {
                    final isSelected = _selectedAreaFilterId == area.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(area.name),
                        selected: isSelected,
                        selectedColor: primaryColor,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (selected) {
                          if (selected)
                            setState(() => _selectedAreaFilterId = area.id);
                        },
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),

        // Dishes List
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildDishListView(
              _selectedAreaFilterId == 'all'
                  ? _dishService.getAllDishes()
                  : _dishService.getDishesByArea(_selectedAreaFilterId),
              primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // TAB 2: NGUYÊN LIỆU (Ingredients List Content)
  // --------------------------------------------------------------------------
  Widget _buildIngredientsTab(Color primaryColor, bool isAdmin) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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

          StreamBuilder<List<IngredientModel>>(
            stream: _ingredientService.getIngredients(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0.5,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: item.image.isNotEmpty
                            ? Image.network(
                                item.image,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      width: 48,
                                      height: 48,
                                      color: const Color(0xFFFFF3EC),
                                      child: Icon(
                                        Icons.eco,
                                        color: primaryColor,
                                      ),
                                    ),
                              )
                            : Container(
                                width: 48,
                                height: 48,
                                color: const Color(0xFFFFF3EC),
                                child: Icon(Icons.eco, color: primaryColor),
                              ),
                      ),
                      title: Text(
                        item.displaySpecification,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      trailing: isAdmin
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Colors.blueAccent,
                                  ),
                                  tooltip: 'Chỉnh sửa nguyên liệu',
                                  onPressed: () =>
                                      _showEditIngredientDialog(context, item),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                  ),
                                  tooltip: 'Xóa nguyên liệu',
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Xác nhận xóa'),
                                        content: Text(
                                          'Bạn có chắc muốn xóa "${item.name}"?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text('Hủy'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text(
                                              'Xóa',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await _ingredientService.deleteIngredient(
                                        item.id,
                                      );
                                    }
                                  },
                                ),
                              ],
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
    );
  }

  // --------------------------------------------------------------------------
  // DIALOG CHỈNH SỬA NGUYÊN LIỆU (DÀNH CHO ADMIN)
  // --------------------------------------------------------------------------
  void _showEditIngredientDialog(BuildContext context, IngredientModel item) {
    const primaryColor = Color(0xFFFF6B00);
    final nameController = TextEditingController(text: item.name);
    final unitController = TextEditingController(text: item.unit);
    final weightController = TextEditingController(text: item.weight);

    Uint8List? newImageBytes;
    String? newImageUrl = item.image;
    bool isUploading = false;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickNewImage() async {
              final xfile = await _cloudinaryService.pickImage();
              if (xfile == null) return;

              final bytes = await xfile.readAsBytes();
              setDialogState(() {
                newImageBytes = bytes;
                isUploading = true;
              });

              final url = await _cloudinaryService.uploadImageWithApiKey(
                xfile,
                folderName: "unatoto_ingredients",
              );

              setDialogState(() {
                isUploading = false;
                newImageUrl = url;
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Chỉnh Sửa Nguyên Liệu',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: pickNewImage,
                      child: Container(
                        height: 120,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: isUploading
                            ? Center(
                                child: CircularProgressIndicator(
                                  color: primaryColor,
                                ),
                              )
                            : newImageBytes != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  newImageBytes!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : (newImageUrl != null && newImageUrl!.isNotEmpty)
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  newImageUrl!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Đổi ảnh nguyên liệu',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Tên nguyên liệu *',
                        filled: true,
                        fillColor: const Color(0xFFF3F4F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: unitController,
                      decoration: InputDecoration(
                        labelText: 'Đơn vị đóng gói (VD: bịch, chai, hộp)',
                        filled: true,
                        fillColor: const Color(0xFFF3F4F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: weightController,
                      decoration: InputDecoration(
                        labelText: 'Trọng lượng / Định lượng (VD: 500g, 1L)',
                        filled: true,
                        fillColor: const Color(0xFFF3F4F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Hủy',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) return;

                          setDialogState(() => isSaving = true);
                          try {
                            await _ingredientService.updateIngredient(
                              ingredientId: item.id,
                              name: name,
                              image: newImageUrl ?? '',
                              unit: unitController.text.trim(),
                              weight: weightController.text.trim(),
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                              ScaffoldMessenger.of(dialogContext).showSnackBar(
                                const SnackBar(
                                  content: Text('Đã cập nhật nguyên liệu!'),
                                  backgroundColor: Color(0xFF4CAF50),
                                ),
                              );
                            }
                          } finally {
                            setDialogState(() => isSaving = false);
                          }
                        },
                  child: const Text('LƯU'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --------------------------------------------------------------------------
  // TAB 3: QUẢN TRỊ (Admin Tab Content)
  // --------------------------------------------------------------------------
  Widget _buildAdminTab(Color primaryColor, bool isAdmin) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 10),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: primaryColor.withAlpha(25),
                      child: Icon(Icons.person, color: primaryColor),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentUser?.fullName ?? 'Quản trị viên',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Quyền hạn: ${_currentUser?.role.toName() ?? "ADMIN"}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 24),
                if (isAdmin) ...[
                  ListTile(
                    leading: Icon(Icons.add_task_rounded, color: primaryColor),
                    title: const Text('Thêm Món Ăn Mới'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, '/add-dish'),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.people_alt_rounded,
                      color: primaryColor,
                    ),
                    title: const Text('Quản Lý Nhân Viên'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        Navigator.pushNamed(context, '/employee-management'),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.inventory_2_outlined,
                      color: primaryColor,
                    ),
                    title: const Text('Thêm Nguyên Liệu Mới'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        Navigator.pushNamed(context, '/add-ingredient'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget dựng ListView danh sách Món ăn
  Widget _buildDishListView(
    Stream<List<DishModel>> stream,
    Color primaryColor,
  ) {
    return StreamBuilder<List<DishModel>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: primaryColor));
        }
        final dishes = snapshot.data ?? [];
        if (dishes.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: Text(
                'Chưa có món ăn nào',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: dishes.length,
          itemBuilder: (context, index) {
            final dish = dishes[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 1,
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: dish.thumbnail.isNotEmpty
                      ? Image.network(
                          dish.thumbnail,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 50,
                                height: 50,
                                color: Colors.grey.shade200,
                                child: const Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                ),
                              ),
                        )
                      : Container(
                          width: 50,
                          height: 50,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.fastfood, color: Colors.grey),
                        ),
                ),
                title: Text(
                  dish.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  dish.description.isEmpty ? 'Chưa có mô tả' : dish.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pushNamed(context, '/dish-detail', arguments: dish);
                },
              ),
            );
          },
        );
      },
    );
  }

  // Helper Widget dựng Card Khu vực có ảnh nền
  Widget _buildAreaCard(
    AreaModel area,
    Map<String, dynamic> style,
    Color primaryColor,
  ) {
    return FutureBuilder<int>(
      future: _areaService.countDishesByArea(area.id),
      builder: (context, countSnapshot) {
        final count = countSnapshot.data ?? 0;
        final hasImage = area.image.isNotEmpty;

        return InkWell(
          onTap: () {
            Navigator.pushNamed(
              context,
              '/dish-list',
              arguments: {'id': area.id, 'name': area.name},
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(15),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                if (hasImage)
                  Positioned.fill(
                    child: Image.network(
                      area.image,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(),
                    ),
                  ),

                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: hasImage
                            ? [
                                Colors.black.withAlpha(100),
                                Colors.black.withAlpha(180),
                              ]
                            : [Colors.white, Colors.white],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: hasImage
                                  ? Colors.white.withAlpha(200)
                                  : (style['color'] as Color).withAlpha(25),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              style['icon'] as IconData,
                              color: hasImage
                                  ? primaryColor
                                  : style['color'] as Color,
                              size: 22,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: hasImage ? Colors.white70 : Colors.grey,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            area.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: hasImage
                                  ? Colors.white
                                  : const Color(0xFF191C1D),
                              shadows: hasImage
                                  ? const [
                                      Shadow(
                                        color: Colors.black87,
                                        blurRadius: 4,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                          Text(
                            '$count món',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: hasImage
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                              color: hasImage ? Colors.white70 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
