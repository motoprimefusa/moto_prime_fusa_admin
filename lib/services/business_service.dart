import 'package:cloud_firestore/cloud_firestore.dart';
// --- IMPORTS LIMPIOS Y CORRECTOS ---
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/models/comment_model.dart';
import 'package:moto_prime_fusa_admin/models/product_model.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart';

class BusinessService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- REFERENCIAS CON CONVERTERS ---
  CollectionReference<BusinessModel> get _businessesRef =>
      _db.collection('businesses').withConverter<BusinessModel>(
          fromFirestore: (snapshot, _) => BusinessModel.fromSnapshot(snapshot),
          toFirestore: (business, _) => business.toJson(),
        );

  CollectionReference<UserModel> get _usersRef =>
      _db.collection('users').withConverter<UserModel>(
          fromFirestore: (snapshot, _) => UserModel.fromSnapshot(snapshot),
          toFirestore: (user, _) => user.toJson(),
        );
  
  CollectionReference<ProductModel> _productsRef(String businessId) =>
      _businessesRef.doc(businessId).collection('products').withConverter<ProductModel>(
          fromFirestore: (snapshot, _) => ProductModel.fromSnapshot(snapshot),
          toFirestore: (product, _) => product.toJson(),
        );
  
  CollectionReference<CommentModel> _commentsRef(String businessId) =>
      _businessesRef.doc(businessId).collection('comments').withConverter<CommentModel>(
          fromFirestore: (snapshot, _) => CommentModel.fromSnapshot(snapshot),
          toFirestore: (comment, _) => comment.toJson(),
        );
  // --- FIN REFERENCIAS ---


  // --- Gestión de Comercios ---
  Stream<List<BusinessModel>> streamBusinesses() {
    return _businessesRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.data()).toList();
    });
  }
  Stream<List<String>> streamBusinessTypes() {
    return _db.collection('businessTypes').doc('types').snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return <String>[];
      }
      List<dynamic> list = doc.data()!['list'] ?? [];
      return list.map((item) => item.toString()).toList();
    });
  }
  Future<void> createBusinessType(String type) async {
    final docRef = _db.collection('businessTypes').doc('types');
    return docRef.set({
      'list': FieldValue.arrayUnion([type.toLowerCase().trim()])
    }, SetOptions(merge: true));
  }
  
  // --- MÉTODOS DE CRUD CON ARGUMENTOS CORREGIDOS ---
  Future<void> createBusiness(Map<String, dynamic> businessData) async {
    // Esta función es un HACK temporal como discutimos.
    // El admin debe poner el UID de Auth manualmente.
    String tempAuthUid = businessData['authUid'] ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';
    
    // Crear el perfil de usuario
    UserModel businessUser = UserModel(
      uid: tempAuthUid,
      email: businessData['email'] ?? 'temp@email.com',
      displayName: businessData['name'] ?? 'Comercio Sin Nombre',
      roles: ['comercio'],
      provider: 'password',
    );
    await _usersRef.doc(tempAuthUid).set(businessUser);

    // Crear el comercio
    await _businessesRef.add(
      BusinessModel(
        id: '', // Firestore lo genera
        authUid: tempAuthUid,
        name: businessData['name'],
        description: businessData['description'],
        businessType: businessData['businessType'],
        location: businessData['location'],
        imageUrls: businessData['imageUrls'],
        isVisible: businessData['isVisible'],
        isPrivileged: businessData['isPrivileged'],
        schedule: businessData['schedule'] != null 
          ? (businessData['schedule'] as Map<String, dynamic>).map((k, v) => MapEntry(k, ScheduleDay.fromMap(v)))
          : null,
      )
    );
  }

  Future<void> updateBusiness(String businessId, Map<String, dynamic> businessData) async {
    return _businessesRef.doc(businessId).update(businessData);
  }

  Future<void> updateTemporaryClosure(String businessId, bool isClosed) {
    return _businessesRef.doc(businessId).update({'isTemporarilyClosed': isClosed});
  }

  Future<void> deleteBusiness(String businessId) {
    // Recordatorio: No borra sub-colecciones
    return _businessesRef.doc(businessId).delete();
  }
  
  // --- Gestión de Productos ---
  Stream<List<ProductModel>> streamProducts(String businessId) {
    return _productsRef(businessId).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.data()).toList();
    });
  }

  Future<void> createProduct(String businessId, ProductModel product) {
    // No pasamos el ID, add() lo genera
    return _productsRef(businessId).add(product);
  }

  Future<void> updateProduct(String businessId, ProductModel product) {
    return _productsRef(businessId).doc(product.id).update(product.toJson());
  }

  Future<void> deleteProduct(String businessId, String productId) {
    return _productsRef(businessId).doc(productId).delete();
  }

  Stream<List<String>> streamProductTypes(String businessId) {
    return _db.collection('businesses').doc(businessId).collection('productTypes').doc('types').snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return <String>[];
      List<dynamic> list = doc.data()!['list'] ?? [];
      return list.map((item) => item.toString()).toList();
    });
  }

  Future<void> createProductType(String businessId, String type) async {
    final docRef = _db.collection('businesses').doc(businessId).collection('productTypes').doc('types');
    return docRef.set({
      'list': FieldValue.arrayUnion([type.toLowerCase().trim()])
    }, SetOptions(merge: true));
  }

  // --- Gestión de Comentarios ---
  Stream<List<CommentModel>> streamComments(String businessId) {
    return _commentsRef(businessId).orderBy('timestamp', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.data()).toList();
    });
  }

  Future<void> deleteComment(String businessId, String commentId) {
    return _commentsRef(businessId).doc(commentId).delete();
  }

  Future<void> addTestComment(String businessId, String commentText, double rating) {
    final newComment = CommentModel(
      id: '', // Firestore lo genera
      userId: 'admin_test',
      userName: 'Admin (Prueba)',
      comment: commentText,
      rating: rating,
      timestamp: Timestamp.now(),
    );
    return _commentsRef(businessId).add(newComment);
  }
}