import 'package:flutter/material.dart';
// --- CORRECCIÓN ---
// Import correcto con 'package:'
import 'package:moto_prime_fusa_admin/services/auth_service.dart';
import 'package:provider/provider.dart';

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // --- CORRECCIÓN: AuthService SÍ se encontrará ahora ---
    final authService = context.read<AuthService>();
    final Color brandOrange = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.gpp_bad_outlined,
              size: 80,
              color: Colors.red[700],
            ),
            const SizedBox(height: 24),
            Text(
              "Acceso Denegado",
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.grey[800],
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              "No tienes permisos de administrador para acceder a este panel.",
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.logout),
              label: const Text("Volver al Login"),
              style: ElevatedButton.styleFrom(
                backgroundColor: brandOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                authService.logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}

