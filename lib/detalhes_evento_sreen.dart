import 'dart:async';
import 'package:bilhetes/FeedbackScreen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:bilhetes/pallete.dart';
import 'package:bilhetes/evento.dart';
import 'package:bilhetes/tela_carrinho.dart';
import 'package:bilhetes/tela_favoritos.dart';
import 'package:bilhetes/tela_perfil.dart';
import 'package:bilhetes/bilhetes_pdf_page.dart';
import 'package:bilhetes/admin/admin_home.dart';

class ItemCarrinho {
  final String id;
  final String titulo;
  final String imagemUrl;
  final String tipo;
  final int quantidade;
  final double precoUnitario;
  final double subtotal;

  ItemCarrinho({
    required this.id,
    required this.titulo,
    required this.imagemUrl,
    required this.tipo,
    required this.quantidade,
    required this.precoUnitario,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'imagemUrl': imagemUrl,
      'tipo': tipo,
      'quantidade': quantidade,
      'precoUnitario': precoUnitario,
      'subtotal': subtotal,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  factory ItemCarrinho.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ItemCarrinho(
      id: doc.id,
      titulo: data['titulo'] ?? '',
      imagemUrl: data['imagemUrl'] ?? '',
      tipo: data['tipo'] ?? '',
      quantidade: data['quantidade'] ?? 0,
      precoUnitario: (data['precoUnitario'] as num?)?.toDouble() ?? 0.0,
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DetalhesEventoScreen extends StatefulWidget {
  final Evento evento;

  const DetalhesEventoScreen({required this.evento, super.key});

  @override
  State<DetalhesEventoScreen> createState() => _DetalhesEventoScreenState();
}

class _DetalhesEventoScreenState extends State<DetalhesEventoScreen> {
  int _quantidade = 1;
  String _tipoBilheteSelecionado = 'Normal';
  String? _nomeUsuario;
  int _selectedIndex = 0;

  final NumberFormat _formatadorMoeda =
  NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _carregarNomeUsuario();
    _inicializarTipoBilhete();
  }

  void _inicializarTipoBilhete() {
    if (widget.evento.qtdNormal > 0) {
      _tipoBilheteSelecionado = 'Normal';
    } else if (widget.evento.qtdVIP > 0) {
      _tipoBilheteSelecionado = 'VIP';
    } else {
      _tipoBilheteSelecionado = 'Normal';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "❌ Este evento não possui bilhetes disponíveis no momento.",
              style: TextStyle(fontSize: 14),
            ),
          ),
        );
      });
    }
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

  void _aumentar() {
    final max = _tipoBilheteSelecionado == 'VIP'
        ? widget.evento.qtdVIP
        : widget.evento.qtdNormal;
    if (_quantidade < max) {
      setState(() => _quantidade++);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Quantidade máxima de bilhetes ${max > 0 ? 'atingida ($max)' : 'não disponível'}!",
            style: const TextStyle(fontSize: 14),
          ),
        ),
      );
    }
  }

  void _diminuir() {
    if (_quantidade > 1) {
      setState(() => _quantidade--);
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (index == 0) {
      Navigator.pop(context);
    } else if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TelaFavoritos()),
      ).then((_) {
        setState(() => _selectedIndex = 0);
      });
    } else if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FeedbackScreen()),
      ).then((_) {
        setState(() => _selectedIndex = 0);
      });
    } else if (index == 3) {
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

  void _adicionarAosFavoritos() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "Você precisa estar autenticado para adicionar aos favoritos.")),
      );
      return;
    }

    final eventoIdUnico = widget.evento.id;

    final docRef = FirebaseFirestore.instance
        .collection('clientes')
        .doc(user.uid)
        .collection('favoritos');

    try {
      final existe = await docRef
          .where('eventoId', isEqualTo: eventoIdUnico)
          .limit(1)
          .get();

      if (existe.docs.isEmpty) {
        await docRef.add({
          'eventoId': eventoIdUnico,
          'titulo': widget.evento.titulo,
          'descricao': widget.evento.descricao,
          'imagemUrl': widget.evento.imagem,
          'data': widget.evento.data,
          'precoNormal': widget.evento.precoNormal,
          'precoVIP': widget.evento.precoVIP,
          'timestamp': FieldValue.serverTimestamp(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("💖 Evento adicionado aos favoritos!")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Este evento já está nos favoritos.")),
        );
      }
    } catch (e) {
      debugPrint("DEBUG: Erro ao adicionar aos favoritos: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Erro ao adicionar aos favoritos. Tente novamente.")),
      );
    }
  }

  void _adicionarAoCarrinho() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "Você precisa estar autenticado para adicionar itens ao carrinho.")),
      );
      return;
    }

    final double precoUnitario = _tipoBilheteSelecionado == 'VIP'
        ? widget.evento.precoVIP
        : widget.evento.precoNormal;

    final double subtotal = _quantidade * precoUnitario;

    final int estoqueDisponivel = _tipoBilheteSelecionado == 'VIP'
        ? widget.evento.qtdVIP
        : widget.evento.qtdNormal;

    if (_quantidade > estoqueDisponivel) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "❌ A quantidade solicitada ultrapassa o estoque disponível.",
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
      return;
    }

    if (estoqueDisponivel == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "❌ Não há bilhetes disponíveis para este tipo de evento.",
            style: TextStyle(fontSize: 15),
          ),
        ),
      );
      return;
    }

    try {
      final item = ItemCarrinho(
        id: '',
        titulo: widget.evento.titulo,
        imagemUrl: widget.evento.imagem,
        tipo: _tipoBilheteSelecionado,
        quantidade: _quantidade,
        precoUnitario: precoUnitario,
        subtotal: subtotal,
      );

      await FirebaseFirestore.instance
          .collection('clientes')
          .doc(user.uid)
          .collection('carrinho')
          .add(item.toMap());

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Adicionado ao carrinho com sucesso!")),
      );
      setState(() {
        _quantidade = 1;
      });
    } catch (e) {
      debugPrint("DEBUG: Erro ao adicionar ao carrinho: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Erro ao adicionar ao carrinho. Tente novamente.")),
      );
    }
  }

  void _processarCompra() async {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content:
          Text("Processando compra...", style: TextStyle(fontSize: 15))),
    );

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Erro: Usuário não autenticado.")),
      );
      return;
    }

    final tipoBilhete = _tipoBilheteSelecionado;
    final quantidadeComprada = _quantidade;
    final campoQtd = tipoBilhete == 'VIP' ? 'qtdVIP' : 'qtdNormal';
    final precoUnitario = tipoBilhete == 'VIP' ? widget.evento.precoVIP : widget.evento.precoNormal;
    final precoTotal = precoUnitario * quantidadeComprada;

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final eventoRef =
        FirebaseFirestore.instance.collection('eventos').doc(widget.evento.id);
        final eventoSnapshot = await transaction.get(eventoRef);

        if (!eventoSnapshot.exists) {
          throw Exception("O evento não foi encontrado.");
        }

        final dadosEvento = eventoSnapshot.data()!;
        final stockAtual = dadosEvento[campoQtd] ?? 0;

        if (stockAtual < quantidadeComprada) {
          throw Exception("Estoque insuficiente para a compra.");
        }

        final novoStock = stockAtual - quantidadeComprada;
        transaction.update(eventoRef, {campoQtd: novoStock});

        debugPrint("DEBUG: Stock do evento atualizado com sucesso.");

        // ✅ CORREÇÃO: Adicionando o documento na coleção 'vendas'
        final vendaRef = FirebaseFirestore.instance.collection('vendas').doc();
        transaction.set(vendaRef, {
          'eventoId': widget.evento.id,
          'tipoBilhete': tipoBilhete,
          'quantidade': quantidadeComprada,
          'precoTotal': precoTotal,
          'usuarioId': user.uid,
          'criadoEm': FieldValue.serverTimestamp(),
          'status': 'concluído',
        });
        debugPrint("DEBUG: Venda registada na coleção 'vendas'.");

        final bilhetesCompradosRef = FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .collection('bilhetes_comprados');
        for (int i = 0; i < quantidadeComprada; i++) {
          transaction.set(bilhetesCompradosRef.doc(), {
            'eventoId': widget.evento.id,
            'titulo': widget.evento.titulo,
            'tipo': tipoBilhete,
            'quantidade': 1,
            'precoUnitario': tipoBilhete == 'VIP'
                ? widget.evento.precoVIP
                : widget.evento.precoNormal,
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
        debugPrint("DEBUG: Bilhetes registados em 'bilhetes_comprados'.");
      });

      // 📝 REGISTO DE ATIVIDADE: Regista que o utilizador fez uma compra de bilhetes.
      await logActivity("comprou $quantidadeComprada bilhetes do tipo $tipoBilhete para o evento '${widget.evento.titulo}'.");

      final List<Map<String, dynamic>> bilhetesData = [];
      for (int i = 0; i < quantidadeComprada; i++) {
        bilhetesData.add({
          'evento': widget.evento,
          'tipo': tipoBilhete,
          'nomeComprador': _nomeUsuario ?? 'Usuário',
          'precoUnitario': precoUnitario,
        });
      }

      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => BilhetesPdfPage(bilhetesData: bilhetesData)),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("🎉 Compra concluída! Gerando seus bilhetes...")),
      );
    } catch (e) {
      debugPrint("DEBUG: Erro no processo de compra: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Erro ao processar compra: ${e.toString()}")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final evento = widget.evento;

    final int estoqueTotalParaTipoSelecionado =
    _tipoBilheteSelecionado == 'VIP' ? evento.qtdVIP : evento.qtdNormal;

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
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        )
            : const SizedBox(),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border, color: Colors.white),
            onPressed: _adicionarAosFavoritos,
          ),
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
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image(
                image: evento.imagem.startsWith('http')
                    ? NetworkImage(evento.imagem)
                    : AssetImage(evento.imagem) as ImageProvider,
                fit: BoxFit.cover,
                height: 200,
                width: double.infinity,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 200,
                  width: double.infinity,
                  color: Colors.grey[800],
                  child: const Center(
                    child:
                    Icon(Icons.broken_image, size: 50, color: Colors.white70),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(evento.titulo,
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            const SizedBox(height: 8),
            Text(evento.descricao,
                style: const TextStyle(fontSize: 16, color: Colors.white70)),
            const SizedBox(height: 12),
            Text(
              "Bilhete Normal: ${_formatadorMoeda.format(evento.precoNormal)}  •  Estoque: ${evento.qtdNormal}",
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
            Text(
              "Bilhete VIP: ${_formatadorMoeda.format(evento.precoVIP)}  •  Estoque: ${evento.qtdVIP}",
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              "Data do Evento: ${evento.data}",
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              "Selecionado: $_tipoBilheteSelecionado",
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
            Text(
              "Preço unitário: ${_formatadorMoeda.format(_tipoBilheteSelecionado == 'VIP' ? evento.precoVIP : evento.precoNormal)}",
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text("Tipo:", style: TextStyle(color: Colors.white)),
                const SizedBox(width: 15),
                if (evento.qtdNormal > 0 || evento.qtdVIP > 0)
                  DropdownButton<String>(
                    value: _tipoBilheteSelecionado,
                    dropdownColor: Pallete.borderColor,
                    icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                    style: const TextStyle(color: Colors.white),
                    underline: Container(height: 0),
                    items: <String>[
                      if (evento.qtdNormal > 0) 'Normal',
                      if (evento.qtdVIP > 0) 'VIP',
                    ].map((String tipo) {
                      return DropdownMenuItem<String>(
                        value: tipo,
                        child: Text(
                          tipo,
                          style: const TextStyle(color: Colors.white),
                        ),
                      );
                    }).toList(),
                    onChanged: (valor) {
                      if (valor != null) {
                        setState(() {
                          _tipoBilheteSelecionado = valor;
                          _quantidade = 1;
                        });
                      }
                    },
                  )
                else
                  const Text("Nenhum tipo disponível",
                      style: TextStyle(color: Colors.white54)),
              ],
            ),
            const Divider(height: 30, color: Colors.white24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Quantidade:",
                    style: TextStyle(fontSize: 16, color: Colors.white)),
                Row(
                  children: [
                    IconButton(
                      onPressed: _quantidade > 1 ? _diminuir : null,
                      icon: const Icon(Icons.remove, color: Colors.white),
                    ),
                    Text("$_quantidade",
                        style: const TextStyle(fontSize: 16, color: Colors.white)),
                    IconButton(
                      onPressed: _quantidade < estoqueTotalParaTipoSelecionado
                          ? _aumentar
                          : null,
                      icon: const Icon(Icons.add, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: estoqueTotalParaTipoSelecionado > 0 && _quantidade > 0
                        ? _adicionarAoCarrinho
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Pallete.gradient2,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.shopping_bag, color: Colors.white),
                    label: const Text("Adicionar ao carrinho"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: estoqueTotalParaTipoSelecionado > 0 && _quantidade > 0
                        ? () {
                      final estoqueDisponivel =
                      _tipoBilheteSelecionado == 'VIP'
                          ? evento.qtdVIP
                          : evento.qtdNormal;

                      if (_quantidade > estoqueDisponivel) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "❌ A quantidade solicitada ultrapassa o estoque disponível.",
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                        );
                        return;
                      }

                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.black87,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) {
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text("Escolha o método de pagamento",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 20),
                                ListTile(
                                  leading: const Icon(Icons.phone_android,
                                      color: Colors.greenAccent),
                                  title: const Text("M-Pesa",
                                      style: TextStyle(color: Colors.white)),
                                  onTap: () {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              "Pagamento via M-Pesa selecionado.")),
                                    );
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.phonelink_ring,
                                      color: Colors.orangeAccent),
                                  title: const Text("Emola",
                                      style: TextStyle(color: Colors.white)),
                                  onTap: () {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              "Pagamento via Emola selecionado.")),
                                    );
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.credit_card,
                                      color: Colors.blueAccent),
                                  title: const Text(
                                      "Cartão (Crédito/Débito)",
                                      style: TextStyle(color: Colors.white)),
                                  onTap: () {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              "Pagamento via Cartão selecionado.")),
                                    );
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(
                                      Icons.check_circle_outline,
                                      color: Colors.white),
                                  title: const Text("Simulação de pagamento",
                                      style: TextStyle(color: Colors.white)),
                                  onTap: _processarCompra,
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.payment, color: Colors.white),
                    label: const Text("Comprar agora"),
                  ),
                ),
              ],
            ),
          ],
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
      ),
    );
  }
}
