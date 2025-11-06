import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // <-- 1. Importar el paquete
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/models/product_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:moto_prime_fusa_admin/widgets/edit_product_modal.dart';
import 'package:provider/provider.dart';

class ProductManagementScreen extends StatelessWidget {
  final BusinessModel business;

  const ProductManagementScreen({super.key, required this.business});

  @override
  Widget build(BuildContext context) {
    final businessService = context.read<BusinessService>();
    final Color brandOrange = Theme.of(context).colorScheme.primary;

    // --- 2. Crear el formateador de números ---
    // Usamos el locale 'es' (español) que usa '.' como separador de miles.
    final numberFormatter = NumberFormat.decimalPattern('es');
    // ------------------------------------------

    return Scaffold(
      appBar: AppBar(
        title: Text("Productos de ${business.name}"),
      ),
      body: StreamBuilder<List<ProductModel>>(
        stream: businessService.streamProducts(business.uid),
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
                "Este comercio no tiene productos.\nPresiona '+' para añadir el primero.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
            );
          }

          List<ProductModel> products = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: products.length,
            itemBuilder: (context, index) {
              ProductModel product = products[index];
              bool onDiscount = (product.discountPrice ?? 0) > 0;
              bool isRestaurant = business.businessType == "restaurante";

              return Card(
                elevation: 3.0,
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                color: product.isVisible ? Colors.white : Colors.grey[200],
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: (product.imageUrl.isNotEmpty && product.imageUrl.startsWith('http'))
                      ? NetworkImage(product.imageUrl)
                      : null,
                    child: (product.imageUrl.isEmpty || !product.imageUrl.startsWith('http'))
                      ? const Icon(Icons.fastfood)
                      : null,
                  ),
                  title: Text(
                    "${index + 1}. ${product.name}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: product.isVisible ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(product.productType),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // --- 3. Aplicar el formateador a los precios ---
                      if (onDiscount)
                        Text(
                          // Antes: "\$${product.priceNormal.toStringAsFixed(0)}"
                          "\$ ${numberFormatter.format(product.priceNormal)}", // <-- MODIFICADO
                          style: const TextStyle(
                            color: Colors.grey,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      const SizedBox(width: 4),
                      Text(
                        // Antes: onDiscount ? "\$${product.discountPrice!...}" : "\$${product.priceNormal...}"
                        onDiscount
                            ? "\$ ${numberFormatter.format(product.discountPrice!)}" // <-- MODIFICADO
                            : "\$ ${numberFormatter.format(product.priceNormal)}",   // <-- MODIFICADO
                        style: TextStyle(
                          color: onDiscount ? Colors.red : brandOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (isRestaurant && product.priceCombo != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: Chip(
                            // Antes: "Combo: \$${product.priceCombo!...}"
                            label: Text("Combo: \$ ${numberFormatter.format(product.priceCombo!)}"), // <-- MODIFICADO
                            backgroundColor: brandOrange.withOpacity(0.1),
                            labelStyle: TextStyle(color: brandOrange),
                            padding: EdgeInsets.zero,
                          ),
                        ),

                      // --- Botones (se mantienen igual) ---
                      IconButton(
                        icon: Icon(Icons.edit, color: Colors.grey[700]),
                        tooltip: "Editar Producto",
                        onPressed: () {
                          _showEditProductModal(context, businessService, business.uid, product: product);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: "Eliminar Producto",
                        onPressed: () {
                          _showDeleteConfirmation(context, businessService, business.uid, product);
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
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showEditProductModal(context, businessService, business.uid);
        },
        tooltip: "Nuevo Producto",
        child: const Icon(Icons.add_shopping_cart),
      ),
    );
  }

  void _showEditProductModal(BuildContext context, BusinessService businessService, String businessUid, {ProductModel? product}) {
     showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          insetPadding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.1),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: EditProductModal(
              businessService: businessService,
              businessUid: businessUid,
              product: product,
              isRestaurant: business.businessType == "restaurante",
            ),
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context, BusinessService businessService, String businessUid, ProductModel product) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("Confirmar Eliminación"),
          content: Text("¿Estás seguro de que deseas eliminar ${product.name}? Esta acción no se puede deshacer."),
          actions: [
            TextButton(
              child: const Text("Cancelar"),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Eliminar"),
              onPressed: () {
                businessService.deleteProduct(businessUid, product.uid);
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }
}