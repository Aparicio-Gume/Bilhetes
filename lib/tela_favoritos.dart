import 'package:bilhetes/FeedbackScreen.dart';
import 'package:bilhetes/bilhetes.dart';
import 'package:bilhetes/pallete.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:bilhetes/evento.dart';
import 'package:bilhetes/tela_perfil.dart';

class TelaFavoritos extends StatefulWidget {
  const TelaFavoritos({super.key});

  @override
  State<TelaFavoritos> createState() => _TelaFavoritosState();
}

class _TelaFavoritosState extends State<TelaFavoritos> {
  int _selectedIndex = 1;

  // Função auxiliar para buscar os eventos do Firestore
  Future<List<Evento>> _fetchEventos(List<String> favoritosIds) async {
    if (favoritosIds.isEmpty) {
      return [];
    }

    final List<Evento> eventos = [];
    final collection = FirebaseFirestore.instance.collection('eventos');

    // Busca cada evento individualmente usando o ID
    for (var id in favoritosIds) {
      final doc = await collection.doc(id).get();
      if (doc.exists) {
        eventos.add(Evento.fromFirestore(doc));
      }
    }
    return eventos;
  }

  // ✅ Adiciona a lógica de navegação para a barra inferior
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const TicketScreen()),
        );
        break;
      case 1:
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FeedbackScreen()),
        );
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TelaPerfil()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Favoritos', style: TextStyle(color: Colors.white)),
          backgroundColor: Pallete.gradient2,
          centerTitle: true,
        ),
        backgroundColor: Pallete.backgroundColor,
        body: const Center(
          child: Text(
            'Inicie a sessão para ver os seus eventos favoritos.',
            style: TextStyle(color: Colors.white),
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Explorar'),
            BottomNavigationBarItem(
                icon: Icon(Icons.favorite), label: 'Favoritos'),
            BottomNavigationBarItem(
                icon: Icon(Icons.rate_review), label: 'Feedback'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: Pallete.gradient2,
          unselectedItemColor: Colors.white70,
          onTap: _onItemTapped,
          backgroundColor: Pallete.borderColor.withOpacity(0.3),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoritos', style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
      ),
      backgroundColor: Pallete.backgroundColor,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .collection('favoritos')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Nenhum evento favorito encontrado.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          final favoritosIds = snapshot.data!.docs.map((doc) => doc.id).toList();

          return FutureBuilder<List<Evento>>(
            future: _fetchEventos(favoritosIds),
            builder: (context, eventSnapshot) {
              if (eventSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!eventSnapshot.hasData || eventSnapshot.data!.isEmpty) {
                return const Center(
                  child: Text(
                    'Nenhum evento favorito disponível.',
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              }

              final eventos = eventSnapshot.data!;

              return ListView.builder(
                padding: const EdgeInsets.all(15),
                itemCount: eventos.length,
                itemBuilder: (context, index) {
                  final evento = eventos[index];
                  final imagem = evento.imagem.isNotEmpty ? evento.imagem : 'assets/placeholder.png';
                  final titulo = evento.titulo.isNotEmpty ? evento.titulo : 'Título indisponível';

                  return Card(
                    color: Pallete.borderColor,
                    margin: const EdgeInsets.only(bottom: 15),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: imagem.startsWith('http')
                            ? Image.network(
                          imagem,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        )
                            : Image.asset(
                          imagem,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: Text(
                        titulo,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        evento.data,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.favorite, color: Colors.red),
                        onPressed: () async {
                          await evento.toggleFavorito();
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Explorar'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite), label: 'Favoritos'),
          BottomNavigationBarItem(
              icon: Icon(Icons.rate_review), label: 'Feedback'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Pallete.gradient2,
        unselectedItemColor: Colors.white70,
        onTap: _onItemTapped,
        backgroundColor: Pallete.borderColor.withOpacity(0.3),
      ),
    );
  }
}
