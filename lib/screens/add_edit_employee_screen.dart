import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';
import '../services/auth_service.dart';
import '../services/area_service.dart';
import '../models/user_model.dart';
import '../models/area_model.dart';

class AddEditEmployeeScreen extends StatefulWidget {
  const AddEditEmployeeScreen({super.key});

  @override
  State<AddEditEmployeeScreen> createState() => _AddEditEmployeeScreenState();
}

class _AddEditEmployeeScreenState extends State<AddEditEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final AuthService _authService = AuthService();
  final AreaService _areaService = AreaService();

  List<AreaModel> _areas = [];

  @override
  void initState() {
    super.initState();
    _loadAreas();
  }

  Future<void> _loadAreas() async {
    _areaService.getAreas().first.then((areas) {
      if (!mounted) return;
      setState(() {
        _areas = areas;
      });
    });
  }

  UserModel? _editingUser;
  bool _isInitialized = false;

  late TextEditingController _fullNameController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;

  String? _uploadedAvatarUrl;
  bool _isUploading = false;
  bool _isSaving = false;
  bool _isActive = true;
  UserRole _role = UserRole.employee;

  final Set<String> _selectedAccessAreas = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _editingUser = ModalRoute.of(context)?.settings.arguments as UserModel?;
      if (_editingUser != null) {
        _fullNameController = TextEditingController(text: _editingUser!.fullName);
        _usernameController = TextEditingController(text: _editingUser!.username);
        _passwordController = TextEditingController(); // Để trống nếu không muốn đổi pass
        _uploadedAvatarUrl = _editingUser!.avatar;
        _isActive = _editingUser!.isActive;
        _role = _editingUser!.role;
        _selectedAccessAreas.addAll(_editingUser!.accessAreas);
      } else {
        _fullNameController = TextEditingController();
        _usernameController = TextEditingController();
        _passwordController = TextEditingController();
        _isActive = true;
        _role = UserRole.employee;
        // Bắt đầu với danh sách phân khu trống để admin tự chọn
      }
      _isInitialized = true;
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    final xfile = await _cloudinaryService.pickImage();
    if (xfile == null) return;

    setState(() {
      _isUploading = true;
    });

    final url = await _cloudinaryService.uploadImageWithApiKey(xfile, folderName: "unatoto_employees");

    setState(() {
      _isUploading = false;
      _uploadedAvatarUrl = url;
    });

    if (url != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tải ảnh nhân viên thành công!'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      if (_editingUser == null) {
        // Tạo nhân viên mới
        final pass = _passwordController.text.trim();
        if (pass.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vui lòng nhập mật khẩu cho tài khoản mới')),
          );
          setState(() => _isSaving = false);
          return;
        }

        await _authService.createUser(
          username: _usernameController.text.trim(),
          password: pass,
          fullName: _fullNameController.text.trim(),
          role: _role,
          isActive: _isActive,
          avatar: _uploadedAvatarUrl ?? '',
          accessAreas: _selectedAccessAreas.toList(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tạo nhân viên mới thành công!'), backgroundColor: Color(0xFF4CAF50)),
          );
          Navigator.pop(context);
        }
      } else {
        // Cập nhật nhân viên cũ
        final pass = _passwordController.text.trim();
        await _authService.updateUser(
          userId: _editingUser!.id,
          fullName: _fullNameController.text.trim(),
          role: _role,
          isActive: _isActive,
          password: pass.isNotEmpty ? pass : null,
          avatar: _uploadedAvatarUrl ?? '',
          accessAreas: _selectedAccessAreas.toList(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cập nhật nhân viên thành công!'), backgroundColor: Color(0xFF4CAF50)),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final bool isAdminLoggedIn = _authService.isAdmin;
    final String titleText = _editingUser == null 
        ? (isAdminLoggedIn ? 'Thêm Nhân Viên Mới' : 'Xem Thông Tin Nhân Viên')
        : (isAdminLoggedIn ? 'Sửa Nhân Viên' : 'Chi Tiết Nhân Viên');

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(titleText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------------------------------------------------------
              // CARD 1: PERSONAL DETAILS
              // ---------------------------------------------------------------
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.badge_outlined, color: primaryColor),
                          SizedBox(width: 8),
                          Text(
                            'Thông tin cá nhân',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Avatar photo upload
                      Center(
                        child: GestureDetector(
                          onTap: isAdminLoggedIn ? _pickAndUploadAvatar : null,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 45,
                                backgroundColor: const Color(0xFFF3F4F5),
                                backgroundImage: _uploadedAvatarUrl != null && _uploadedAvatarUrl!.isNotEmpty
                                    ? NetworkImage(_uploadedAvatarUrl!)
                                    : null,
                                child: _uploadedAvatarUrl == null || _uploadedAvatarUrl!.isEmpty
                                    ? const Icon(Icons.person_add_alt_1_rounded, size: 36, color: Colors.grey)
                                    : null,
                              ),
                              if (_isUploading)
                                const Positioned.fill(
                                  child: Center(
                                    child: CircularProgressIndicator(color: primaryColor),
                                  ),
                                ),
                              if (isAdminLoggedIn)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          isAdminLoggedIn ? 'Tải lên ảnh thẻ nhân viên' : 'Ảnh thẻ nhân viên',
                          style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Name Field
                      TextFormField(
                        controller: _fullNameController,
                        enabled: isAdminLoggedIn,
                        validator: (val) => val == null || val.trim().isEmpty ? 'Nhập họ và tên' : null,
                        decoration: InputDecoration(
                          labelText: 'Họ và tên *',
                          filled: true,
                          fillColor: const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Username Field (Disabled if editing or not admin)
                      TextFormField(
                        controller: _usernameController,
                        enabled: _editingUser == null && isAdminLoggedIn,
                        validator: (val) => val == null || val.trim().isEmpty ? 'Nhập tên tài khoản' : null,
                        decoration: InputDecoration(
                          labelText: 'Tên đăng nhập (Username) *',
                          filled: true,
                          fillColor: (_editingUser == null && isAdminLoggedIn) ? const Color(0xFFF8F9FA) : Colors.grey.shade100,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ---------------------------------------------------------------
              // CARD 2: SECURITY & ACCESS
              // ---------------------------------------------------------------
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.security_rounded, color: primaryColor),
                          SizedBox(width: 8),
                          Text(
                            'Bảo mật & Quyền truy cập',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Switch List Tile for Status
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Trạng thái tài khoản', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: const Text('Cho phép nhân viên đăng nhập hệ thống'),
                        value: _isActive,
                        onChanged: isAdminLoggedIn ? (val) {
                          setState(() {
                            _isActive = val;
                          });
                        } : null,
                      ),
                      const Divider(height: 24),

                      // Password Field
                      if (isAdminLoggedIn)
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: _editingUser == null ? 'Mật khẩu đăng nhập *' : 'Mật khẩu mới (Bỏ trống nếu giữ nguyên)',
                            hintText: _editingUser == null ? 'Ví dụ: 123456' : 'Nhập mật khẩu mới',
                            filled: true,
                            fillColor: const Color(0xFFF8F9FA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ---------------------------------------------------------------
              // CARD 3: ROLE & PERMISSIONS
              // ---------------------------------------------------------------
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.admin_panel_settings_rounded, color: primaryColor),
                          SizedBox(width: 8),
                          Text(
                            'Quyền hạn chính',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Dropdown role
                      DropdownButtonFormField<UserRole>(
                        value: _role,
                        decoration: InputDecoration(
                          labelText: 'Nhóm phân quyền *',
                          filled: true,
                          fillColor: const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                        items: const [
                          DropdownMenuItem(value: UserRole.employee, child: Text('EMPLOYEE (Nhân viên)')),
                          DropdownMenuItem(value: UserRole.admin, child: Text('ADMIN (Quản trị viên)')),
                        ],
                        onChanged: isAdminLoggedIn ? (val) {
                          if (val != null) {
                            setState(() {
                              _role = val;
                            });
                          }
                        } : null,
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'CÁC PHÂN KHU ĐƯỢC PHÉP TRUY CẬP (CHỈ ADMIN CÓ QUYỀN CHIA PHÂN KHU):',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),

                      // Các phân khu tĩnh (không phải quầy)
                      _buildAccessCheckbox(
                        'inventory',
                        'Quản lý kho nguyên liệu',
                        'Xem và cập nhật số lượng nhập kho.',
                        isAdminLoggedIn,
                      ),
                      _buildAccessCheckbox(
                        'prep_area',
                        'Khu vực chuẩn bị đồ',
                        'Chỉ là khu vực chuẩn bị đồ, không có trong quầy chế biến.',
                        isAdminLoggedIn,
                      ),
                      _buildAccessCheckbox(
                        'recipe_area',
                        'Công thức chế biến',
                        'Cho phép nhân viên xem danh sách các công thức và quy trình chế biến.',
                        isAdminLoggedIn,
                      ),

                      // Các phân khu là quầy chế biến (từ Firestore)
                      _areas.isEmpty
                          ? const Center(child: Padding(
                              padding: EdgeInsets.all(12.0),
                              child: Text('Đang tải danh sách quầy chế biến...', style: TextStyle(color: Colors.grey)),
                            ))
                          : Column(
                              children: _areas.map((area) {
                                return _buildAccessCheckbox(
                                  area.id,
                                  area.name,
                                  'Cho phép nhân viên xem và làm món tại quầy ${area.name}.',
                                  isAdminLoggedIn,
                                );
                              }).toList(),
                            ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Save button
              if (isAdminLoggedIn)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: primaryColor.withAlpha(128),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            _editingUser == null ? 'TẠO MỚI TÀI KHOẢN' : 'CẬP NHẬT TÀI KHOẢN',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccessCheckbox(String value, String title, String desc, bool enabled) {
    const primaryColor = Color(0xFFFF6B00);
    final isChecked = _selectedAccessAreas.contains(value);

    return CheckboxListTile(
      value: isChecked,
      activeColor: primaryColor,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(desc, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      contentPadding: EdgeInsets.zero,
      onChanged: enabled
          ? (bool? val) {
              setState(() {
                if (val == true) {
                  _selectedAccessAreas.add(value);
                } else {
                  _selectedAccessAreas.remove(value);
                }
              });
            }
          : null,
    );
  }
}

