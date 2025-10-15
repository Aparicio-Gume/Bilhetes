import 'package:bilhetes/detalhes_evento_sreen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:bilhetes/pallete.dart';
// Importação da classe Evento a partir do arquivo dedicado
import 'package:bilhetes/evento.dart';

class EventosFavoritosOuComprados extends StatefulWidget {
  final String tipo;

  const EventosFavoritosOuComprados({super.key, required this.tipo});

  @override
  State<EventosFavoritosOuComprados> createState() => _EventosFavoritosOuCompradosState();
}

class _EventosFavoritosOuCompradosState extends State<EventosFavoritosOuComprados> {
  final user = FirebaseAuth.instance.currentUser;

  Future<void> _removerDosFavoritos(String docId) async {
    if (user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('clientes')
          .doc(user!.uid)
          .collection('favoritos')
          .doc(docId)
          .delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("💔 Evento removido dos favoritos.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erro ao remover o favorito. Tente novamente.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFavoritos = widget.tipo == 'favoritos';
    final collectionName = isFavoritos ? 'favoritos' : 'bilhetes_comprados';

    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: Text(
          isFavoritos ? 'Meus Favoritos' : 'Meus Bilhetes',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: user == null
          ? const Center(
        child: Text(
          "Você precisa estar logado para ver seus eventos.",
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      )
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('clientes')
            .doc(user!.uid)
            .collection(collectionName)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
                child: Text('Ocorreu um erro ao carregar os eventos.',
                    style: TextStyle(color: Colors.white)));
          }
          if (snapshot.data == null || snapshot.data!.docs.isEmpty) {
            final texto = isFavoritos
                ? 'Nenhum evento favorito adicionado.'
                : 'Nenhum bilhete comprado.';
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(isFavoritos ? Icons.favorite_border : Icons.sticky_note_2_outlined,
                      size: 80, color: Colors.white54),
                  const SizedBox(height: 16),
                  Text(
                    texto,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
            );
          }
          final docs = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final eventoId = doc.id; // Correção: Pega o ID do documento
              final ticketType = isFavoritos ? null : data['tipo'] as String?;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('eventos')
                    .doc(eventoId)
                    .get(),
                builder: (context, eventoSnapshot) {
                  if (eventoSnapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: LinearProgressIndicator(),
                    );
                  }
                  if (eventoSnapshot.hasError || !eventoSnapshot.hasData || !eventoSnapshot.data!.exists) {
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Pallete.borderColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '❌ Evento não encontrado ou removido.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }
                  final evento = Evento.fromFirestore(eventoSnapshot.data!);
                  return _buildEventCard(evento, doc.id, isFavoritos, ticketType);
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEventCard(Evento evento, String docId, bool isFavoritos, String? ticketType) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetalhesEventoScreen(evento: evento),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Pallete.borderColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image(
                image: evento.imagem.startsWith('http')
                    ? NetworkImage(evento.imagem)
                    : AssetImage(evento.imagem) as ImageProvider,
                height: 80,
                width: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 80,
                  width: 80,
                  color: Colors.grey[800],
                  child: const Center(
                    child: Icon(Icons.broken_image,
                        size: 30, color: Colors.white70),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(evento.titulo,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  if (ticketType != null)
                    Text(
                      'Bilhete $ticketType',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w400),
                    ),
                  const SizedBox(height: 5),
                  Text(
                    evento.data,
                    style: const TextStyle(
                        color: Pallete.gradient2,
                        fontSize: 14,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            if (isFavoritos)
              IconButton(
                icon: const Icon(Icons.favorite, color: Colors.red),
                onPressed: () => _removerDosFavoritos(docId),
              ),
          ],
        ),
      ),
    );
  }
}
