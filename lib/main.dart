import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/area_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/add_dish_screen.dart';
import 'screens/add_recipe_screen.dart';
import 'screens/edit_recipe_screen.dart';
import 'screens/edit_dish_screen.dart';
import 'screens/recipe_step_editor_screen.dart';
import 'screens/add_ingredient_screen.dart';
import 'screens/dish_list_screen.dart';
import 'screens/dish_detail_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/employee_management_screen.dart';
import 'screens/add_edit_employee_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Tạo dữ liệu mẫu mặc định nếu Firestore chưa có (không block app nếu lỗi)
  try {
    final authService = AuthService();
    final areaService = AreaService();
    await authService.seedDefaultAdmin();
    await areaService.seedDefaultAreas();
  } catch (e) {
    debugPrint('Lỗi seed dữ liệu mẫu: $e');
  }

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Unatoto Recipe Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6B00),
          primary: const Color(0xFFFF6B00),
        ),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/add-dish': (context) => const AddDishScreen(),
        '/add-recipe': (context) => const AddRecipeScreen(),
        '/edit-recipe': (context) => const EditRecipeScreen(),
        '/edit-dish': (context) => const EditDishScreen(),
        '/recipe-step-editor': (context) => const RecipeStepEditorScreen(),
        '/add-ingredient': (context) => const AddIngredientScreen(),
        '/dish-list': (context) => const DishListScreen(),
        '/dish-detail': (context) => const DishDetailScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        '/employee-management': (context) => const EmployeeManagementScreen(),
        '/add-edit-employee': (context) => const AddEditEmployeeScreen(),
      },
    );
  }
}
