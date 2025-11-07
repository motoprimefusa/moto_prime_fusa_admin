import 'dart:async';
import 'package:firebase_storage/firebase_storage.dart';
// --- IMPORT CORREGIDO (gracias a 'flutter pub add image_picker') ---
import 'package:image_picker/image_picker.dart'; 

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  Future<String> uploadBusinessImage(XFile file, String businessId) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final Reference ref = _storage.ref().child('businesses/$businessId/$fileName');
      
      final UploadTask uploadTask = ref.putData(await file.readAsBytes());

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      //print("Error al subir imagen de comercio: $e");
      throw Exception("Error al subir imagen");
    }
  }

  Future<String> uploadProductImage(XFile file, String businessId, String productName) async {
    try {
      final String cleanProductName = productName.replaceAll(RegExp(r'\s+'), '_').toLowerCase();
      final String fileName = '${cleanProductName}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      final Reference ref = _storage.ref().child('businesses/$businessId/products/$fileName');
      
      final UploadTask uploadTask = ref.putData(await file.readAsBytes());

      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print("Error al subir imagen de producto: $e");
      throw Exception("Error al subir imagen");
    }
  }

  Future<XFile?> pickImageFromGallery() async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      return file;
    } catch (e) {
      print("Error al seleccionar imagen: $e");
      return null;
    }
  }
}