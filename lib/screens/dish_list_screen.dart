import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/dish_service.dart';
import '../services/area_service.dart';
import '../services/auth_service.dart';
import '../models/dish_model.dart';
import '../models/area_model.dart';

class DishListScreen extends StatefulWidget {
  const DishListScreen({super.key});

  @override
  State<DishListScreen> createState() => _DishListScreenState();
}

class _DishListScreenState extends State<DishListScreen> {
  final DishService _dishService = DishService();
  final AreaService _areaService = AreaService();
  final AuthService _authService = AuthService();

  late String _currentAreaId;
  late String _currentAreaName;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isInitialized = false;

  final Set<String> _favoriteDishIds = {}; // Quản lý món yêu thích local

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>? ?? {};
      _currentAreaId = args['id'] as String? ?? 'all';
      _currentAreaName = args['name'] as String? ?? 'Tất Cả Món';
      _isInitialized = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final bool isAdmin = _authService.isAdmin;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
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
        title: Text(
          _currentAreaId == 'all' ? 'Tất Cả Thực Đơn' : 'Quầy: $_currentAreaName',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/add-dish');
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Thêm Món Ăn'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // ------------------------------------------------------------------
          // TOP SEARCH BAR & AREA FILTER CHIPS
          // ------------------------------------------------------------------
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                // Search Input Field
                TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: _currentAreaId == 'all'
                        ? 'Tìm kiếm món ăn...'
                        : 'Tìm món trong quầy $_currentAreaName...',
                    prefixIcon: const Icon(Icons.search_rounded, color: primaryColor),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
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
                             // Area Filter Chips Stream (All, Sashimi, Saido 1, Saido 2, Nướng, Công thức)
                StreamBuilder<List<AreaModel>>(
                  stream: _areaService.getAreas(),
                  builder: (context, snapshot) {
                    final areas = snapshot.data ?? [];
                    if (areas.isNotEmpty && (_currentAreaId == 'all' || _currentAreaId.isEmpty)) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && (_currentAreaId == 'all' || _currentAreaId.isEmpty)) {
                          setState(() {
                            _currentAreaId = areas.first.id;
                            _currentAreaName = areas.first.name;
                          });
                        }
                      });
                    }

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: areas.map((area) {
                          final isSelected = _currentAreaId == area.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(area.name),
                              selected: isSelected,
                              selectedColor: primaryColor,
                              backgroundColor: const Color(0xFFF3F4F5),
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : const Color(0xFF191C1D),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  if (!_authService.canAccessArea(area.id)) {
                                    _showNoPermissionDialog(context, area.name);
                                    return;
                                  }
                                  setState(() {
                                    _currentAreaId = area.id;
                                    _currentAreaName = area.name;
                                  });
                                }
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // ------------------------------------------------------------------
          // DISH GRID LIST
          // ------------------------------------------------------------------
          Expanded(
            child: StreamBuilder<List<DishModel>>(
              stream: _currentAreaId == 'all'
                  ? _dishService.getAllDishes()
                  : _dishService.getDishesByArea(_currentAreaId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: primaryColor));
                }

                List<DishModel> dishes = snapshot.data ?? [];

                // Lọc theo search query (nếu có)
                if (_searchQuery.isNotEmpty) {
                  dishes = dishes.where((dish) {
                    final nameMatch = dish.name.toLowerCase().contains(_searchQuery);
                    final descMatch = dish.description.toLowerCase().contains(_searchQuery);
                    return nameMatch || descMatch;
                  }).toList();
                }

                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header title & count badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _currentAreaId == 'all' ? 'Danh Sách Món' : 'Quầy $_currentAreaName',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF191C1D),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3EC),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${dishes.length} món',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          if (dishes.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(32),
                              margin: const EdgeInsets.only(top: 20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.set_meal_outlined, size: 56, color: Colors.grey),
                                  const SizedBox(height: 12),
                                  Text(
                                    _searchQuery.isNotEmpty
                                        ? 'Không tìm thấy món phù hợp với "$_searchQuery"'
                                        : 'Chưa có món nào trong quầy "$_currentAreaName"',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                                  ),
                                  if (isAdmin) ...[
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.pushNamed(context, '/add-dish');
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text('Thêm Món Mới'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primaryColor,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            )
                          else
                            // Responsive Multi-Column Grid matching reference design
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final double width = constraints.maxWidth;
                                int crossAxisCount;
                                double childAspectRatio;

                                if (width < 550) {
                                  // Mobile: 1 product per row
                                  crossAxisCount = 1;
                                  childAspectRatio = 1.05;
                                } else if (width < 900) {
                                  // Tablet: 2 products per row
                                  crossAxisCount = 2;
                                  childAspectRatio = 0.92;
                                } else if (width < 1250) {
                                  // Desktop: 3 products per row
                                  crossAxisCount = 3;
                                  childAspectRatio = 0.88;
                                } else {
                                  // Large screen: 4 products per row
                                  crossAxisCount = 4;
                                  childAspectRatio = 0.85;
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
                                  itemCount: dishes.length,
                                  itemBuilder: (context, index) {
                                    final dish = dishes[index];
                                    final isFav = _favoriteDishIds.contains(dish.id);

                                    return InkWell(
                                      onTap: () {
                                        Navigator.pushNamed(
                                          context,
                                          '/dish-detail',
                                          arguments: dish,
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(18),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(18),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.06),
                                              blurRadius: 14,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                          border: Border.all(color: Colors.grey.shade200),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // 1. TOP DISH PHOTO WITH BADGES
                                            Stack(
                                              children: [
                                                ClipRRect(
                                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                                  child: AspectRatio(
                                                    aspectRatio: 1.65,
                                                    child: dish.thumbnail.isNotEmpty
                                                        ? Image.network(
                                                            dish.thumbnail,
                                                            fit: BoxFit.cover,
                                                            errorBuilder: (context, error, stackTrace) => Container(
                                                              color: Colors.grey.shade200,
                                                              child: const Icon(Icons.fastfood, size: 40, color: Colors.grey),
                                                            ),
                                                          )
                                                        : Container(
                                                            color: Colors.grey.shade200,
                                                            child: const Icon(Icons.fastfood, size: 40, color: Colors.grey),
                                                          ),
                                                  ),
                                                ),

                                                // Top-Left Badge: Dark translucent status pill
                                                Positioned(
                                                  top: 10,
                                                  left: 10,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xCC2C3238),
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Container(
                                                          width: 7,
                                                          height: 7,
                                                          decoration: BoxDecoration(
                                                            color: dish.isActive ? const Color(0xFFFF5252) : Colors.grey,
                                                            shape: BoxShape.circle,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 5),
                                                        Text(
                                                          dish.isActive ? 'Active' : 'Sold out',
                                                          style: const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),

                                                // Top-Right Favorite Heart Button
                                                Positioned(
                                                  top: 8,
                                                  right: 8,
                                                  child: InkWell(
                                                    onTap: () {
                                                      setState(() {
                                                        if (isFav) {
                                                          _favoriteDishIds.remove(dish.id);
                                                        } else {
                                                          _favoriteDishIds.add(dish.id);
                                                        }
                                                      });
                                                    },
                                                    child: CircleAvatar(
                                                      radius: 16,
                                                      backgroundColor: Colors.white.withOpacity(0.92),
                                                      child: Icon(
                                                        isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                                        size: 18,
                                                        color: isFav ? const Color(0xFFD32F2F) : const Color(0xFF5F6368),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),

                                            // 2. CARD CONTENT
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
                                                          dish.name,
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
                                                          dish.description.isEmpty
                                                              ? 'Món ăn tươi ngon hấp dẫn chế biến theo công thức chuẩn Unatoto.'
                                                              : dish.description,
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

                                                    // 3. CARD FOOTER ROW
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text(
                                                          'PREP: ${dish.prepTimeMinutes}M',
                                                          style: const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.w900,
                                                            color: Color(0xFFB02A00),
                                                            letterSpacing: 0.5,
                                                          ),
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
                    ],
                  ),
                ),
              ),
            );
              },
            ),
          ),
        ],
      ),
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

