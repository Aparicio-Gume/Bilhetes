import 'package:bilhetes/pallete.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BilhetesComprados extends StatelessWidget {
  const BilhetesComprados({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(
        child: Text(
          'Inicie a sessão para ver os seus bilhetes.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus Bilhetes'),
        backgroundColor: Pallete.gradient2,
      ),
      backgroundColor: Pallete.backgroundColor,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .collection('bilhetes_comprados')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Ainda não comprou nenhum bilhete.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }
          final bilhetes = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: bilhetes.length,
            itemBuilder: (context, index) {
              final bilhete = bilhetes[index].data() as Map<String, dynamic>;
              final eventoId = bilhete['eventoId'] as String?;
              return FutureBuilder<DocumentSnapshot>(
                future: eventoId != null
                    ? FirebaseFirestore.instance.collection('eventos').doc(eventoId).get()
                    : null,
                builder: (context, eventSnapshot) {
                  if (eventSnapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10.0),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final evento = eventSnapshot.data?.data() as Map<String, dynamic>?;
                  final tituloEvento = evento?['titulo'] as String? ?? bilhete['titulo'] as String? ?? 'Título indisponível';
                  final tipoBilhete = bilhete['tipo'] as String? ?? 'Tipo indisponível';
                  final imagemEvento = evento?['imagem'] as String? ?? 'assets/placeholder.png';
                  return Card(
                    color: Pallete.borderColor,
                    margin: const EdgeInsets.only(bottom: 15),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: imagemEvento.startsWith('http')
                            ? Image.network(
                          imagemEvento,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.broken_image, size: 50, color: Colors.white70),
                        )
                            : Image.asset(
                          imagemEvento,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.broken_image, size: 50, color: Colors.white70),
                        ),
                      ),
                      title: Text(
                        tituloEvento,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Tipo: $tipoBilhete',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
