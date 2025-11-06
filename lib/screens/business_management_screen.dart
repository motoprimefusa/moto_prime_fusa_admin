import 'package:flutter/material.dart';
import 'package:moto_prime_fusa_admin/models/business_model.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:provider/provider.dart';
// Importaremos el modal que crearemos después
import 'package:moto_prime_fusa_admin/widgets/edit_business_modal.dart'; 
// Importaremos la pantalla de productos que crearemos después
import 'package:moto_prime_fusa_admin/screens/product_management_screen.dart'; 

class BusinessManagementScreen extends StatelessWidget {
  const BusinessManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final businessService = context.read<BusinessService>();

    return Scaffold(
      // El AppBar se maneja desde el AdminDashboard
      body: StreamBuilder<List<BusinessModel>>(
        stream: businessService.streamBusinesses(),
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
                "No hay comercios registrados.\nPresiona '+' para añadir el primero.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          List<BusinessModel> businesses = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: businesses.length,
            itemBuilder: (context, index) {
              BusinessModel business = businesses[index];
              return Card(
                elevation: 3.0,
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: ListTile(
                  leading: CircleAvatar(
                    // Mostramos la primera imagen del local
                    backgroundImage: (business.imageUrls.isNotEmpty && business.imageUrls.first.startsWith('http'))
                        ? NetworkImage(business.imageUrls.first)
                        : null,
                    child: (business.imageUrls.isEmpty || !business.imageUrls.first.startsWith('http'))
                        ? const Icon(Icons.store)
                        : null,
                  ),
                  title: Text("${index + 1}. ${business.name}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${business.businessType} - ${business.description}", maxLines: 1, overflow: TextOverflow.ellipsis,),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Botón para ver productos
                      Tooltip(
                        message: "Ver Productos",
                        child: IconButton(
                          icon: Icon(Icons.shopping_basket, color: Theme.of(context).colorScheme.primary),
                          onPressed: () {
                            // Navegar a la pantalla de productos de ESTE comercio
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => ProductManagementScreen(business: business),
                              ),
                            );
                          },
                        ),
                      ),
                      // Botón para editar
                      Tooltip(
                        message: "Editar Comercio",
                        child: IconButton(
                          icon: Icon(Icons.edit, color: Colors.grey[700]),
                          onPressed: () {
                            _showEditBusinessModal(context, businessService, business: business);
                          },
                        ),
                      ),
                      // Botón para eliminar
                      Tooltip(
                        message: "Eliminar Comercio",
                        child: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            // Añadir confirmación de borrado
                            _showDeleteConfirmation(context, businessService, business);
                          },
                        ),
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
          // Mostrar modal para CREAR nuevo comercio
           _showEditBusinessModal(context, businessService);
        },
        tooltip: "Nuevo Comercio",
        child: const Icon(Icons.add_business),
      ),
    );
  }

  void _showEditBusinessModal(BuildContext context, BusinessService businessService, {BusinessModel? business}) {
    showDialog(
      context: context,
      barrierDismissible: false, // Evitar que se cierre al hacer clic fuera
      builder: (BuildContext dialogContext) {
        // Usamos un Dialog más grande para el formulario complejo
        return Dialog(
          insetPadding: EdgeInsets.all(MediaQuery.of(context).size.width * 0.05), // 5% de margen
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800), // Ancho máximo
            child: EditBusinessModal(
              business: business, // null si es nuevo, o el objeto si es para editar
              businessService: businessService,
            ),
          ),
        );
      },
    );
  }

  void _showDeleteConfirmation(
  BuildContext context,
  BusinessService businessService,
  BusinessModel business,
) {
  showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text("Confirmar Eliminación"),
        content: Text(
          "¿Estás seguro de que deseas eliminar ${business.name}?\n\n"
          "ADVERTENCIA:\nEsta acción borrará el comercio y su perfil de usuario en Firestore. "
          "El usuario de Autenticación (login) deberá ser borrado manualmente desde la consola de Firebase.\n\n"
          "Esta acción no se puede deshacer."
        ),
        actions: [
          TextButton(
            child: const Text("Cancelar"),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Eliminar"),
            onPressed: () async {
              try {
                await businessService.deleteBusiness(business);

                // ✅ Verificamos que el contexto siga montado antes de usarlo
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Comercio eliminado"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error al eliminar: $e"),
                    backgroundColor: Colors.red,
                  ),
                );
              }

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
            },
          ),
        ],
      );
    },
  );
}

}