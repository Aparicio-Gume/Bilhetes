import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bilhetes/pallete.dart';
import 'package:bilhetes/tela_favoritos.dart';
import 'package:bilhetes/bilhetes_comprados.dart'; // Importa a nova tela

class TelaPerfil extends StatefulWidget {
  const TelaPerfil({super.key});

  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  String? nome;
  String? email;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('clientes')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        setState(() {
          nome = doc['nome'] ?? '';
          email = user.email;
        });
      }
    }
  }

  void _editarNome() {
    final controller = TextEditingController(text: nome ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Editar nome"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Digite seu novo nome",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () async {
              final novoNome = controller.text.trim();
              if (novoNome.isNotEmpty) {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  await FirebaseFirestore.instance
                      .collection('clientes')
                      .doc(user.uid)
                      .update({'nome': novoNome});

                  setState(() => nome = novoNome);
                }
              }
              Navigator.pop(context);
            },
            child: const Text("Salvar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            Text(nome ?? 'Carregando...',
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
                        title: const Text("Link enviado com sucesso"),
                        content: Text(
                          "Um link foi enviado para:\n\n$email\n\nVerifique sua caixa de entrada ou pasta de spam.",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Fechar"),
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
            ListTile(
              leading: const Icon(Icons.favorite, color: Colors.pinkAccent),
              title: const Text("Meus Favoritos",
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TelaFavoritos()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.sticky_note_2_outlined, color: Colors.white),
              title: const Text("Meus Bilhetes",
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BilhetesComprados()),
                );
              },
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                // Navega para a tela de login e remove todas as rotas anteriores
                // Certifique-se de que a rota de login está definida no seu arquivo main.dart
                // Ou utilize a abordagem de pushReplacement para garantir que não haja
                // um erro de tela ao sair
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
