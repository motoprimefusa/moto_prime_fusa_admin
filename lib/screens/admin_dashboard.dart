import 'package:flutter/material.dart';
import 'package:moto_prime_fusa_admin/screens/business_management_screen.dart'; // <-- 1. Importar
import 'package:moto_prime_fusa_admin/screens/dashboard_home_screen.dart';
import 'package:moto_prime_fusa_admin/screens/user_management_screen.dart';
import 'package:moto_prime_fusa_admin/services/auth_service.dart';
import 'package:provider/provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0; // Para controlar la pantalla seleccionada

  // Lista de pantallas que se mostrarán
  static const List<Widget> _widgetOptions = <Widget>[
    DashboardHomeScreen(),    // Índice 0
    UserManagementScreen(),   // Índice 1
    BusinessManagementScreen(), // <-- 2. Añadir a la lista (Índice 2)
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final Color brandOrange = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard Moto Prime Fusa"),
        actions: [
          Tooltip(
            message: "Cerrar Sesión",
            child: IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                _showLogoutConfirmation(context, authService);
              },
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Row(
        children: [
          // --- MENÚ LATERAL (NavigationRail) ---
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onItemTapped,
            labelType: NavigationRailLabelType.all, // Muestra etiquetas
            backgroundColor: Colors.white,
            indicatorColor: brandOrange.withValues(alpha: 0.1),
            selectedIconTheme: IconThemeData(color: brandOrange),
            selectedLabelTextStyle: TextStyle(color: brandOrange),
            unselectedIconTheme: IconThemeData(color: Colors.grey[700]),
            
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: Text('Inicio'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: Text('Usuarios'),
              ),
              // --- 3. AÑADIR NUEVO BOTÓN ---
              NavigationRailDestination(
                icon: Icon(Icons.store_outlined),
                selectedIcon: Icon(Icons.store),
                label: Text('Comercios'),
              ),
            ],
          ),
          
          // Separador vertical
          const VerticalDivider(thickness: 1, width: 1),
          
          // --- CONTENIDO PRINCIPAL ---
          Expanded(
            child: _widgetOptions.elementAt(_selectedIndex),
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context, AuthService authService) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          surfaceTintColor: Colors.white,
          title: const Text("Confirmar Cierre de Sesión"),
          content: const Text("¿Estás seguro de que deseas cerrar sesión?"),
          actions: [
            TextButton(
              child: Text(
                "Cancelar", 
                style: TextStyle(color: Colors.grey[700]),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red[700], 
              ),
              child: const Text("Cerrar Sesión"),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                authService.logout();
              },
            ),
          ],
        );
      },
    );
  }
}