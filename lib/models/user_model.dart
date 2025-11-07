// --- CORRECCIÓN ---
// La ruta de importación debe ser 'package:', no 'lib/models/package...'
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String phoneNumber;
  final List<String> roles; // ['admin', 'cliente', 'comercio', 'conductor']
  final String provider;  // 'password', 'google.com'

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.phoneNumber = '',
    this.roles = const ['cliente'], // Por defecto es 'cliente'
    required this.provider,
  });

  // Convertir un UserModel a un mapa (para subir a Firestore)
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'roles': roles,
      'provider': provider,
    };
  }

  // Crear un UserModel desde un DocumentSnapshot de Firestore
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      // Asegurarnos de que 'roles' sea una List<String>
      roles: List<String>.from(map['roles'] ?? ['cliente']),
      provider: map['provider'] ?? 'password',
    );
  }

  factory UserModel.fromSnapshot(DocumentSnapshot doc) {
    return UserModel.fromMap(doc.data() as Map<String, dynamic>);
  }
}

