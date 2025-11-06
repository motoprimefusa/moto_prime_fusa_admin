import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:moto_prime_fusa_admin/models/user_model.dart';
import 'package:moto_prime_fusa_admin/services/database_service.dart';


class AuthService {
  final FirebaseAuth _firebaseAuth;
  final DatabaseService _databaseService = DatabaseService();

  // --- CORRECCIÓN ---
  // Debemos pasar el ClientID de Google Cloud al constructor para Web.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: "864837879761-96ofb5n99clh2rcl95q8kh0p9d65n2ph.apps.googleusercontent.com",
  );

  AuthService(this._firebaseAuth);

  // Stream para saber si el usuario está logueado o no
  // (Este ya estaba corregido)
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Filtro de correo
  final String _adminEmailDomain = "admin@motoprimefusa.com";

  // --- MÉTODO DE LOGIN CON EMAIL ---
  Future<String> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (email != _adminEmailDomain) {
      return "Acceso restringido: Este correo no está autorizado.";
    }

    try {
      UserCredential userCredential =
          await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        await _provisionUserData(userCredential.user!, 'password');
      }
      
      return "Success";
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return "Correo o contraseña incorrecta. Inténtalo de nuevo.";
      }
      return "Error: ${e.message}";
    } catch (e) {
      return "Ha ocurrido un error inesperado.";
    }
  }

  // --- MÉTODO NUEVO: LOGIN CON GOOGLE ---
  Future<String> signInWithGoogle() async {
    try {
      // Reutilizamos la instancia _googleSignIn
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return "Login cancelado"; 
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        // El getter 'accessToken' es correcto
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential =
          await _firebaseAuth.signInWithCredential(credential);

      if (userCredential.user != null) {
        await _provisionUserData(userCredential.user!, 'google.com');
      }

      return "Success";
    } on FirebaseAuthException catch (e) {
      return "Error de Firebase: ${e.message}";
    } catch (e) {
      //print("Error en Google Sign-In: $e");
      return "Ha ocurrido un error con Google.";
    }
  }

  // --- MÉTODO NUEVO: APROVISIONAMIENTO DE USUARIO ---
  Future<void> _provisionUserData(User user, String provider) async {
    final userStream = _databaseService.getUserStream(user.uid);
    final userDoc = await userStream.first;

    if (userDoc == null) {
      UserModel newUser = UserModel(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? user.email?.split('@').first ?? 'Usuario',
        phoneNumber: user.phoneNumber ?? '',
        provider: provider,
        roles: ['cliente'], 
      );
      await _databaseService.upsertUser(newUser);
    }
  }

  // --- MÉTODO DE LOGOUT ---
  Future<void> logout() async {
    // Reutilizamos la instancia _googleSignIn
    await _googleSignIn.signOut();
    await _firebaseAuth.signOut();
  }
}

