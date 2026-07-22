import 'package:flutter/material.dart';
import '../services/dish_service.dart';
import '../services/area_service.dart';
import '../services/auth_service.dart';
import '../models/dish_model.dart';
import '../models/area_model.dart';
import '../models/user_model.dart';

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
        title: Text(
          _currentAreaId == 'all' ? 'Tất Cả Thực Đơn' : 'Quầy: $_currentAreaName',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (isAdmin) ...[
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded, color: primaryColor),
              tooltip: 'Thêm Món Mới',
              onPressed: () {
                Navigator.pushNamed(context, '/add-dish');
              },
            ),
            const SizedBox(width: 8),
          ],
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
                    final allAreas = [
                      AreaModel(id: 'all', name: 'Tất Cả'),
                      ...areas,
                    ];

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: allAreas.map((area) {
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

                return SingleChildScrollView(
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
                        // 2-Column Grid matching Screenshot Design
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.72,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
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
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(8),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Dish Image & Status Pill + Heart Button
                                    Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                          child: dish.thumbnail.isNotEmpty
                                              ? Image.network(
                                                  dish.thumbnail,
                                                  height: 125,
                                                  width: double.infinity,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error, stackTrace) => Container(
                                                    height: 125,
                                                    color: Colors.grey.shade200,
                                                    child: const Icon(Icons.broken_image, color: Colors.grey),
                                                  ),
                                                )
                                              : Container(
                                                  height: 125,
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(Icons.fastfood, size: 40, color: Colors.grey),
                                                ),
                                        ),

                                        // Status Pill (● Active / ● Tạm ngưng)
                                        Positioned(
                                          top: 8,
                                          left: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withAlpha(230),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    color: dish.isActive ? primaryColor : Colors.grey,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  dish.isActive ? 'Active' : 'Sold out',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: dish.isActive ? primaryColor : Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                        // Favorite Heart Button
                                        Positioned(
                                          top: 6,
                                          right: 6,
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
                                              radius: 14,
                                              backgroundColor: Colors.white.withAlpha(220),
                                              child: Icon(
                                                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                                size: 16,
                                                color: isFav ? Colors.redAccent : Colors.grey,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    // Content Info
                                    Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            dish.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Color(0xFF191C1D),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            dish.description.isEmpty ? 'Chưa có mô tả' : dish.description,
                                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 8),

                                          // Prep Pill Tag
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFF3EC),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${dish.prepTimeMinutes} phút chế biến',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: primaryColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              backgroundColor: primaryColor,
              onPressed: () {
                Navigator.pushNamed(context, '/add-dish');
              },
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text('Thêm Món', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }
}

