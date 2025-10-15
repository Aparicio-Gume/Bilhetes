import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:bilhetes/pallete.dart';
import 'package:bilhetes/evento.dart';
import 'package:bilhetes/bilhetes_pdf_page.dart';
import 'package:bilhetes/tela_favoritos.dart';
import 'package:bilhetes/tela_perfil.dart';

// Classe de modelo para um item no carrinho.
class ItemCarrinho {
  final String id;
  final String titulo;
  final String imagemUrl;
  final String tipo;
  final int quantidade;
  final double precoUnitario;
  final double subtotal;
  final String? eventoId;

  ItemCarrinho({
    required this.id,
    required this.titulo,
    required this.imagemUrl,
    required this.tipo,
    required this.quantidade,
    required this.precoUnitario,
    required this.subtotal,
    this.eventoId,
  });

  factory ItemCarrinho.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      throw Exception("Dados do item do carrinho estão nulos.");
    }
    return ItemCarrinho(
      id: doc.id,
      titulo: data['titulo'] ?? 'Título indisponível',
      imagemUrl: data['imagemUrl'] ?? '',
      tipo: data['tipo'] ?? '',
      quantidade: (data['quantidade'] as num?)?.toInt() ?? 0,
      precoUnitario: (data['precoUnitario'] as num?)?.toDouble() ?? 0.0,
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0.0,
      eventoId: data['eventoId'] as String?,
    );
  }
}

class TelaCarrinho extends StatefulWidget {
  const TelaCarrinho({super.key});

  @override
  State<TelaCarrinho> createState() => _TelaCarrinhoState();
}

class _TelaCarrinhoState extends State<TelaCarrinho> {
  final NumberFormat _formatadorMoeda =
  NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT', decimalDigits: 2);

  String? _nomeUsuario;
  int _selectedIndex = 0;
  // Mapa para rastrear o estado de carregamento por item.
  final Map<String, bool> _isUpdating = {};

