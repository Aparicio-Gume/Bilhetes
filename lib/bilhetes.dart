import 'dart:async'; // Importado para usar o Timer

import 'package:bilhetes/FeedbackScreen.dart';
import 'package:bilhetes/detalhes_evento_sreen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:bilhetes/pallete.dart';
import 'package:bilhetes/evento.dart';
import 'package:bilhetes/tela_carrinho.dart';
import 'package:bilhetes/tela_favoritos.dart';
import 'package:bilhetes/tela_perfil.dart';
import 'package:intl/intl.dart';


class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  int _selectedIndex = 0;
  String? _nomeUsuario;

  final PageController _pageController = PageController(viewportFraction: 0.85);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Timer? _timer;
  int _currentPageIndex = 0;
  int _featuredEventsCount = 0;

  final NumberFormat _formatadorMoeda =
  NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _carregarNomeUsuario();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  void _startCarouselTimer(int itemCount) {
    _timer?.cancel();
    if (itemCount > 1) {
      _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (_pageController.hasClients) {
          final int nextPage = (_currentPageIndex + 1) % itemCount;
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeIn,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _carregarNomeUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .get();
        if (doc.exists && doc.data()!.containsKey('nome')) {
          setState(() {
            _nomeUsuario = doc['nome'];
          });
        }
      } catch (e) {
        debugPrint("DEBUG: Erro ao carregar nome do usuário: $e");
      }
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Lógica de navegação atualizada para corresponder à nova ordem
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TelaFavoritos()),
      ).then((_) {
        setState(() => _selectedIndex = 0);
      });
    } else if (index == 2) {
      // Nova posição do Feedback
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FeedbackScreen()),
      ).then((_) {
        setState(() => _selectedIndex = 0);
      });
    } else if (index == 3) {
      // Nova posição do Perfil
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TelaPerfil()),
      ).then((_) {
        setState(() => _selectedIndex = 0);
      });
    }
  }

  Stream<int> _quantidadeCarrinhoStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('clientes')
        .doc(user.uid)
        .collection('carrinho')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Widget _eventBanner(BuildContext context, Evento evento) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetalhesEventoScreen(evento: evento),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: DecorationImage(
            image: evento.imagem.startsWith('http')
                ? NetworkImage(evento.imagem) as ImageProvider
                : AssetImage(evento.imagem),
            fit: BoxFit.cover,
            onError: (exception, stackTrace) {
              debugPrint('Erro ao carregar imagem: $exception');
            },
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
                colors: [Colors.black.withOpacity(0.5), Colors.transparent]),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(evento.titulo,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              Text(
                'Preço a partir de: ${_formatadorMoeda.format(evento.precoNormal)}',
                style: const TextStyle(fontSize: 14, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _eventCard(BuildContext context, Evento evento) {
    // Lógica para limitar a descrição a 6 palavras
    final List<String> palavras = evento.descricao.split(' ');
    final String descricaoCurta = palavras.length > 6
        ? '${palavras.sublist(0, 6).join(' ')}...'
        : evento.descricao;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetalhesEventoScreen(evento: evento),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        margin: const EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(colors: [Pallete.gradient3, Pallete.gradient2]),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: evento.imagem.startsWith('http')
                  ? Image.network(
                evento.imagem,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey[800],
                      child: const Center(
                        child: Icon(Icons.broken_image,
                            size: 40, color: Colors.white70),
                      ),
                    ),
              )
                  : Image.asset(
                evento.imagem,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey[800],
                      child: const Center(
                        child: Icon(Icons.broken_image,
                            size: 40, color: Colors.white70),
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
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  // A descrição agora usa a string truncada
                  Text(descricaoCurta,
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black.withOpacity(0.8)),
              child: Text(
                _formatadorMoeda.format(evento.precoNormal),
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        backgroundColor: Pallete.gradient2,
        leadingWidth: 180,
        leading: _nomeUsuario != null
            ? Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Row(
            children: [
              const Icon(Icons.person, color: Colors.white, size: 20),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  "Olá, ${_nomeUsuario!}",
                  overflow: TextOverflow.ellipsis,
                  style:
                  const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        )
            : const SizedBox(),
        centerTitle: true,
        title: const Text('',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        actions: [
          StreamBuilder<int>(
            stream: _quantidadeCarrinhoStream(),
            builder: (context, snapshot) {
              final quantidade = snapshot.data ?? 0;
              return Stack(
                alignment: Alignment.topRight,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart, color: Colors.white),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TelaCarrinho()),
                      );
                    },
                  ),
                  if (quantidade > 0)
                    Container(
                      margin: const EdgeInsets.only(top: 6, right: 6),
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$quantidade',
                        style:
                        const TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.all(15),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Pesquisar eventos...",
                hintStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.search, color: Colors.white),
                filled: true,
                fillColor: Pallete.borderColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            flex: 2,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('eventos')
                  .where('destaque', isEqualTo: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Text(
                          'Erro ao carregar eventos: ${snapshot.error}',
                          style: const TextStyle(color: Colors.red)));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  _timer?.cancel();
                  return const Center(
                      child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                              'Nenhum evento em destaque disponível. Verifique se o campo "destaque: true" existe nos seus documentos do Firestore.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70))));
                }
                final eventosDestaque = snapshot.data!.docs
                    .map((doc) => Evento.fromFirestore(doc))
                    .toList();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (eventosDestaque.length != _featuredEventsCount) {
                    _featuredEventsCount = eventosDestaque.length;
                    _startCarouselTimer(_featuredEventsCount);
                  }
                });
                return PageView.builder(
                  controller: _pageController,
                  itemCount: eventosDestaque.length,
                  onPageChanged: (index) {
                    _currentPageIndex = index;
                  },
                  itemBuilder: (context, index) {
                    final evento = eventosDestaque[index];
                    return _eventBanner(context, evento);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            flex: 3,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('eventos').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                      child: Text(
                          'Erro ao carregar eventos: ${snapshot.error}',
                          style: const TextStyle(color: Colors.red)));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                      child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                              'Nenhum evento disponível. Por favor, verifique se a coleção "eventos" no Firestore existe e contém documentos com os campos corretos.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70))));
                }
                var todosEventos = snapshot.data!.docs
                    .map((doc) => Evento.fromFirestore(doc))
                    .toList();
                if (_searchQuery.isNotEmpty) {
                  todosEventos = todosEventos
                      .where((evento) => evento.titulo
                      .toLowerCase()
                      .contains(_searchQuery.toLowerCase()))
                      .toList();
                }
                todosEventos.sort((a, b) => a.data.compareTo(b.data));
                if (todosEventos.isEmpty) {
                  return const Center(
                      child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                              'Nenhum evento encontrado com esta pesquisa.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70))));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  itemCount: todosEventos.length,
                  itemBuilder: (context, index) {
                    final evento = todosEventos[index];
                    return _eventCard(context, evento);
                  },
                );
              },
            ),
          ),
        ],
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
