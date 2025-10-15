import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../pallete.dart';

// Esta tela é adaptada para exibir e editar o perfil de um administrador.
class PerfilAdminScreen extends StatefulWidget {
  const PerfilAdminScreen({super.key});

  @override
  State<PerfilAdminScreen> createState() => _PerfilAdminScreenState();
}

class _PerfilAdminScreenState extends State<PerfilAdminScreen> {
  String? nome;
  String? email;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarDadosAdmin();
  }

  Future<void> _carregarDadosAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('admins') // Busca na coleção de admins
          .doc(user.uid)
          .get();
      if (doc.exists) {
        setState(() {
          nome = doc['nome'] ?? '';
          email = user.email;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _editarNome() {
    final controller = TextEditingController(text: nome ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Pallete.borderColor,
        title: const Text("Editar nome", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Digite seu novo nome",
            hintStyle: TextStyle(color: Colors.white70),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar", style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () async {
              final novoNome = controller.text.trim();
              if (novoNome.isNotEmpty) {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await FirebaseFirestore.instance
                      .collection('admins') // Atualiza na coleção de admins
                      .doc(user.uid)
                      .update({'nome': novoNome});

                  setState(() => nome = novoNome);
                }
              }
              Navigator.pop(context);
            },
            child: const Text("Salvar", style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Pallete.backgroundColor,
        appBar: AppBar(
          title: const Text("Meu Perfil", style: TextStyle(color: Colors.white)),
          backgroundColor: Pallete.gradient2,
          centerTitle: true,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        backgroundColor: Pallete.gradient2,
        title: const Text("Meu Perfil", style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white10,
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: const Icon(Icons.account_circle_rounded,
                  size: 60, color: Colors.white70),
            ),
            const SizedBox(height: 20),
            Text(nome ?? 'Nome não disponível',
                style: const TextStyle(color: Colors.white, fontSize: 22)),
            Text(email ?? '', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 30),
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.white),
              title: const Text("Editar nome",
                  style: TextStyle(color: Colors.white)),
              onTap: _editarNome,
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset, color: Colors.white),
              title: const Text("Redefinir senha",
                  style: TextStyle(color: Colors.white)),
              onTap: () async {
                if (email != null) {
                  try {
                    await FirebaseAuth.instance
                        .sendPasswordResetEmail(email: email!);
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: Pallete.borderColor,
                        title: const Text("Link enviado com sucesso", style: TextStyle(color: Colors.white)),
                        content: Text(
                          "Um link foi enviado para:\n\n$email\n\nVerifique sua caixa de entrada ou pasta de spam.",
                          style: const TextStyle(color: Colors.white70),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Fechar", style: TextStyle(color: Colors.blueAccent)),
                          ),
                        ],
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Erro ao enviar email: $e")),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Email não disponível.")),
                  );
                }
              },
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
              },
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text("Sair da conta",
                  style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                minimumSize: const Size.fromHeight(45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
