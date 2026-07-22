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

  void _showPreparationStepsModal(BuildContext context, DishModel dish) {
    const primaryColor = Color(0xFFFF6B00);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 1.0,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A2E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(80),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: primaryColor.withAlpha(30),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: primaryColor.withAlpha(80)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.menu_book_rounded, color: primaryColor, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'QUY TRÌNH CHẾBIẾN',
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),

              // Dish name & time summary
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dish.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withAlpha(30)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.timer_outlined, color: primaryColor, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                '${dish.prepTimeMinutes} phút tổng',
                                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        StreamBuilder<List<RecipeStepModel>>(
                          stream: _dishService.getRecipeSteps(dish.id),
                          builder: (context, snapshot) {
                            final count = snapshot.data?.length ?? 0;
                            if (count == 0) return const SizedBox();
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withAlpha(30)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.format_list_numbered_rounded, color: Colors.white54, size: 14),
                                  const SizedBox(width: 5),
                                  Text(
                                    '$count bước',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              Divider(color: Colors.white.withAlpha(20), height: 1),

              // Steps List
              Expanded(
                child: StreamBuilder<List<RecipeStepModel>>(
                  stream: _dishService.getRecipeSteps(dish.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: primaryColor));
                    }
                    final steps = snapshot.data ?? [];
                    if (steps.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.menu_book_outlined, size: 64, color: Colors.white.withAlpha(60)),
                            const SizedBox(height: 12),
                            Text(
                              'Chưa có quy trình chế biến.',
                              style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 15),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      itemCount: steps.length,
                      itemBuilder: (context, index) {
                        final step = steps[index];
                        final isLast = index == steps.length - 1;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Timeline column
                              SizedBox(
                                width: 32,
                                child: Column(
                                  children: [
                                    // Circle number
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: const BoxDecoration(
                                        color: primaryColor,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${step.stepNumber}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Line connector
                                    if (!isLast)
                                      Expanded(
                                        child: Container(
                                          width: 2,
                                          margin: const EdgeInsets.symmetric(vertical: 4),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                primaryColor.withAlpha(180),
                                                primaryColor.withAlpha(30),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(1),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Step content
                              Expanded(
                                child: Container(
                                  margin: EdgeInsets.only(bottom: isLast ? 0 : 24),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Step image (if available)
                                      if (step.image.isNotEmpty)
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(16),
                                          child: Image.network(
                                            step.image,
                                            width: double.infinity,
                                            height: 180,
                                            fit: BoxFit.cover,
                                            errorBuilder: (ctx, err, st) => const SizedBox(),
                                          ),
                                        ),
                                      if (step.image.isNotEmpty) const SizedBox(height: 12),

                                      // Title + time row
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              step.title,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 17,
                                              ),
                                            ),
                                          ),
                                          if (step.timeMinutes > 0) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withAlpha(12),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: Colors.white.withAlpha(25)),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.timer_outlined, color: primaryColor, size: 12),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    '${step.timeMinutes}m',
                                                    style: const TextStyle(
                                                      color: primaryColor,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),

                                      // Description
                                      if (step.description.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          step.description,
                                          style: TextStyle(
                                            color: Colors.white.withAlpha(180),
                                            fontSize: 14,
                                            height: 1.5,
                                          ),
                                        ),
                                      ],

                                      // Pro Tip
                                      if (step.proTip.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFF6B00).withAlpha(15),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: const Color(0xFFFF6B00).withAlpha(40),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text('💡 ', style: TextStyle(fontSize: 14)),
                                              Expanded(
                                                child: Text(
                                                  step.proTip,
                                                  style: const TextStyle(
                                                    color: primaryColor,
                                                    fontSize: 12,
                                                    fontStyle: FontStyle.italic,
                                                    height: 1.4,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],

                                      const SizedBox(height: 4),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
                      onPressed: () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          Navigator.pushReplacementNamed(context, '/home');
                        }
                      },
                    ),
                  ),
                ),
                actions: [
                  if (isAdmin) ...[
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
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8, right: 8),
                      child: CircleAvatar(
                        backgroundColor: Colors.red.withAlpha(220),
                        child: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
                          tooltip: 'Xóa món ăn',
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                title: const Text('Xác nhận xóa', style: TextStyle(fontWeight: FontWeight.bold)),
                                content: Text(
                                  'Bạn có chắc muốn xóa món "${dish.name}"? Hành động này không thể hoàn tác.',
                                ),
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
                            if (confirm == true && context.mounted) {
                              await _dishService.deleteDish(dish.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Đã xóa món "${dish.name}"'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                } else {
                                  Navigator.pushReplacementNamed(context, '/home');
                                }
                              }
                            }
                          },
                        ),
                      ),
                    ),
                  ],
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
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: () => _showPreparationStepsModal(context, dish),
                              icon: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 20),
                              label: const Text(
                                'Xem Quy Trình Chế Biến',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                elevation: 2,
                                shadowColor: primaryColor.withAlpha(80),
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
                      if (isAdmin)
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, '/edit-dish', arguments: dish);
                          },
                          icon: const Icon(Icons.edit, size: 16, color: primaryColor),
                          label: const Text('Chỉnh Sửa', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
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
                          onPressed: () async {
                            final steps = await _dishService.getRecipeSteps(dish.id).first;
                            if (!context.mounted) return;
                            final result = await Navigator.pushNamed(
                              context,
                              '/recipe-step-editor',
                              arguments: {
                                'dishName': dish.name,
                                'steps': steps,
                              },
                            );

                            if (result is List<RecipeStepModel> && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đang lưu quy trình chế biến...'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                              await _dishService.replaceAllRecipeSteps(dish.id, result);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Đã cập nhật quy trình chế biến thành công!'),
                                    backgroundColor: Color(0xFF4CAF50),
                                  ),
                                );
                              }
                            }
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

