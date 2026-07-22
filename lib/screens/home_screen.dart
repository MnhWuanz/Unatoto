import 'package:flutter/material.dart';
import '../services/area_service.dart';
import '../services/ingredient_service.dart';
import '../services/auth_service.dart';
import '../services/recipe_service.dart';
import '../models/dish_model.dart';
import '../models/area_model.dart';
import '../models/ingredient_model.dart';
import '../models/recipe_model.dart';
import '../models/user_model.dart';
import 'edit_ingredient_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final AreaService _areaService = AreaService();
  final IngredientService _ingredientService = IngredientService();
  final AuthService _authService = AuthService();
  final RecipeService _recipeService = RecipeService();

  UserModel? _currentUser;
  final TextEditingController _recipeSearchController = TextEditingController();
  String _recipeSearchQuery = '';
  final Set<String> _favoriteDishIds = {};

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
          _buildIngredientsTab(primaryColor, isAdmin),
          _buildRecipesTab(primaryColor),
          _buildAdminTab(primaryColor, isAdmin),
        ],
      ),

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
            icon: Icon(Icons.eco_outlined),
            activeIcon: Icon(Icons.eco_rounded),
            label: 'Nguyên liệu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.auto_stories_outlined),
            activeIcon: Icon(Icons.auto_stories_rounded),
            label: 'Công thức',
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

          // ------------------------------------------------------------------
          // SECTION: SỔ TAY CÔNG THỨC CHẾ BIẾN
          // ------------------------------------------------------------------
          const SizedBox(height: 12),
          const Text(
            'Sổ Tay & Quy Trình Chế Biến',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF191C1D),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              if (!_authService.canAccessArea('recipe_area')) {
                _showNoPermissionDialog(context, 'Công thức chế biến');
                return;
              }
              Navigator.pushNamed(
                context,
                '/dish-list',
                arguments: {'id': 'recipe_area', 'name': 'Công thức chế biến'},
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(10),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3EC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      size: 32,
                      color: Color(0xFFFF6B00),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Công Thức Chế Biến & Quy Trình',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF191C1D),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Tra cứu công thức chuẩn, các bước định lượng và pro-tips',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // TAB 1: NGUYÊN LIỆU (Ingredients List Content)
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
  // TAB 3: CÔNG THỨC CHẾ BIẾN (Recipes Tab Content)
  // --------------------------------------------------------------------------
  Widget _buildRecipesTab(Color primaryColor) {
    final bool isAdmin = _authService.isAdmin;
    if (!_authService.canAccessArea('recipe_area')) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFEBEE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 56,
                  color: Color(0xFFD32F2F),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Chưa Được Cấp Quyền Tra Cứu Công Thức',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Tài khoản của bạn chưa được Admin phân chia quyền xem Sổ tay Công thức.\nVui lòng liên hệ Quản trị viên.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Top Search Input & Add Recipe Action for Admin
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              if (_authService.isAdmin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Danh Sách Công Thức Chế Biến',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, '/add-recipe');
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Thêm Công Thức'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              TextField(
                controller: _recipeSearchController,
                onChanged: (val) {
                  setState(() {
                    _recipeSearchQuery = val.trim().toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm tên công thức, quy trình chế biến...',
                  prefixIcon: Icon(Icons.search_rounded, color: primaryColor),
                  suffixIcon: _recipeSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _recipeSearchController.clear();
                            setState(() => _recipeSearchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFF3F4F5),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Stream of all recipes from 'recipes' collection
        Expanded(
          child: StreamBuilder<List<RecipeModel>>(
            stream: _recipeService.getAllRecipes(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: primaryColor));
              }

              var recipes = snapshot.data ?? [];
              if (_recipeSearchQuery.isNotEmpty) {
                recipes = recipes
                    .where((r) =>
                        r.name.toLowerCase().contains(_recipeSearchQuery) ||
                        r.description.toLowerCase().contains(_recipeSearchQuery))
                    .toList();
              }

              if (recipes.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.auto_stories_rounded, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      const Text(
                        'Chưa có công thức nào trong CSDL Công Thức',
                        style: TextStyle(color: Colors.grey, fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double width = constraints.maxWidth;
                    int crossAxisCount;
                    double childAspectRatio;

                    if (width < 550) {
                      crossAxisCount = 1;
                      childAspectRatio = 1.15;
                    } else if (width < 900) {
                      crossAxisCount = 2;
                      childAspectRatio = 0.98;
                    } else if (width < 1250) {
                      crossAxisCount = 3;
                      childAspectRatio = 0.92;
                    } else {
                      crossAxisCount = 4;
                      childAspectRatio = 0.88;
                    }

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: childAspectRatio,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: recipes.length,
                      itemBuilder: (context, index) {
                        final recipe = recipes[index];
                        final isFav = _favoriteDishIds.contains(recipe.id);

                        return InkWell(
                          onTap: () {
                            // Chuyển sang xem chi tiết công thức
                            final dishAdapter = DishModel(
                              id: recipe.id,
                              name: recipe.name,
                              description: recipe.description,
                              thumbnail: recipe.thumbnail,
                              isActive: recipe.isActive,
                              prepTimeMinutes: 0,
                              areaIds: const [],
                              createdBy: recipe.createdBy,
                            );
                            Navigator.pushNamed(
                              context,
                              '/dish-detail',
                              arguments: dishAdapter,
                            );
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(15),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // TOP PHOTO (NO STATUS BADGE, NO PREP TIME)
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                      child: AspectRatio(
                                        aspectRatio: 1.65,
                                        child: recipe.thumbnail.isNotEmpty
                                            ? Image.network(
                                                recipe.thumbnail,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error, stackTrace) => Container(
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(Icons.menu_book_rounded, size: 40, color: Colors.grey),
                                                ),
                                              )
                                            : Container(
                                                color: Colors.grey.shade200,
                                                child: const Icon(Icons.menu_book_rounded, size: 40, color: Colors.grey),
                                              ),
                                      ),
                                    ),

                                    // Top-Right Action Buttons (Delete for Admin + Favorite Heart)
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (isAdmin) ...[
                                            InkWell(
                                              onTap: () async {
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                                    title: const Text('Xác nhận xóa công thức', style: TextStyle(fontWeight: FontWeight.bold)),
                                                    content: Text('Bạn có chắc muốn xóa công thức "${recipe.name}"?'),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () => Navigator.pop(ctx, false),
                                                        child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
                                                      ),
                                                      ElevatedButton(
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.red,
                                                          foregroundColor: Colors.white,
                                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                        ),
                                                        onPressed: () => Navigator.pop(ctx, true),
                                                        child: const Text('Xóa'),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirm == true) {
                                                  await _recipeService.deleteRecipe(recipe.id);
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(
                                                        content: Text('Đã xóa công thức "${recipe.name}"'),
                                                        backgroundColor: Colors.red,
                                                      ),
                                                    );
                                                  }
                                                }
                                              },
                                              child: CircleAvatar(
                                                radius: 16,
                                                backgroundColor: Colors.red.withAlpha(220),
                                                child: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 18,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          InkWell(
                                            onTap: () {
                                              setState(() {
                                                if (isFav) {
                                                  _favoriteDishIds.remove(recipe.id);
                                                } else {
                                                  _favoriteDishIds.add(recipe.id);
                                                }
                                              });
                                            },
                                            child: CircleAvatar(
                                              radius: 16,
                                              backgroundColor: Colors.white.withAlpha(235),
                                              child: Icon(
                                                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                                size: 18,
                                                color: isFav ? const Color(0xFFD32F2F) : const Color(0xFF5F6368),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                // CARD CONTENT
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              recipe.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: Color(0xFF1A1D20),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              recipe.description.isEmpty
                                                  ? 'Công thức chế biến và định lượng chuẩn Unatoto.'
                                                  : recipe.description,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                                height: 1.35,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),

                                        // FOOTER BUTTON: "Xem Công Thức →"
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(Icons.auto_stories_rounded, size: 14, color: primaryColor),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Xem Công Thức',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: primaryColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 18,
                                              color: Colors.grey.shade700,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // DIALOG CHỈNH SỬA NGUYÊN LIỆU (DÀNH CHO ADMIN)
  // --------------------------------------------------------------------------
  void _showEditIngredientDialog(BuildContext context, IngredientModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditIngredientScreen(ingredient: item),
      ),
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
            if (!_authService.canAccessArea(area.id)) {
              _showNoPermissionDialog(context, area.name);
              return;
            }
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

  void _showNoPermissionDialog(BuildContext context, String areaName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        icon: const Icon(Icons.lock_outline_rounded, color: Color(0xFFD32F2F), size: 48),
        title: const Text(
          'Không Có Quyền Truy Cập',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Text(
          'Tài khoản của bạn chưa được cấp quyền xem phân khu "$areaName".\nVui lòng liên hệ Admin để được phân chia khu vực.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Colors.black87),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B00),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            ),
            child: const Text('Đã hiểu', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
