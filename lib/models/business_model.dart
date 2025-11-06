import 'package:cloud_firestore/cloud_firestore.dart';

class BusinessModel {
  final String uid; // ID del documento
  final String authUid; // ID del usuario de Auth (para el login del comercio)
  String name;
  String description;
  String businessType;
  GeoPoint location;
  List<String> imageUrls;
  bool isVisible;
  bool isPrivileged;
  double averageRating; // Promedio de calificaciones

  BusinessModel({
    required this.uid,
    required this.authUid,
    required this.name,
    required this.description,
    required this.businessType,
    required this.location,
    required this.imageUrls,
    this.isVisible = true,
    this.isPrivileged = false,
    this.averageRating = 0.0,
  });

  // Convertir a Map para Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // Guardamos el ID también en el documento
      'authUid': authUid,
      'name': name,
      'description': description,
      'businessType': businessType,
      'location': location,
      'imageUrls': imageUrls,
      'isVisible': isVisible,
      'isPrivileged': isPrivileged,
      'averageRating': averageRating,
    };
  }

  // Crear desde un DocumentSnapshot de Firestore
  factory BusinessModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return BusinessModel(
      uid: doc.id, // Usamos el ID del snapshot
      authUid: data['authUid'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      businessType: data['businessType'] ?? '',
      location: data['location'] ?? const GeoPoint(0, 0), // GeoPoint
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      isVisible: data['isVisible'] ?? true,
      isPrivileged: data['isPrivileged'] ?? false,
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
    );
  }
}