  @override
  void initState() {
    super.initState();
    _carregarNomeUsuario();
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
        MaterialPageRoute(builder: (_) => const TelaPerfil()),
      ).then((_) {
        setState(() => _selectedIndex = 0);
      });
    }
  }

  void _removerItem(String itemId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      setState(() {
        _isUpdating[itemId] = true;
      });
      await FirebaseFirestore.instance
          .collection('clientes')
          .doc(user.uid)
          .collection('carrinho')
          .doc(itemId)
          .delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Item removido do carrinho.",
                style: TextStyle(fontSize: 15))),
      );
    } catch (e) {
      debugPrint("DEBUG: Erro ao remover item do carrinho: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Erro ao remover item: ${e.toString()}",
                style: const TextStyle(fontSize: 15))),
      );
    } finally {
      setState(() {
        _isUpdating.remove(itemId);
      });
    }
  }

  void _aumentarQuantidade(ItemCarrinho item) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (item.eventoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "❌ O ID do evento para este bilhete está faltando. Por favor, remova e adicione novamente.",
                style: TextStyle(fontSize: 15))),
      );
      return;
    }

    try {
      setState(() {
        _isUpdating[item.id] = true;
      });
      final eventoDoc = await FirebaseFirestore.instance
          .collection('eventos')
          .doc(item.eventoId)
          .get();
      if (!eventoDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  "❌ Erro: O evento para este bilhete não existe mais. Remova o item do carrinho.",
                  style: TextStyle(fontSize: 15))),
        );
        return;
      }

      final eventoData = eventoDoc.data();
      final estoqueDisponivel = item.tipo == 'VIP'
          ? (eventoData!['qtdVIP'] as num?)?.toInt() ?? 0
          : (eventoData!['qtdNormal'] as num?)?.toInt() ?? 0;

      if (item.quantidade < estoqueDisponivel) {
        final novaQuantidade = item.quantidade + 1;
        final novoSubtotal = novaQuantidade * item.precoUnitario;
        await FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .collection('carrinho')
            .doc(item.id)
            .update({
          'quantidade': novaQuantidade,
          'subtotal': novoSubtotal,
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "❌ Quantidade máxima de bilhetes (${item.quantidade}) atingida.",
              style: const TextStyle(fontSize: 15),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("DEBUG: Erro ao aumentar quantidade: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Erro ao aumentar quantidade: ${e.toString()}",
                style: const TextStyle(fontSize: 15))),
      );
    } finally {
      setState(() {
        _isUpdating.remove(item.id);
      });
    }
  }

  void _diminuirQuantidade(ItemCarrinho item) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (item.eventoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "❌ O ID do evento para este bilhete está faltando. Por favor, remova e adicione novamente.",
                style: TextStyle(fontSize: 15))),
      );
      return;
    }

    try {
      setState(() {
        _isUpdating[item.id] = true;
      });
      if (item.quantidade > 1) {
        final novaQuantidade = item.quantidade - 1;
        final novoSubtotal = novaQuantidade * item.precoUnitario;
        await FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .collection('carrinho')
            .doc(item.id)
            .update({
          'quantidade': novaQuantidade,
          'subtotal': novoSubtotal,
        });
      }
    } catch (e) {
      debugPrint("DEBUG: Erro ao diminuir quantidade: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Erro ao diminuir quantidade: ${e.toString()}",
                style: const TextStyle(fontSize: 15))),
      );
    } finally {
      setState(() {
        _isUpdating.remove(item.id);
      });
    }
  }

  void _mostrarMetodosPagamento(List<ItemCarrinho> carrinhoItems) {
    if (carrinhoItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "❌ O carrinho está vazio! Adicione itens para continuar.",
                style: TextStyle(fontSize: 15))),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Pallete.backgroundColor,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                  "Escolha o método de pagamento",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.phone_android, color: Colors.greenAccent),
                title: const Text("M-Pesa", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Pagamento via M-Pesa selecionado.")),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.phonelink_ring, color: Colors.orangeAccent),
                title: const Text("Emola", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Pagamento via Emola selecionado.")),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.credit_card, color: Colors.blueAccent),
                title: const Text("Cartão (Crédito/Débito)",
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Pagamento via Cartão selecionado.")),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.check_circle_outline, color: Colors.white),
                title: const Text("Simulação de pagamento",
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _finalizarCompra(carrinhoItems);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _finalizarCompra(List<ItemCarrinho> carrinhoItems) async {
    setState(() {
      _isUpdating['checkout'] = true;
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("❌ Erro: Usuário não autenticado.",
                style: TextStyle(fontSize: 15))),
      );
      setState(() {
        _isUpdating.remove('checkout');
      });
      return;
    }

    WriteBatch batch = FirebaseFirestore.instance.batch();
    final List<Map<String, dynamic>> bilhetesData = [];

    try {
      for (final item in carrinhoItems) {
        if (item.eventoId == null) {
          debugPrint("DEBUG: Item sem eventoId encontrado no carrinho e ignorado na compra.");
          continue;
        }

        final eventoRef =
        FirebaseFirestore.instance.collection('eventos').doc(item.eventoId);
        final eventoDoc = await eventoRef.get();

        if (!eventoDoc.exists) {
          throw Exception("O evento '${item.titulo}' não existe mais.");
        }

        final eventoData = eventoDoc.data();
        if (eventoData == null) {
          throw Exception("Dados do evento '${item.titulo}' estão nulos.");
        }

        final String campoQtd = item.tipo == 'VIP' ? 'qtdVIP' : 'qtdNormal';
        final int estoqueAtual = (eventoData[campoQtd] as num?)?.toInt() ?? 0;

        if (estoqueAtual < item.quantidade) {
          throw Exception("Estoque insuficiente para '${item.titulo}'.");
        }

        batch.update(
            eventoRef, {campoQtd: FieldValue.increment(-item.quantidade)});

        for (int i = 0; i < item.quantidade; i++) {
          final bilhetesRef = FirebaseFirestore.instance
              .collection('clientes')
              .doc(user.uid)
              .collection('bilhetes_comprados')
              .doc();

          batch.set(bilhetesRef, {
            'eventoId': item.eventoId,
            'titulo': item.titulo,
            'tipo': item.tipo,
            'quantidade': 1,
            'precoUnitario': item.precoUnitario,
            'timestamp': FieldValue.serverTimestamp(),
          });

          bilhetesData.add({
            'evento': Evento.fromFirestore(eventoDoc),
            'tipo': item.tipo,
            'nomeComprador': _nomeUsuario ?? 'Usuário',
            'precoUnitario': item.precoUnitario,
          });
        }

        final carrinhoRef = FirebaseFirestore.instance
            .collection('clientes')
            .doc(user.uid)
            .collection('carrinho')
            .doc(item.id);
        batch.delete(carrinhoRef);
      }

      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("🎉 Compra concluída! Gerando seus bilhetes...",
                style: TextStyle(fontSize: 15))),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => BilhetesPdfPage(bilhetesData: bilhetesData)),
      );
    } catch (e) {
      debugPrint("DEBUG: Erro ao finalizar a compra: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("❌ Erro ao processar compra: ${e.toString()}",
                style: const TextStyle(fontSize: 15))),
      );
    } finally {
      setState(() {
        _isUpdating.remove('checkout');
      });
    }
  }

  // Widget _buildTotal atualizado para remover a borda e o fundo.
  Widget _buildTotal(List<ItemCarrinho> items) {
    final double total =
    items.fold(0.0, (sum, item) => sum + item.subtotal);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Total:",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          Text(_formatadorMoeda.format(total),
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ],
      ),
    );
  }

  // Card simplificado para corresponder à imagem do usuário.
  Widget _buildCartItem(ItemCarrinho item) {
    final bool isUpdatingItem = _isUpdating[item.id] == true;

    return Card(
      color: Pallete.borderColor,
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image(
                image: item.imagemUrl.startsWith('http')
                    ? NetworkImage(item.imagemUrl)
                    : AssetImage(item.imagemUrl) as ImageProvider,
                fit: BoxFit.cover,
                height: 70,
                width: 70,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 70,
                  width: 70,
                  color: Colors.grey[800],
                  child: const Center(
                    child: Icon(Icons.broken_image, size: 30, color: Colors.white70),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.titulo,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                      "Tipo: ${item.tipo} | Qtd: ${item.quantidade}",
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(
                    "Preço: ${_formatadorMoeda.format(item.subtotal)}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 24),
              onPressed: isUpdatingItem ? null : () => _removerItem(item.id),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            "Você precisa estar autenticado para ver o carrinho.",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: const Text("Meu Carrinho", style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.gradient2,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('clientes')
              .doc(user.uid)
              .collection('carrinho')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Text('Erro: ${snapshot.error}',
                      style: const TextStyle(color: Colors.white)));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: Pallete.gradient2));
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                  child: Text("O carrinho está vazio.",
                      style: TextStyle(color: Colors.white)));
            }

            final carrinhoItems = snapshot.data!.docs
                .map((doc) => ItemCarrinho.fromFirestore(doc))
                .toList();

            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: carrinhoItems.length,
                    itemBuilder: (context, index) {
                      final item = carrinhoItems[index];
                      return _buildCartItem(item);
                    },
                  ),
                ),
                _buildTotal(carrinhoItems),
                ElevatedButton.icon(
                  onPressed: _isUpdating['checkout'] == true ? null : () => _mostrarMetodosPagamento(carrinhoItems),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Pallete.gradient2,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: _isUpdating['checkout'] == true
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                      : const Icon(Icons.payment, color: Colors.white),
                  label: Text(
                      _isUpdating['checkout'] == true ? "Processando..." : "Finalizar Compra",
                      style: const TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
