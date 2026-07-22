import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/dish_model.dart';
import '../models/recipe_step_model.dart';
import '../models/dish_ingredient_model.dart';
import '../services/dish_service.dart';
import '../services/auth_service.dart';

class DishDetailScreen extends StatefulWidget {
  const DishDetailScreen({super.key});

  @override
  State<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends State<DishDetailScreen> {
  final DishService _dishService = DishService();
  final AuthService _authService = AuthService();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _recipeSectionKey = GlobalKey();

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'Vừa xong';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute - $day/$month/$year';
  }

  void _scrollToRecipeSteps() {
    final context = _recipeSectionKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final dish = ModalRoute.of(context)?.settings.arguments as DishModel?;
    final bool isAdmin = _authService.isAdmin;

    if (dish == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi Tiết Món')),
        body: const Center(child: Text('Không tìm thấy thông tin món')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              // ------------------------------------------------------------------
              // HERO DISH PHOTO WITH BLURRED FILL & FULL IMAGE VISIBILITY
              // ------------------------------------------------------------------
              SliverAppBar(
                expandedHeight: 360,
                pinned: true,
                elevation: 0,
                backgroundColor: primaryColor,
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withAlpha(220),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF191C1D), size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                actions: [
                  if (isAdmin)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.white.withAlpha(220),
                        child: IconButton(
                          icon: const Icon(Icons.edit_outlined, color: Color(0xFF191C1D), size: 20),
                          tooltip: 'Chỉnh sửa món ăn',
                          onPressed: () {
                            Navigator.pushNamed(context, '/edit-dish', arguments: dish);
                          },
                        ),
                      ),
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (dish.thumbnail.isNotEmpty) ...[
                        // 1. Blurred dominant background
                        Image.network(
                          dish.thumbnail,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey.shade300),
                        ),
                        // 2. Glass blur overlay
                        ClipRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                            child: Container(
                              color: Colors.black.withAlpha(100),
                            ),
                          ),
                        ),
                        // 3. Crisp centered full image (never cropped)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                dish.thumbnail,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ] else
                        Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.fastfood, size: 80, color: Colors.grey),
                        ),

                      // 4. Subtle top and bottom gradient overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withAlpha(130),
                              Colors.transparent,
                              Colors.black.withAlpha(140),
                            ],
                            stops: const [0.0, 0.4, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

          // ------------------------------------------------------------------
          // FLOATING DISH INFO CARD & PRIMARY ACTIONS
          // ------------------------------------------------------------------
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(12),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title & Active Status Pill
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  dish.name,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF191C1D),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: dish.isActive ? const Color(0xFFFFECE0) : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: dish.isActive ? primaryColor : Colors.grey,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      dish.isActive ? 'Đang phục vụ' : 'Tạm ngưng',
                                      style: TextStyle(
                                        color: dish.isActive ? primaryColor : Colors.grey,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Area Subtitle & Preparation Time tag
                          Row(
                            children: [
                              const Icon(Icons.restaurant_menu, size: 16, color: Colors.grey),
                              const SizedBox(width: 6),
                              Text(
                                dish.areaIds.isNotEmpty ? dish.areaIds.join(', ') : 'Bếp Chế Biến',
                                style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(width: 12),
                              const Text('•', style: TextStyle(color: Colors.grey)),
                              const SizedBox(width: 12),
                              const Icon(Icons.timer_outlined, size: 16, color: primaryColor),
                              const SizedBox(width: 4),
                              Text(
                                '${dish.prepTimeMinutes} phút chế biến',
                                style: const TextStyle(fontSize: 13, color: primaryColor, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          const SizedBox(height: 16),

                          // View Recipe Steps Button
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: _scrollToRecipeSteps,
                              icon: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 20),
                              label: const Text(
                                'Xem Quy Trình Chế Biến',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Audit Info: Cập nhật cuối & Người thực hiện
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.update_rounded, size: 16, color: primaryColor),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Cập nhật: ${_formatDateTime(dish.updatedAt ?? dish.createdAt)}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF191C1D)),
                                      ),
                                      Text(
                                        'Người thực hiện: ${dish.updatedBy.isNotEmpty ? dish.updatedBy : (dish.createdBy.isNotEmpty ? dish.createdBy : "Admin")}',
                                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Description Card (if any)
                  if (dish.description.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        dish.description,
                        style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],

                  // ----------------------------------------------------------
                  // SECTION 1: NGUYÊN LIỆU CHÍNH & ĐỊNH LƯỢNG
                  // ----------------------------------------------------------
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Nguyên Liệu Chính & Định Lượng',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF191C1D)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  StreamBuilder<List<DishIngredientModel>>(
                    stream: _dishService.getDishIngredients(dish.id),
                    builder: (context, snapshot) {
                      final ingredients = snapshot.data ?? [];
                      if (ingredients.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Center(
                            child: Text(
                              'Chưa có danh sách nguyên liệu định lượng cho món này.',
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          ),
                        );
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
                          ],
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: ingredients.length,
                          separatorBuilder: (context, index) => const Divider(height: 1, indent: 64),
                          itemBuilder: (context, index) {
                            final item = ingredients[index];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: item.ingredientImage.isNotEmpty
                                    ? Image.network(item.ingredientImage, width: 44, height: 44, fit: BoxFit.cover)
                                    : Container(
                                        width: 44,
                                        height: 44,
                                        color: const Color(0xFFFFF3EC),
                                        child: const Icon(Icons.eco, color: primaryColor),
                                      ),
                              ),
                              title: Text(
                                item.ingredientName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF191C1D)),
                              ),
                              subtitle: Text(
                                '${item.quantity} ${item.unit}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              trailing: Text(
                                '${item.quantity} ${item.unit}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: primaryColor,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),

                  // ----------------------------------------------------------
                  // SECTION 2: QUY TRÌNH & HƯỚNG DẪN THỰC HIỆN
                  // ----------------------------------------------------------
                  Container(key: _recipeSectionKey),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Quy Trình & Hướng Dẫn Thực Hiện',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF191C1D)),
                      ),
                      if (isAdmin)
                        TextButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, '/recipe-step-editor', arguments: {
                            'dishName': dish.name,
                          });
                        },
                        icon: const Icon(Icons.edit, size: 16, color: primaryColor),
                        label: const Text('Chỉnh Sửa Quy Trình', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  StreamBuilder<List<RecipeStepModel>>(
                    stream: _dishService.getRecipeSteps(dish.id),
                    builder: (context, snapshot) {
                      final steps = snapshot.data ?? [];
                      if (steps.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          margin: const EdgeInsets.only(bottom: 30),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Text(
                              isAdmin
                                  ? 'Chưa có quy trình hướng dẫn chế biến.\nBấm "Chỉnh Sửa Quy Trình" ở trên để bổ sung!'
                                  : 'Chưa có quy trình hướng dẫn chế biến.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: steps.length,
                        itemBuilder: (context, index) {
                          final step = steps[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withAlpha(6), blurRadius: 10, offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Step title & time tag
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: primaryColor,
                                      radius: 13,
                                      child: Text(
                                        '${step.stepNumber}',
                                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        step.title,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF191C1D)),
                                      ),
                                    ),
                                    if (step.timeMinutes > 0) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8F9FA),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.timer_outlined, size: 14, color: Colors.grey),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${step.timeMinutes} phút',
                                              style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),

                                // Visual Guide Image
                                if (step.image.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: AspectRatio(
                                      aspectRatio: 1.6,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.network(step.image, fit: BoxFit.cover),
                                          ClipRect(
                                            child: BackdropFilter(
                                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                                              child: Container(color: Colors.black.withAlpha(60)),
                                            ),
                                          ),
                                          Center(
                                            child: Image.network(step.image, fit: BoxFit.contain),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],

                                // Description
                                if (step.description.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    step.description,
                                    style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4),
                                  ),
                                ],

                                // Pro Tip Callout Box
                                if (step.proTip.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF3EC),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: primaryColor.withAlpha(60)),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.lightbulb_rounded, color: primaryColor, size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            step.proTip,
                                            style: const TextStyle(fontSize: 12, color: Color(0xFF191C1D), height: 1.3),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);
  }
}

