import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  // --- USAMOS 'id' PARA EL ID DEL DOCUMENTO ---
  final String id; 
  final String userId;
  final String userName;
  final String comment;
  final double rating;
  final Timestamp timestamp;

  CommentModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.comment,
    required this.rating,
    required this.timestamp,
  });

  factory CommentModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return CommentModel(
      // --- USAMOS doc.id ---
      id: doc.id, 
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      comment: data['comment'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userName': userName,
      'comment': comment,
      'rating': rating,
      'timestamp': timestamp,
    };
  }
}