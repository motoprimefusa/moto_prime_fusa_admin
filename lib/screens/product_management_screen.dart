import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/models/product_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:moto_prime_fusa_admin/widgets/edit_product_modal.dart';
import 'package:provider/provider.dart';

class ProductManagementScreen extends StatefulWidget {
  final BusinessModel business;

  const ProductManagementScreen({super.key, required this.business});

  @override
  State<ProductManagementScreen> createState() => _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  late List<String> _productTypes;
  late StreamSubscription _typesSubscription;
  final NumberFormat _numberFormatter = NumberFormat.decimalPattern('es');

  @override
  void initState() {
    super.initState();
    _productTypes = [];
    final businessService = context.read<BusinessService>();
    _typesSubscription = businessService.streamProductTypes(widget.business.id).listen((types) {
      if (mounted) {
        setState(() {
          _productTypes = types;
        });
      }
    });
  }

  @override
  void dispose() {
    _typesSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final businessService = context.watch<BusinessService>();
    final brandColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text("Productos de ${widget.business.name}"),
      ),
      body: StreamBuilder<List<ProductModel>>(
        // --- LLAMADA CORREGIDA ---
        stream: businessService.streamProducts(widget.business.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                "No hay productos registrados.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          final List<ProductModel> products = snapshot.data!;

          return ListView.builder(
            itemCount: products.length,
            itemBuilder: (context, index) {
              final ProductModel product = products[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: (product.imageUrl.isNotEmpty
                            ? NetworkImage(product.imageUrl)
                            : const AssetImage('assets/images/logo.png'))
                        as ImageProvider,
                    onBackgroundImageError: (exception, stackTrace) {},
                  ),
                  title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(product.productType, style: TextStyle(color: brandColor)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- LÓGICA DE PRECIO CON DESCUENTO ---
                      _buildPrice(context, product),
                      const SizedBox(width: 16),
                      Chip(
                        label: Text(product.isVisible ? "Visible" : "Oculto"),
                        backgroundColor: product.isVisible ? Colors.green[100] : Colors.grey[200],
                        labelStyle: TextStyle(
                          color: product.isVisible ? Colors.green[800] : Colors.grey[600],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(Icons.edit, color: brandColor),
                        onPressed: () {
                          // --- LLAMADA CORREGIDA ---
                          _showEditProductModal(
                            context,
                            businessService,
                            widget.business.id,
                            product: product
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () {
                          // --- LLAMADA CORREGIDA ---
                          _showDeleteConfirmation(
                            context, 
                            businessService, 
                            widget.business.id, 
                            product
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // --- LLAMADA CORREGIDA ---
          _showEditProductModal(
            context,
            businessService,
            widget.business.id,
            product: null // Es "Crear"
          );
        },
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Producto"),
      ),
    );
  }

  // --- WIDGET AUXILIAR PARA PRECIO ---
  Widget _buildPrice(BuildContext context, ProductModel product) {
    if (product.discountPrice != null && product.discountPrice! > 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            "\$ ${_numberFormatter.format(product.priceNormal)}",
            style: const TextStyle(
              decoration: TextDecoration.lineThrough,
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          Text(
            "\$ ${_numberFormatter.format(product.discountPrice)}",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
              fontSize: 16,
            ),
          ),
        ],
      );
    } else {
      return Text(
        "\$ ${_numberFormatter.format(product.priceNormal)}",
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      );
    }
  }


  // --- LLAMADAS CORREGIDAS ---
  void _showEditProductModal(BuildContext context, BusinessService businessService, String businessId, {ProductModel? product}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => EditProductModal(
        product: product,
        businessId: businessId,
        businessService: businessService,
        productTypes: _productTypes,
        isRestaurant: widget.business.businessType == 'restaurante',
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, BusinessService businessService, String businessId, ProductModel product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar Eliminación"),
        content: Text("¿Estás seguro de que deseas eliminar el producto '${product.name}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () {
              businessService.deleteProduct(businessId, product.id);
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Eliminar"),
          ),
        ],
      ),
    );
  }
}