import 'package:bilhetes/admin/Cadastro_Admin.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../pallete.dart';
import '../widget/drawer_admin.dart';

class AdminsScreen extends StatelessWidget {
  const AdminsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      drawer: DrawerAdmin(context: context),
      appBar: AppBar(
        title: const Text("Administradores"),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () {
              // Navega para a tela de cadastro (modo adicionar)
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CadastroAdminScreen(),
                ),
              );
            },
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('admins')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.white));
          }

          final admins = snapshot.data!.docs;

          if (admins.isEmpty) {
            return const Center(
              child: Text('Nenhum administrador encontrado.',
                  style: TextStyle(color: Colors.white70)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: admins.length,
            itemBuilder: (context, index) {
              final data = admins[index].data() as Map<String, dynamic>;
              final id = admins[index].id;
              final nome = data['nome'] ?? 'Nome não disponível';

              if (id == FirebaseAuth.instance.currentUser?.uid) {
                return const SizedBox.shrink();
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Pallete.borderColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  title: Text(
                    nome,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    data['email'] ?? '',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () {
                          // Navega para a tela de cadastro (modo edição)
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CadastroAdminScreen(
                                adminId: id,
                                dadosExistentes: data,
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () {
                          // TODO: Implementar a lógica de deleção
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Deletar administrador: $nome')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
