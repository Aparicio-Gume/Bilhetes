import 'package:bilhetes/admin/PerfilAdminScreen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../admin/admin_home.dart';
import '../admin/clientes_screen.dart';
import '../admin/eventos_screen.dart';
import '../admin/cadastro_admin.dart';
import '../pallete.dart';
import '../admin/admins_screen.dart';
import '../loginscream.dart';
import '../admin/AdminFeedbackScreen.dart'; // ✅ Importa a nova tela de feedback

class DrawerAdmin extends StatefulWidget {
  final BuildContext context;

  const DrawerAdmin({super.key, required this.context});

  @override
  State<DrawerAdmin> createState() => _DrawerAdminState();
}

class _DrawerAdminState extends State<DrawerAdmin> {
  late Future<String> _nomeAdminFuture;

  @override
  void initState() {
    super.initState();
    _nomeAdminFuture = _carregarNomeAdmin();
  }

  Future<String> _carregarNomeAdmin() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return "Administrador";

    try {
      final doc = await FirebaseFirestore.instance.collection('admins').doc(uid).get();
      return doc.data()?['nome'] ?? "Administrador";
    } catch (e) {
      debugPrint('Erro ao carregar nome do admin: $e');
      return "Administrador";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Pallete.backgroundColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Pallete.gradient2),
            child: FutureBuilder<String>(
              future: _nomeAdminFuture,
              builder: (context, snapshot) {
                final nome = snapshot.data ?? "Administrador";
                return Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    'Olá, $nome',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
          _item(Icons.dashboard, 'Início', () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminHome()),
            );
          }),
          _item(Icons.people, 'Clientes', () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ClientesScreen()),
            );
          }),
          _item(Icons.admin_panel_settings, 'Administradores', () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AdminsScreen()),
            );
          }),
          _item(Icons.event, 'Eventos', () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const EventosScreen()),
            );
          }),

          const Divider(color: Colors.white30),

          _item(Icons.rate_review, 'Feedbacks', () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminFeedbackScreen()),
            );
          }),

          _item(Icons.person, 'Meu Perfil', () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PerfilAdminScreen()),
            );
          }),
          _item(Icons.admin_panel_settings, 'Novo Admin', () {
            Navigator.pop(context); // Fecha o drawer antes de navegar
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CadastroAdminScreen()),
            );
          }),

          const Divider(color: Colors.white30),
          _item(Icons.logout, 'Sair', () async {
            try {
              await FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Sessão encerrada com sucesso!')),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Erro ao sair: ${e.toString()}')),
              );
              debugPrint('Erro ao fazer logout: $e');
            }
          }),
        ],
      ),
    );
  }

  Widget _item(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: onTap,
    );
  }
}
