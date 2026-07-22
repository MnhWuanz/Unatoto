import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/cloudinary_service.dart';
import '../services/auth_service.dart';
import '../models/recipe_step_model.dart';

class RecipeStepEditorScreen extends StatefulWidget {
  const RecipeStepEditorScreen({super.key});

  @override
  State<RecipeStepEditorScreen> createState() => _RecipeStepEditorScreenState();
}

class _RecipeStepEditorScreenState extends State<RecipeStepEditorScreen> {
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final AuthService _authService = AuthService();
  String _dishName = 'Món Ăn';
  final List<Map<String, dynamic>> _stepsList = [];
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      if (args != null) {
        _dishName = args['dishName'] ?? 'Món Ăn';
        final initialSteps = args['steps'] as List<RecipeStepModel>?;
        if (initialSteps != null && initialSteps.isNotEmpty) {
          for (final step in initialSteps) {
            _stepsList.add({
              'stepNumber': step.stepNumber,
              'titleCtrl': TextEditingController(text: step.title),
              'descCtrl': TextEditingController(text: step.description),
              'timeCtrl': TextEditingController(text: step.timeMinutes > 0 ? '${step.timeMinutes}' : ''),
              'proTipCtrl': TextEditingController(text: step.proTip),
              'imageUrl': step.image,
              'imageFile': null,
              'isUploading': false,
              'showProTip': step.proTip.isNotEmpty,
            });
          }
        } else {
          _addNewStep();
        }
      } else {
        _addNewStep();
      }
      _isInitialized = true;
    }
  }

  void _addNewStep() {
    if (!_authService.isAdmin) return;

    setState(() {
      final nextNum = _stepsList.length + 1;
      _stepsList.add({
        'stepNumber': nextNum,
        'titleCtrl': TextEditingController(),
        'descCtrl': TextEditingController(),
        'timeCtrl': TextEditingController(),
        'proTipCtrl': TextEditingController(),
        'imageUrl': '',
        'imageFile': null,
        'isUploading': false,
        'showProTip': false,
      });
    });
  }

  Future<void> _pickImageForStep(int index) async {
    if (!_authService.isAdmin) return;

    final xfile = await _cloudinaryService.pickImage();
    if (xfile == null) return;

    final bytes = await xfile.readAsBytes();
    setState(() {
      _stepsList[index]['imageBytes'] = bytes;
      _stepsList[index]['isUploading'] = true;
    });

    final url = await _cloudinaryService.uploadImageWithApiKey(xfile, folderName: "unatoto_recipe_steps");

    setState(() {
      _stepsList[index]['isUploading'] = false;
      _stepsList[index]['imageUrl'] = url ?? '';
    });
  }

  void _saveAndReturn() {
    if (!_authService.isAdmin) return;

    final List<RecipeStepModel> result = [];
    for (int i = 0; i < _stepsList.length; i++) {
      final item = _stepsList[i];
      final title = (item['titleCtrl'] as TextEditingController).text.trim();
      if (title.isNotEmpty) {
        final desc = (item['descCtrl'] as TextEditingController).text.trim();
        final timeStr = (item['timeCtrl'] as TextEditingController).text.trim();
        final timeMin = int.tryParse(timeStr) ?? 0;
        final proTip = (item['proTipCtrl'] as TextEditingController).text.trim();

        result.add(RecipeStepModel(
          id: '',
          stepNumber: i + 1,
          title: title,
          description: desc,
          image: item['imageUrl'] ?? '',
          timeMinutes: timeMin,
          proTip: proTip,
        ));
      }
    }
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    final bool isAdmin = _authService.isAdmin;

    if (!isAdmin) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF191C1D),
          elevation: 0.5,
          title: const Text('Chỉnh sửa quy trình', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Bạn không có quyền chỉnh sửa quy trình. Vui lòng xem quy trình ở màn chi tiết món.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
        ),
      );
    }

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
        title: const Text('Biên Tập Các Bước Chế Biến', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.check_rounded, color: primaryColor),
            onPressed: _saveAndReturn,
            tooltip: 'Lưu quy trình',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dish Name Header
            Text(
              'TÊN MÓN ĂN',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600, letterSpacing: 1.1),
            ),
            Text(
              _dishName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF191C1D)),
            ),
            const SizedBox(height: 20),

            // Steps List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _stepsList.length,
              itemBuilder: (context, index) {
                final step = _stepsList[index];
                final stepNum = index + 1;
                final Uint8List? imageBytes = step['imageBytes'];
                final String imageUrl = step['imageUrl'];
                final bool isUploading = step['isUploading'];
                final bool showProTip = step['showProTip'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20),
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
                      // Step Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.drag_indicator, color: Colors.grey, size: 20),
                              const SizedBox(width: 6),
                              Text(
                                'Bước $stepNum',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF191C1D)),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () {
                              setState(() {
                                _stepsList.removeAt(index);
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Image Upload Area ("Upload Visual Guide")
                      GestureDetector(
                        onTap: () => _pickImageForStep(index),
                        child: Container(
                          height: 150,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                          ),
                          child: isUploading
                              ? const Center(child: CircularProgressIndicator(color: primaryColor))
                              : imageBytes != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image.memory(imageBytes, fit: BoxFit.cover),
                                    )
                                  : imageUrl.isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(16),
                                          child: Image.network(imageUrl, fit: BoxFit.cover),
                                        )
                                      : Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: const [
                                            Icon(Icons.add_photo_alternate_outlined, color: primaryColor, size: 36),
                                            SizedBox(height: 6),
                                            Text(
                                              'Tải Ảnh Hướng Dẫn Minh Họa',
                                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13),
                                            ),
                                          ],
                                        ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Step Title
                      TextField(
                        controller: step['titleCtrl'],
                        decoration: InputDecoration(
                          labelText: 'Tiêu đề bước *',
                          hintText: 'Ví dụ: Sơ chế cá hồi / Ướp sốt Teriyaki',
                          filled: true,
                          fillColor: const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Instructions
                      TextField(
                        controller: step['descCtrl'],
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Hướng dẫn chi tiết',
                          hintText: 'Dùng dao thái cá thành từng lát mỏng 0.5cm, xếp đều ra đĩa...',
                          filled: true,
                          fillColor: const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Time (min)
                      SizedBox(
                        width: 170,
                        child: TextField(
                          controller: step['timeCtrl'],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Thời gian (phút)',
                            hintText: 'VD: 15',
                            prefixIcon: const Icon(Icons.timer_outlined, color: primaryColor, size: 18),
                            filled: true,
                            fillColor: const Color(0xFFF8F9FA),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Add Professional Tip Toggle / Box
                      if (!showProTip)
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              step['showProTip'] = true;
                            });
                          },
                          icon: const Icon(Icons.lightbulb_outline, color: primaryColor, size: 18),
                          label: const Text('+ Thêm Mẹo Chuyên Nghiệp', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3EC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: primaryColor.withAlpha(80)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: const [
                                      Icon(Icons.lightbulb_rounded, color: primaryColor, size: 16),
                                      SizedBox(width: 6),
                                      Text(
                                        'MẸO CHUYÊN NGHIỆP',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: primaryColor),
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                                    onPressed: () {
                                      setState(() {
                                        step['showProTip'] = false;
                                        (step['proTipCtrl'] as TextEditingController).clear();
                                      });
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: step['proTipCtrl'],
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  hintText: 'Giữ đĩa lạnh cho đến phút cuối trước khi phục vụ để bảo quản hương vị...',
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),

            // Bottom Add Step Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _addNewStep,
                icon: const Icon(Icons.add, color: primaryColor),
                label: const Text('THÊM BƯỚC CHẾ BIẾN TIẾP THEO', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: primaryColor, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Save All Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saveAndReturn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('LƯU QUY TRÌNH CHẾ BIẾN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
