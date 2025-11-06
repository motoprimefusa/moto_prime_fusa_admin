import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/models/comment_model.dart';
import 'package:moto_prime_fusa_admin/models/product_model.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart'; // Reutilizaremos el user_model para el rol

class BusinessService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  // Necesitaremos una instancia secundaria de Firebase Auth para crear usuarios
  // (Asumimos que la app principal está logueada como admin)


  // --- COLECCIONES ---
  late final CollectionReference _businessesRef;
  late final CollectionReference _businessTypesRef;
  late final CollectionReference _usersRef; // Para crear el perfil del comercio

  BusinessService() {
    _businessesRef = _db.collection('businesses');
    _businessTypesRef = _db.collection('businessTypes');
    _usersRef = _db.collection('users');
  }

  // --- SERVICIOS DE COMERCIOS (Businesses) ---

  // Obtener stream de todos los comercios
  Stream<List<BusinessModel>> streamBusinesses() {
    return _businessesRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return BusinessModel.fromSnapshot(doc);
      }).toList();
    });
  }

  // Crear un nuevo comercio (¡Acción compleja!)
  Future<String> createBusiness({
    required String name,
    required String businessType,
    required String description,
    required GeoPoint location,
    required List<String> imageUrls,
    // Datos para el login del comercio
    required String email,
    required String password,
  }) async {
    // ¡¡ADVERTENCIA DE SEGURIDAD!!
    // Crear un usuario (email/pass) para OTRA persona desde el cliente
    // es una operación de seguridad muy sensible. Firebase lo bloquea por defecto
    // para evitar abusos.
    // La forma 100% correcta es usando **Cloud Functions** (un backend).
    
    // --- SOLUCIÓN ALTERNATIVA (Requiere una app de Firebase secundaria) ---
    // Por simplicidad para esta demo, asumiremos que no podemos crear el usuario de Auth
    // desde aquí. Lo que haremos será:
    // 1. Crear el *documento* del comercio en Firestore.
    // 2. Crear el *perfil* del usuario en /users con el rol 'comercio'.
    // 3. El admin tendrá que ir a Firebase Auth y crear el usuario (email/pass)
    //    manualmente, y luego copiar/pegar el UID de Auth en el documento
    //    del comercio (en el campo 'authUid').
    
    // --- SIMULACIÓN (para que funcione ahora) ---
    try {
      // 1. Crear el perfil de usuario primero (aquí generamos un UID temporal si no podemos crear el de Auth)
      // Como no podemos crear el usuario de Auth, dejaremos el authUid temporalmente vacío
      // y crearemos el documento de usuario con un ID aleatorio.
      
      DocumentReference userDocRef = _usersRef.doc(); // ID aleatorio
      String tempAuthUid = userDocRef.id;

      UserModel businessUser = UserModel(
        uid: tempAuthUid,
        email: email, // Guardamos el email deseado
        displayName: name,
        phoneNumber: '', // El admin lo puede añadir luego
        provider: 'password', // Asignado
        roles: ['comercio'], // <-- ROL CLAVE
      );
      await userDocRef.set(businessUser.toMap());

      // 2. Crear el documento del comercio en Firestore
      DocumentReference businessDocRef = _businessesRef.doc(); // ID aleatorio
      BusinessModel newBusiness = BusinessModel(
        uid: businessDocRef.id,
        authUid: tempAuthUid, // Vinculamos al perfil de usuario que creamos
        name: name,
        businessType: businessType,
        description: description,
        location: location,
        imageUrls: imageUrls,
        isVisible: true,
        isPrivileged: false,
      );
      
      await businessDocRef.set(newBusiness.toMap());

      return "Success";
    } catch (e) {
      print("Error creando comercio: $e");
      return "Error al crear el comercio. $e";
    }
  }

  // Actualizar un comercio
  Future<void> updateBusiness(BusinessModel business) async {
    return _businessesRef.doc(business.uid).update(business.toMap());
  }

  // Actualizar el correo/contraseña del comercio (en el perfil de /users)
  Future<void> updateBusinessCredentials(String authUid, String newEmail) async {
    // NOTA: Cambiar la contraseña de forma segura requiere Cloud Functions
    // o reautenticación. Solo actualizaremos el email en el perfil.
    await _usersRef.doc(authUid).update({'email': newEmail});
  }

  // Eliminar un comercio
  Future<void> deleteBusiness(BusinessModel business) async {
    // ¡¡PELIGRO!! Borrar sub-colecciones (productos, comentarios)
    // requiere Cloud Functions para hacerlo de forma segura y completa.
    // Por ahora, solo borramos el documento principal del comercio
    // y su perfil de usuario asociado.
    
    // 1. Borrar documento de comercio
    await _businessesRef.doc(business.uid).delete();
    // 2. Borrar perfil de usuario
    await _usersRef.doc(business.authUid).delete();
    
    // 3. El usuario de AUTHENTICATION seguirá existiendo.
    // Debe ser borrado manualmente desde la consola de Firebase.
  }

  // --- SERVICIOS DE TIPOS DE COMERCIO ---
  
  Stream<List<String>> streamBusinessTypes() {
     return _businessTypesRef.doc('types').snapshots().map((doc) {
      if (!doc.exists) return [];
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      return List<String>.from(data['list'] ?? []);
    });
  }

  Future<void> addBusinessType(String newType) async {
    // Firestore no distingue mayúsculas/minúsculas, así que lo normalizamos
    String formattedType = newType.toLowerCase().trim();
    if (formattedType.isEmpty) return;
    
    return _businessTypesRef.doc('types').set({
      'list': FieldValue.arrayUnion([formattedType])
    }, SetOptions(merge: true));
  }

  // --- SERVICIOS DE PRODUCTOS (Anidados) ---
  
  // Obtener stream de productos de UN comercio
  Stream<List<ProductModel>> streamProducts(String businessUid) {
    return _businessesRef
        .doc(businessUid)
        .collection('products')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ProductModel.fromSnapshot(doc);
      }).toList();
    });
  }

  // Crear un nuevo producto
  Future<void> addProduct(String businessUid, ProductModel productData) async {
    DocumentReference docRef = _businessesRef.doc(businessUid).collection('products').doc();
    // Usamos el ID generado por el docRef
    ProductModel newProduct = ProductModel(
      uid: docRef.id, // Asignamos el ID
      name: productData.name,
      productType: productData.productType,
      imageUrl: productData.imageUrl,
      ingredients: productData.ingredients,
      priceNormal: productData.priceNormal,
      priceCombo: productData.priceCombo,
      discountPrice: productData.discountPrice,
      isVisible: productData.isVisible,
    );
    await docRef.set(newProduct.toMap());
  }

  // Actualizar un producto
  Future<void> updateProduct(String businessUid, ProductModel product) async {
    return _businessesRef
        .doc(businessUid)
        .collection('products')
        .doc(product.uid)
        .update(product.toMap());
  }

  // Eliminar un producto
  Future<void> deleteProduct(String businessUid, String productUid) async {
    return _businessesRef
        .doc(businessUid)
        .collection('products')
        .doc(productUid)
        .delete();
  }

  // --- SERVICIOS DE TIPOS DE PRODUCTO (Anidados) ---
  // Guardamos los tipos DENTRO de cada comercio
  Stream<List<String>> streamProductTypes(String businessUid) {
     return _businessesRef.doc(businessUid).collection('productTypes').doc('types').snapshots().map((doc) {
      if (!doc.exists) return [];
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      return List<String>.from(data['list'] ?? []);
    });
  }

  Future<void> addProductType(String businessUid, String newType) {
    String formattedType = newType.trim();
    if (formattedType.isEmpty) return Future.value();
    
    return _businessesRef.doc(businessUid).collection('productTypes').doc('types').set({
      'list': FieldValue.arrayUnion([formattedType])
    }, SetOptions(merge: true));
  }

  // --- SERVICIOS DE COMENTARIOS (Anidados) ---
  Stream<List<CommentModel>> streamComments(String businessUid) {
     return _businessesRef
        .doc(businessUid)
        .collection('comments')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return CommentModel.fromSnapshot(doc);
      }).toList();
    });
  }

  Future<void> deleteComment(String businessUid, String commentUid) async {
    await _businessesRef
        .doc(businessUid)
        .collection('comments')
        .doc(commentUid)
        .delete();
    // ¡¡IMPORTANTE!! Después de borrar un comentario, deberíamos
    // recalcular el 'averageRating' del comercio.
    // Esto es lógica de Cloud Functions, muy complejo para el cliente.
  }

  // (Simulación de creación de comentario de prueba)
  Future<void> addTestComment(String businessUid) async {
    DocumentReference docRef = _businessesRef.doc(businessUid).collection('comments').doc();
    CommentModel testComment = CommentModel(
      uid: docRef.id,
      userId: 'test_user_id',
      userName: 'Cliente de Prueba',
      comment: 'Este es un comentario de prueba generado por el admin.',
      rating: 4,
      timestamp: Timestamp.now(),
    );
    await docRef.set(testComment.toMap());
    // (Aquí también recalcularíamos el rating)
  }
}