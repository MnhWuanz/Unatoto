import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeStepModel {
  final String id;
  final int stepNumber;
  final String title;
  final String description;
  final String image; // Cloudinary URL
  final int timeMinutes; // Thời gian chế biến (phút)
  final String proTip; // Mẹo chuyên nghiệp (Professional Tip)
  final String? videoUrl;

  RecipeStepModel({
    required this.id,
    required this.stepNumber,
    required this.title,
    this.description = '',
    this.image = '',
    this.timeMinutes = 0,
    this.proTip = '',
    this.videoUrl,
  });

  factory RecipeStepModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    return RecipeStepModel(
      id: snapshot.id,
      stepNumber: (data['step_number'] as num?)?.toInt() ?? 1,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      image: data['image'] ?? '',
      timeMinutes: (data['time_minutes'] as num?)?.toInt() ?? 0,
      proTip: data['pro_tip'] ?? '',
      videoUrl: data['video_url'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'step_number': stepNumber,
      'title': title,
      'description': description,
      'image': image,
      'time_minutes': timeMinutes,
      'pro_tip': proTip,
      if (videoUrl != null) 'video_url': videoUrl,
    };
  }
}
