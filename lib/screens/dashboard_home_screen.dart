import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

class DashboardHomeScreen extends StatelessWidget {
  const DashboardHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<User?>();
    final Color brandOrange = Theme.of(context).colorScheme.primary;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.admin_panel_settings_outlined,
            size: 80,
            color: Colors.grey[700],
          ),
          const SizedBox(height: 16),
          Text(
            "¡Bienvenido, Administrador!",
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Has iniciado sesión como:",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          if (user != null)
            SelectableText(
              user.email ?? "Correo no disponible",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: brandOrange,
              ),
            ),
          const SizedBox(height: 32),
          const Text(
            "Usa el menú de la izquierda para navegar.",
            style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

