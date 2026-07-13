import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Importa el núcleo de Firebase
import 'firebase_options.dart'; // 2. Importa las opciones generadas por FlutterFire
import 'login_screen.dart'; // El archivo de la interfaz que creamos antes

void main() async {
  // 3. Vincula los canales nativos de Flutter antes de iniciar Firebase
  WidgetsFlutterBinding.ensureInitialized();
  
  // 4. Inicializa Firebase con las opciones de la plataforma actual (Android/iOS)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App de Pagos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true, // Habilita Material 3 para un diseño moderno
      ),
      // 5. Apunta directamente a tu pantalla de Login
      home: const LoginScreen(), 
    );
  }
}