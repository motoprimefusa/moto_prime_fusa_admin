import 'package:flutter/material.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart'; // --- CORRECCIÓN: UserModel ---
import 'package:moto_prime_fusa_admin/services/database_service.dart';
import 'package:moto_prime_fusa_admin/widgets/edit_user_modal.dart';
import 'package:provider/provider.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dbService = context.read<DatabaseService>();
    final Color brandOrange = Theme.of(context).colorScheme.primary;
    final Color onSurface = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: StreamBuilder<List<UserModel>>( // --- CORRECCIÓN: UserModel ---
        // --- CORRECCIÓN: getUsersStream ---
        stream: dbService.getUsersStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No hay usuarios registrados."));
          }

          final users = snapshot.data!;

          // Usamos un DataTable para una vista profesional
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 60), // Menos el ancho del NavRail
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(Colors.grey[200]),
                dataRowMaxHeight: 64.0, // Más altura para los chips
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('Nombre')),
                  DataColumn(label: Text('Email')),
                  DataColumn(label: Text('Celular')),
                  DataColumn(label: Text('Roles')),
                  DataColumn(label: Text('Acciones')),
                ],
                rows: users.asMap().entries.map((entry) {
                  int idx = entry.key;
                  UserModel user = entry.value; // --- CORRECCIÓN: UserModel ---

                  return DataRow(cells: [
                    DataCell(Text((idx + 1).toString())),
                    DataCell(Text(user.displayName)),
                    DataCell(SelectableText(user.email)),
                    DataCell(Text(user.phoneNumber.isEmpty ? "N/A" : user.phoneNumber)),
                    DataCell(
                      Wrap(
                        spacing: 4.0,
                        runSpacing: 4.0,
                        children: user.roles.map((role) {
                          Color chipColor = Colors.grey;
                          if (role == 'admin') chipColor = brandOrange;
                          if (role == 'comercio') chipColor = Colors.blue;
                          if (role == 'conductor') chipColor = Colors.green;
                          if (role == 'cliente') chipColor = Colors.purple;
                          
                          return Chip(
                            label: Text(role),
                            labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
                            backgroundColor: chipColor,
                            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 0.0),
                          );
                        }).toList(),
                      ),
                    ),
                    DataCell(Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, color: onSurface.withValues(alpha: 0.7)),
                          tooltip: "Editar Usuario",
                          onPressed: () {
                            _showEditUserModal(context, user, dbService); // --- CORRECCIÓN: UserModel ---
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red[700]),
                          tooltip: "Eliminar Usuario",
                          onPressed: () {
                            _showDeleteConfirmation(context, user, dbService); // --- CORRECCIÓN: UserModel ---
                          },
                        ),
                      ],
                    )),
                  ]);
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  // --- CORRECCIÓN: UserModel ---
  void _showEditUserModal(BuildContext context, UserModel user, DatabaseService dbService) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return EditUserModal(user: user, dbService: dbService);
      },
    );
  }

  // --- CORRECCIÓN: UserModel ---
  void _showDeleteConfirmation(BuildContext context, UserModel user, DatabaseService dbService) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          surfaceTintColor: Colors.white,
          title: const Text("Confirmar Eliminación"),
          content: Text("¿Estás seguro de que deseas eliminar el perfil de ${user.displayName}?\n\nEsto solo lo elimina de la base de datos de perfiles, no de la autenticación de Google/Email."),
          actions: [
            TextButton(
              child: Text("Cancelar", style: TextStyle(color: Colors.grey[700])),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red[700]),
              child: const Text("Eliminar"),
              onPressed: () {
                // --- CORRECCIÓN: deleteUser ---
                dbService.deleteUser(user.uid);
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

