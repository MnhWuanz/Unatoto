import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  // 🟢 Thông tin lấy từ Cloudinary:
  static const String cloudName = "dwuorfhik";
  static const String apiKey = "113859757875385";
  static const String apiSecret = "e7VRDblAL9fhvDa0IlsA6C7JPNQ";
  static const String uploadPreset = "unatoto_preset";

  final ImagePicker _picker = ImagePicker();

  // 1. Chọn ảnh từ Thư viện hoặc Camera (Trả về XFile tương thích Web & Mobile)
  Future<XFile?> pickImage({bool fromCamera = false}) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
      return pickedFile;
    } catch (e) {
      debugPrint("Lỗi pickImage: $e");
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // CÁCH 1: Signed Upload (Hỗ trợ XFile, Uint8List, File trên Web & Mobile)
  // --------------------------------------------------------------------------
  Future<String?> uploadImageWithApiKey(
    dynamic imageInput, {
    String folderName = "unatoto_dishes",
  }) async {
    if (imageInput == null) return null;

    try {
      final int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      // Tạo chữ ký SHA-1 theo chuẩn Cloudinary: "folder=...&timestamp=...<api_secret>"
      final String stringToSign = "folder=$folderName&timestamp=$timestamp$apiSecret";
      final String signature = sha1.convert(utf8.encode(stringToSign)).toString();

      final uri = Uri.parse(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      );

      final request = http.MultipartRequest("POST", uri)
        ..fields['api_key'] = apiKey
        ..fields['timestamp'] = timestamp.toString()
        ..fields['signature'] = signature
        ..fields['folder'] = folderName;

      // Xử lý nạp File dữ liệu theo từng kiểu dữ liệu (tương thích Web & App)
      if (imageInput is XFile) {
        final Uint8List bytes = await imageInput.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: imageInput.name.isNotEmpty ? imageInput.name : 'upload_${timestamp}.jpg',
          ),
        );
      } else if (imageInput is Uint8List) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            imageInput,
            filename: 'upload_${timestamp}.jpg',
          ),
        );
      } else if (imageInput is File) {
        if (kIsWeb) {
          final Uint8List bytes = await imageInput.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'file',
              bytes,
              filename: 'upload_${timestamp}.jpg',
            ),
          );
        } else {
          request.files.add(await http.MultipartFile.fromPath('file', imageInput.path));
        }
      } else if (imageInput is String) {
        if (imageInput.startsWith('http://') || imageInput.startsWith('https://')) {
          return imageInput; // Nếu đã là URL Cloudinary thì giữ nguyên
        }
        if (!kIsWeb) {
          request.files.add(await http.MultipartFile.fromPath('file', imageInput));
        }
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonMap = jsonDecode(responseData);
        return jsonMap['secure_url'] as String;
      } else {
        debugPrint("Lỗi Signed Upload Cloudinary [${response.statusCode}]: $responseData");
        return null;
      }
    } catch (e) {
      debugPrint("Lỗi Signed Upload: $e");
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // CÁCH 2: Unsigned Upload
  // --------------------------------------------------------------------------
  Future<String?> uploadImageUnsigned(
    dynamic imageInput, {
    String folderName = "unatoto_dishes",
  }) async {
    if (imageInput == null) return null;

    try {
      final uri = Uri.parse(
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      );

      final request = http.MultipartRequest("POST", uri)
        ..fields['upload_preset'] = uploadPreset
        ..fields['folder'] = folderName;

      if (imageInput is XFile) {
        final Uint8List bytes = await imageInput.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: imageInput.name,
          ),
        );
      } else if (imageInput is Uint8List) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            imageInput,
            filename: 'upload_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        );
      } else if (imageInput is File) {
        if (kIsWeb) {
          final Uint8List bytes = await imageInput.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'file',
              bytes,
              filename: 'upload_${DateTime.now().millisecondsSinceEpoch}.jpg',
            ),
          );
        } else {
          request.files.add(await http.MultipartFile.fromPath('file', imageInput.path));
        }
      }

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonMap = jsonDecode(responseData);
        return jsonMap['secure_url'] as String;
      } else {
        debugPrint("Lỗi Unsigned Upload Cloudinary [${response.statusCode}]: $responseData");
        return null;
      }
    } catch (e) {
      debugPrint("Lỗi Unsigned Upload: $e");
      return null;
    }
  }
}
