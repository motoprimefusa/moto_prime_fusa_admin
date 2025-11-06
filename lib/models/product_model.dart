import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String uid; // ID del documento
  String name;
  String productType;
  String imageUrl;
  List<String> ingredients;
  double priceNormal;
  double? priceCombo; // Opcional
  double? discountPrice; // Opcional
  bool isVisible;

  ProductModel({
    required this.uid,
    required this.name,
    required this.productType,
    required this.imageUrl,
    required this.ingredients,
    required this.priceNormal,
    this.priceCombo,
    this.discountPrice,
    this.isVisible = true,
  });

  // Convertir a Map para Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'productType': productType,
      'imageUrl': imageUrl,
      'ingredients': ingredients,
      'priceNormal': priceNormal,
      'priceCombo': priceCombo,
      'discountPrice': discountPrice,
      'isVisible': isVisible,
    };
  }

  // Crear desde un DocumentSnapshot de Firestore
  factory ProductModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      uid: doc.id,
      name: data['name'] ?? '',
      productType: data['productType'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      ingredients: List<String>.from(data['ingredients'] ?? []),
      priceNormal: (data['priceNormal'] ?? 0.0).toDouble(),
      priceCombo: (data['priceCombo'])?.toDouble(), // Puede ser null
      discountPrice: (data['discountPrice'])?.toDouble(), // puede ser null
      isVisible: data['isVisible'] ?? true,
    );
  }
}