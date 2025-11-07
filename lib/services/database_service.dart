// --- CORRECCIÓN ---
// Imports correctos con 'package:'
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Colección de usuarios
  late final CollectionReference _usersRef;

  DatabaseService() {
    _usersRef = _db.collection('users').withConverter<UserModel>(
          fromFirestore: (snapshot, _) => UserModel.fromSnapshot(snapshot),
          toFirestore: (user, _) => user.toJson(),
        );
  }

  // --- MÉTODO NUEVO ---
  // Obtener el stream de un solo usuario (para AuthWrapper)
  Stream<UserModel?> getUserStream(String uid) {
    return _usersRef.doc(uid).snapshots().map((snapshot) {
      if (snapshot.exists) {
        return snapshot.data() as UserModel;
      }
      return null;
    });
  }

  // Obtener el stream de TODOS los usuarios (para la lista de admin)
  Stream<List<UserModel>> getUsersStream() {
    return _usersRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.data() as UserModel).toList();
    });
  }

  // --- MÉTODO NUEVO: Upsert (Update/Insert) ---
  // Crea o actualiza un usuario en Firestore.
  // Lo usaremos después del login de Google.
  Future<void> upsertUser(UserModel user) {
    return _usersRef.doc(user.uid).set(user, SetOptions(merge: true));
  }

  // Actualizar un usuario existente (el que usa el modal)
  Future<void> updateUser(UserModel user) {
    return _usersRef.doc(user.uid).update(user.toJson());
  }

  // Eliminar un usuario de Firestore (NO de Auth)
  // --- CORRECCIÓN: Nombre era deleteUserFromFirestore ---
  Future<void> deleteUser(String uid) {
    return _usersRef.doc(uid).delete();
  }
}

