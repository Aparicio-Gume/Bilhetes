import 'package:bilhetes/admin/admin_home.dart';
import 'package:bilhetes/casdastrar_cliente.dart';
import 'package:bilhetes/pallete.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bilhetes/widget/gradient_button.dart';
import 'package:bilhetes/widget/social_button.dart';
import 'package:bilhetes/widget/login_filed.dart';
import 'package:bilhetes/bilhetes.dart';
import 'package:bilhetes/recuperar_senha.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

// Importa a função de log de atividade da tela do administrador
import 'package:bilhetes/admin/admin_home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();
  bool _isLoading = false;

  // 🔹 Função para validar login
  Future<void> _validarLogin() async {
    setState(() => _isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _senhaController.text.trim(),
      );

      final uid = credential.user!.uid;

      // 🔍 Verifica se é ADMIN
      final adminDoc =
      await FirebaseFirestore.instance.collection('admins').doc(uid).get();

      if (adminDoc.exists) {
        // Loga a atividade de login do administrador
        await logActivity("acessou o painel administrativo.");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("🔐 Administrador logado!")),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminHome()),
        );
        return;
      }

      // 🔍 Verifica se é CLIENTE
      final clienteDoc = await FirebaseFirestore.instance
          .collection('clientes')
          .doc(uid)
          .get();

      if (clienteDoc.exists) {
        // Loga a atividade de login do cliente
        await logActivity("acessou o sistema como cliente.");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Cliente logado!")),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const TicketScreen()),
        );
        return;
      }

      // ❌ Caso não seja nem cliente nem admin
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("❌ Nenhum perfil associado a este login.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Erro ao logar: $e")),
      );
    }

    setState(() => _isLoading = false);
  }

  // Future<void> loginComGoogle() async {
  //   try {
  //     print("🚀 Iniciando login com Google...");
  //
  //     // ⚠️ Corrigido: A API do GoogleSignIn mudou.
  //     // O construtor já não aceita o parâmetro 'clientId' no construtor.
  //     // Este parâmetro é lido automaticamente do 'google-services.json'.
  //     final GoogleSignIn _googleSignIn = GoogleSignIn();
  //
  //     final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
  //
  //     if (googleUser == null) {
  //       print("❌ Login cancelado pelo usuário.");
  //       return;
  //     }
  //
  //     final GoogleSignInAuthentication googleAuth =
  //     await googleUser.authentication;
  //
  //     final credential = GoogleAuthProvider.credential(
  //       accessToken: googleAuth.accessToken,
  //       idToken: googleAuth.idToken,
  //     );
  //
  //     final userCredential =
  //     await FirebaseAuth.instance.signInWithCredential(credential);
  //     final user = userCredential.user;
  //
  //     if (user != null) {
  //       final userRef =
  //       FirebaseFirestore.instance.collection('clientes').doc(user.uid);
  //       final doc = await userRef.get();
  //
  //       if (!doc.exists) {
  //         // 👤 Novo usuário: cria no Firestore
  //         await userRef.set({
  //           'nome': user.displayName ?? '',
  //           'email': user.email ?? '',
  //           'foto': user.photoURL ?? '',
  //           'criadoEm': FieldValue.serverTimestamp(),
  //         });
  //
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //               content: Text("🎉 Bem-vindo! Conta criada com sucesso.")),
  //         );
  //
  //         print("📌 Novo cliente salvo no Firestore.");
  //       } else {
  //         // Usuário já existe, login normal
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           SnackBar(
  //               content: Text(
  //                   "👋 Olá novamente, ${user.displayName ?? 'usuário'}!")),
  //         );
  //         print("👤 Cliente já existente.");
  //       }
  //
  //       Navigator.pushReplacement(
  //         context,
  //         MaterialPageRoute(builder: (_) => const TicketScreen()),
  //       );
  //     }
  //   } catch (e) {
  //     print("❌ Erro ao logar com Google: $e");
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text("Erro ao logar com Google: $e")),
  //     );
  //   }
  // }
  //
  // Future<void> loginComFacebook() async {
  //   try {
  //     print("⏱ Iniciando login Facebook..."); // ⬅️ Aqui
  //
  //     final LoginResult result = await FacebookAuth.instance.login();
  //
  //     print("✅ Resultado: ${result.status}"); // ⬅️ Aqui
  //
  //     if (result.status == LoginStatus.success && result.accessToken != null) {
  //       final OAuthCredential facebookAuthCredential =
  //           FacebookAuthProvider.credential(
  //         result.accessToken!.tokenString,
  //       );
  //
  //       await FirebaseAuth.instance
  //           .signInWithCredential(facebookAuthCredential);
  //
  //       Navigator.pushReplacement(
  //         context,
  //         MaterialPageRoute(builder: (_) => const TicketScreen()),
  //       );
  //     } else {
  //       print("⚠️ Facebook login cancelado ou falhou.");
  //     }
  //   } catch (e) {
  //     print("❌ Erro ao logar com Facebook: $e");
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/imagens/background .jpg',
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height,
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 250,
                    height: 50,
                    child: Text(
                      'LOGIN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 30),
                  // SocialButton(
                  //   iconName: 'google',
                  //   label: 'Entrar com Google',
                  //   onPressed: loginComGoogle,
                  // ),
                  const SizedBox(height: 20),
                  SocialButton(
                    iconName: 'facebook',
                    label: 'Entrar com Facebook',
                    onPressed: _validarLogin,
                  ),
                  const SizedBox(height: 20),
                  const SizedBox(
                    width: 250,
                    height: 50,
                    child: Text('ou',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17,
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 20),
                  LoginFiled(hintText: 'Email', controller: _emailController),
                  const SizedBox(height: 15),
                  LoginFiled(
                    hintText: 'Senha',
                    isPasswordField: true,
                    controller: _senhaController,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ClienteCadastroScreen()),
                            );
                          },
                          child: Text(
                            "Criar conta",
                            style: TextStyle(
                              color: Pallete.gradient3,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const RecuperarSenhaScreen()),
                            );
                          },
                          child: Text(
                            "Esqueceu a senha?",
                            style: TextStyle(
                              color: Pallete.gradient2,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _isLoading
                      ? const CircularProgressIndicator()
                      : GradientButton(onPressed: _validarLogin),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
