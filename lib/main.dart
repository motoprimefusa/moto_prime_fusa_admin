import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:moto_prime_fusa_admin/screens/access_denied_screen.dart';
import 'package:moto_prime_fusa_admin/screens/admin_dashboard.dart';
import 'package:moto_prime_fusa_admin/screens/login_screen.dart';
import 'package:moto_prime_fusa_admin/services/auth_service.dart';
import 'package:moto_prime_fusa_admin/services/business_service.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:moto_prime_fusa_admin/services/database_service.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart';
import 'package:moto_prime_fusa_admin/services/storage_service.dart';

import 'firebase_options.dart';

// --- Paleta de Colores (se mantiene igual) ---
const Color brandOrange = Color(0xFFF26522);
const MaterialColor brandOrangeSwatch = MaterialColor(
  0xFFF26522,
  <int, Color>{
    50:  Color(0xFFFDEEE8), 100: Color(0xFFFAD7C8),
    200: Color(0xFFF7BEA5), 300: Color(0xFFF5A582),
    400: Color(0xFFF39167), 500: brandOrange,
    600: Color(0xFFED5D1F), 700: Color(0xFFE8531B),
    800: Color(0xFFE34917), 900: Color(0xFFDC3810),
  },
);
// --- Fin Paleta de Colores ---


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = GoogleFonts.interTextTheme(Theme.of(context).textTheme);

    return MultiProvider(
      providers: [
        // --- PROVEEDORES EXISTENTES ---
        Provider<AuthService>(
          // --- CORRECCIÓN 1 ---
          // El constructor de AuthService solo espera 1 argumento
          create: (_) => AuthService(FirebaseAuth.instance),
        ),
        Provider<DatabaseService>(
          create: (_) => DatabaseService(),
        ),
        
        Provider<BusinessService>(
          create: (_) => BusinessService(),
        ),
        // ---------------------------------
        Provider<StorageService>(
          create: (_) => StorageService(),
        ),
        
        StreamProvider<User?>(
          create: (context) => context.read<AuthService>().authStateChanges,
          initialData: null,
        ),
      ],
      child: MaterialApp(
        title: 'Moto Prime Fusa - Admin',
        debugShowCheckedModeBanner: false,

        // --- ThemeData (se mantiene igual) ---
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSwatch(
            primarySwatch: brandOrangeSwatch,
            accentColor: brandOrange,
            backgroundColor: Colors.grey[200],
            cardColor: Colors.white,
            errorColor: Colors.red[700],
          ).copyWith(
            primary: brandOrange,
            onPrimary: Colors.white,
            secondary: brandOrange,
            onSecondary: Colors.white,
            surface: Colors.white,
            onSurface: Colors.grey[800],
            surfaceContainerLowest: Colors.grey[200], // reemplazo sugerido
            onSurfaceVariant: Colors.grey[800],       // reemplazo sugerido
          ),
          textTheme: textTheme,
          scaffoldBackgroundColor: Colors.grey[200],
          appBarTheme: AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Colors.grey[800],
            elevation: 2.0,
            shadowColor: Colors.black26,
            surfaceTintColor: Colors.white,
            titleTextStyle: textTheme.titleLarge?.copyWith(
              color: Colors.grey[800],
              fontWeight: FontWeight.w600,
            ),
          ),
          // --- CORRECCIÓN 2 ---
          // Cambiado de CardTheme a CardThemeData
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 8.0,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: brandOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
              textStyle: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              )
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey[400]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey[400]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(color: brandOrange, width: 2.0),
            ),
            labelStyle: TextStyle(color: Colors.grey[700]),
            prefixIconColor: Colors.grey[600],
          ),
        ),
        // --- Fin ThemeData ---
        
        home: const AuthWrapper(),
      ),
    );
  }
}

// --- AuthWrapper (con comprobación de roles) ---
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseUser = context.watch<User?>();
    final dbService = context.read<DatabaseService>();

    if (firebaseUser != null) {
      // 1. Usuario AUTENTICADO. Ahora comprobamos AUTORIZACIÓN.
      return StreamBuilder<UserModel?>(
        stream: dbService.getUserStream(firebaseUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          
          final userModel = snapshot.data;

          if (userModel == null) {
            // Usuario en Auth pero no en Firestore (raro, pero puede pasar)
            // Lo mandamos a "Acceso Denegado" mientras AuthService lo aprovisiona
            return const AccessDeniedScreen();
          }

          // 2. Comprobar si tiene el rol 'admin'
          if (userModel.roles.contains('admin')) {
            // ¡Sí es admin! Lo dejamos entrar al Dashboard.
            return const AdminDashboard();
          } else {
            // No es admin. Lo bloqueamos.
            return const AccessDeniedScreen();
          }
        },
      );
    }
    
    // 3. Usuario NO AUTENTICADO.
    return const LoginScreen();
  }
}