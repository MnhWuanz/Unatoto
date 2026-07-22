import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  // 🟢 Thông tin lấy từ ảnh chụp màn hình của bạn:
  static const String cloudName = "dwuorfhik";
  static const String apiKey = "113859757875385";

  // 🔴 Dành cho Signed Upload: dán API Secret vào đây (lưu ý: chỉ nên dùng cho app nội bộ Admin)
  static const String apiSecret = "e7VRDblAL9fhvDa0IlsA6C7JPNQ";

  // 🔵 Dành cho Unsigned Upload: dán Upload Preset vào đây
  static const String uploadPreset = "unatoto_preset";

  final ImagePicker _picker = ImagePicker();

  // 1. Chọn ảnh từ Thư viện hoặc Camera
  Future<File?> pickImage({bool fromCamera = false}) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 85,
    );
    if (pickedFile != null) return File(pickedFile.path);
    return null;
  }

  // --------------------------------------------------------------------------
  // CÁCH 1: Signed Upload (Dùng API Key + API Secret)
  // --------------------------------------------------------------------------
  Future<String?> uploadImageWithApiKey(
    File imageFile, {
    String folderName = "unatoto_dishes",
  }) async {
    try {
      final int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      // Tạo chữ ký SHA-1 theo chuẩn Cloudinary: "folder=...&timestamp=...<api_secret>"
      final String stringToSign =
          "folder=$folderName&timestamp=$timestamp$apiSecret";
      final String signature = sha1
          .convert(utf8.encode(stringToSign))
          .toString();

      final uri = Uri.parse(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      );

      final request = http.MultipartRequest("POST", uri)
        ..fields['api_key'] = apiKey
        ..fields['timestamp'] = timestamp.toString()
        ..fields['signature'] = signature
        ..fields['folder'] = folderName
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonMap = jsonDecode(responseData);
        return jsonMap['secure_url'] as String;
      } else {
        debugPrint(
          "Lỗi Signed Upload Cloudinary [${response.statusCode}]: $responseData",
        );
        return null;
      }
    } catch (e) {
      debugPrint("Lỗi Signed Upload: $e");
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // CÁCH 2: Unsigned Upload (Không cần API Secret, an toàn hơn trên Mobile App)
  // --------------------------------------------------------------------------
  Future<String?> uploadImageUnsigned(
    File imageFile, {
    String folderName = "unatoto_dishes",
  }) async {
    try {
      final uri = Uri.parse(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      );

      final request = http.MultipartRequest("POST", uri)
        ..fields['upload_preset'] = uploadPreset
        ..fields['folder'] = folderName
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonMap = jsonDecode(responseData);
        return jsonMap['secure_url'] as String;
      } else {
        debugPrint(
          "Lỗi Unsigned Upload Cloudinary [${response.statusCode}]: $responseData",
        );
        return null;
      }
    } catch (e) {
      debugPrint("Lỗi Unsigned Upload: $e");
      return null;
    }
  }
}
