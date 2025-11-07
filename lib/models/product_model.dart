import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  // --- USAMOS 'id' PARA EL ID DEL DOCUMENTO ---
  String id; 
  final String name;
  final String productType;
  final String imageUrl;
  final List<String> ingredients;
  final double priceNormal;
  final double? priceCombo;
  final double? discountPrice;
  final bool isVisible;

  ProductModel({
    required this.id,
    required this.name,
    required this.productType,
    this.imageUrl = '',
    this.ingredients = const [],
    required this.priceNormal,
    this.priceCombo,
    this.discountPrice,
    this.isVisible = true,
  });

  factory ProductModel.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      // --- USAMOS doc.id ---
      id: doc.id, 
      name: data['name'] ?? '',
      productType: data['productType'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      ingredients: List<String>.from(data['ingredients'] ?? []),
      priceNormal: (data['priceNormal'] ?? 0.0).toDouble(),
      priceCombo: (data['priceCombo'] as num?)?.toDouble(),
      discountPrice: (data['discountPrice'] as num?)?.toDouble(),
      isVisible: data['isVisible'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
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
}