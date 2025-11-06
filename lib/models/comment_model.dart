import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String uid;
  final String userId;
  final String userName;
  final String comment;
  final int rating;
  final Timestamp timestamp;

  CommentModel({
    required this.uid,
    required this.userId,
    required this.userName,
    required this.comment,
    required this.rating,
    required this.timestamp,
  });

  factory CommentModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return CommentModel(
      uid: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anónimo',
      comment: data['comment'] ?? '',
      rating: data['rating'] ?? 0,
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'userId': userId,
      'userName': userName,
      'comment': comment,
      'rating': rating,
      'timestamp': timestamp,
    };
  }
}