import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';
import '../services/ingredient_service.dart';

class AddIngredientScreen extends StatefulWidget {
  const AddIngredientScreen({super.key});

  @override
  State<AddIngredientScreen> createState() => _AddIngredientScreenState();
}

class _AddIngredientScreenState extends State<AddIngredientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _weightController = TextEditingController();

  final CloudinaryService _cloudinaryService = CloudinaryService();
  final IngredientService _ingredientService = IngredientService();

  Uint8List? _selectedImageBytes;
  String? _uploadedImageUrl;
  bool _isUploading = false;
  bool _isSaving = false;

  Future<void> _pickAndUploadImage() async {
    final xfile = await _cloudinaryService.pickImage();
    if (xfile == null) return;

    final bytes = await xfile.readAsBytes();
    setState(() {
      _selectedImageBytes = bytes;
      _isUploading = true;
    });

    final url = await _cloudinaryService.uploadImageWithApiKey(xfile, folderName: "unatoto_ingredients");

    setState(() {
      _isUploading = false;
      _uploadedImageUrl = url;
    });

    if (url != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload ảnh nguyên liệu thành công!'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  Future<void> _saveIngredient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await _ingredientService.addIngredient(
        name: _nameController.text.trim(),
        image: _uploadedImageUrl ?? '',
        unit: _unitController.text.trim(),
        weight: _weightController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu nguyên liệu vào Firestore!'),
            backgroundColor: Color(0xFF4CAF50),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi lưu nguyên liệu: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Thêm Nguyên Liệu Mới'),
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
              // Image Picker Area
              GestureDetector(
                onTap: _pickAndUploadImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _isUploading
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              CircularProgressIndicator(color: primaryColor),
                              SizedBox(height: 12),
                              Text('Đang upload ảnh lên Cloudinary...'),
                            ],
                          ),
                        )
                      : _selectedImageBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.add_a_photo_outlined, size: 48, color: primaryColor),
                                SizedBox(height: 8),
                                Text(
                                  'Chọn ảnh nguyên liệu (Cá hồi, Rong biển...)',
                                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Tự động upload lên Cloudinary (dwuorfhik)',
                                  style: TextStyle(color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 24),

              // Name Input (Bắt buộc)
              TextFormField(
                controller: _nameController,
                validator: (val) => val == null || val.trim().isEmpty ? 'Vui lòng nhập tên nguyên liệu' : null,
                decoration: InputDecoration(
                  labelText: 'Tên nguyên liệu * (Ví dụ: Rong biển, Cá hồi)',
                  prefixIcon: Icon(Icons.eco_outlined, color: primaryColor),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),

              // Unit Input (Tùy chọn)
              TextFormField(
                controller: _unitController,
                decoration: InputDecoration(
                  labelText: 'Đơn vị đóng gói (Tùy chọn, Ví dụ: bịch, chai, hộp)',
                  prefixIcon: const Icon(Icons.inventory_2_outlined, color: Colors.grey),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),

              // Weight Input (Tùy chọn)
              TextFormField(
                controller: _weightController,
                decoration: InputDecoration(
                  labelText: 'Trọng lượng / Định lượng (Tùy chọn, Ví dụ: 500g, 1L)',
                  prefixIcon: const Icon(Icons.scale_outlined, color: Colors.grey),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),

              const Text(
                '💡 Ví dụ: Nếu nhập [Rong biển] + [bịch] + [500g] ➔ Tên hiển thị sẽ là: Rong biển (bịch : 500g). Nếu để trống đơn vị & trọng lượng thì chỉ hiển thị Tên.',
                style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
              ),
              const SizedBox(height: 30),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveIngredient,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: primaryColor.withAlpha(128),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          'LƯU NGUYÊN LIỆU VÀO FIRESTORE',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
