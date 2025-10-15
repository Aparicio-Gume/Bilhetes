import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// Importação necessária para o intl
import 'package:intl/date_symbol_data_local.dart';

import 'package:bilhetes/firebase_options.dart';
import 'package:bilhetes/pallete.dart';
import 'package:bilhetes/loginscream.dart';
import 'package:bilhetes/admin/admin_home.dart';
import 'package:bilhetes/cadastro_eventos.dart';
import 'package:bilhetes/casdastrar_cliente.dart';
import 'package:bilhetes/test_image_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();


  await initializeDateFormatting('pt_BR', null);

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    if (!e.toString().contains('already exists')) rethrow;
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Login',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Pallete.backgroundColor,
      ),
      home: LoginScreen(),
      routes: {
        '/login': (context) => LoginScreen(),
        '/admin': (context) => const AdminHome(),
        '/eventos': (context) => CadastroEventoScreen(),
        '/cliente': (context) => ClienteCadastroScreen(),
      },
    );
  }
}
