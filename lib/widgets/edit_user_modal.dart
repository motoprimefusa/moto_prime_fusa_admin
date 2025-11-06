import 'package:flutter/material.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart'; // --- CORRECCIÓN: UserModel ---
import 'package:moto_prime_fusa_admin/services/database_service.dart';

class EditUserModal extends StatefulWidget {
  final UserModel user; // --- CORRECCIÓN: UserModel ---
  final DatabaseService dbService;

  const EditUserModal({
    super.key,
    required this.user,
    required this.dbService,
  });

  @override
  State<EditUserModal> createState() => _EditUserModalState();
}

class _EditUserModalState extends State<EditUserModal> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late Map<String, bool> _roles;

  final List<String> _allRoles = ['admin', 'comercio', 'cliente', 'conductor'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.displayName);
    _phoneController = TextEditingController(text: widget.user.phoneNumber);
    
    _roles = {};
    for (String role in _allRoles) {
      _roles[role] = widget.user.roles.contains(role);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onSave() {
    // Convertir el mapa de roles a una lista de strings
    final List<String> updatedRolesList = [];
    _roles.forEach((role, isSelected) {
      if (isSelected) {
        updatedRolesList.add(role);
      }
    });

    // Crear el objeto UserModel actualizado
    // --- CORRECCIÓN: UserModel ---
    final updatedUser = UserModel(
      uid: widget.user.uid,
      email: widget.user.email,
      displayName: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      roles: updatedRolesList,
      provider: widget.user.provider,
    );

    // Llamar al servicio de base de datos
    widget.dbService.updateUser(updatedUser);

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      surfaceTintColor: Colors.white,
      title: Text("Editar Usuario: ${widget.user.email}"),
      content: SizedBox(
        width: 500, // Ancho fijo para el modal
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: "Nombre Completo",
                  icon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: "Número de Celular",
                  icon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 24),
              const Text("Roles de Usuario", style: TextStyle(fontWeight: FontWeight.bold)),
              const Divider(),
              // Generar Checkboxes para los roles
              ..._allRoles.map((role) {
                return CheckboxListTile(
                  title: Text(role),
                  value: _roles[role],
                  onChanged: (bool? value) {
                    setState(() {
                      _roles[role] = value ?? false;
                    });
                  },
                );
              })
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          child: Text("Cancelar", style: TextStyle(color: Colors.grey[700])),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        FilledButton.icon(
          icon: const Icon(Icons.save),
          label: const Text("Guardar Cambios"),
          onPressed: _onSave,
        ),
      ],
    );
  }
}

