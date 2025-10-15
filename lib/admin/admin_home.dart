import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../pallete.dart';
import '../widget/drawer_admin.dart';
import 'clientes_screen.dart';
import 'eventos_screen.dart';


Future<void> logActivity(String mensagem) async {
  final usuarioAtual = FirebaseAuth.instance.currentUser;
  final email = usuarioAtual?.email ?? 'Sistema';
  await FirebaseFirestore.instance.collection('atividades').add({
    'mensagem': mensagem,
    'usuario': email,
    'timestamp': FieldValue.serverTimestamp(),
  });
}

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int clienteCount = 0;
  int eventoCount = 0;
  int totalBilhetesVendidos = 0;
  bool loginRegistrado = false;

  final NumberFormat _formatadorMoeda =
  NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    carregarEstatisticas();
    registrarLoginSeNecessario();
  }


  Future<void> registrarLoginSeNecessario() async {
    if (!loginRegistrado) {
      loginRegistrado = true;
      await logActivity("acessou o painel administrativo");
    }
  }


  Future<void> carregarEstatisticas() async {
    try {
      final clientes = await FirebaseFirestore.instance.collection('clientes').get();
      final eventos = await FirebaseFirestore.instance.collection('eventos').get();
      final vendasDocs = await FirebaseFirestore.instance.collection('vendas').get();

      int bilhetesVendidos = 0;
      for (var doc in vendasDocs.docs) {
        final data = doc.data();
        bilhetesVendidos += (data['quantidade'] as num?)?.toInt() ?? 0;
      }

      setState(() {
        clienteCount = clientes.docs.length;
        eventoCount = eventos.docs.length;
        totalBilhetesVendidos = bilhetesVendidos;
      });
    } catch (e) {
      debugPrint('Erro ao carregar estatísticas: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      drawer: DrawerAdmin(context: context),
      appBar: AppBar(
        title: const Text("Painel do Administrador"),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                // Emojis removidos aqui
                _buildMetricCard("Usuarios", "$clienteCount"),
                _buildMetricCard("Eventos", "$eventoCount"),
                _buildClickableMetricCard(
                  context,
                  "Vendas",
                  "$totalBilhetesVendidos",
                      () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const _DetalhesVendasScreen()),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),
            _buildSectionTitle('Atividade Recente'),
            _buildRecentActivityList(),
            const SizedBox(height: 32),
            _buildSectionTitle('⚡ Ações Rápidas'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildActionButton(
                  context,
                  "Usuarios cadastros",
                  Icons.person,
                      () async {
                    await logActivity("acessou a tela dos usuarios cadastros");
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ClientesScreen()));
                  },
                ),
                _buildActionButton(
                  context,
                  "Novo Evento",
                  Icons.event,
                      () async {
                    await logActivity("acessou a tela de criação de evento");
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const EventosScreen()));
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),
            _buildSectionTitle('📈 Gráfico de Vendas'),
            _buildGraficoVendas(),
            // A linha "const SizedBox(height: ...)" foi removida para evitar o overflow final.
          ],
        ),
      ),
    );
  }


  Widget _buildMetricCard(String title, String value) {
    return Container(
      width: 90, // Reduzido de 100 para 90
      height: 90, // Reduzido de 100 para 90
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Pallete.gradient1, Pallete.gradient2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Pallete.borderColor.withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12), // Reduzido de 16 para 12
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13), // Fonte ligeiramente menor
          ),
          const SizedBox(height: 4), // Reduzido de 8 para 4
          Text(
            value,
            style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), // Fonte ligeiramente menor
          ),
        ],
      ),
    );
  }


  Widget _buildClickableMetricCard(
      BuildContext context, String title, String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90, // Reduzido de 100 para 90
        height: 90, // Reduzido de 100 para 90
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Pallete.gradient1, Pallete.gradient2],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Pallete.borderColor.withOpacity(0.5),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12), // Reduzido de 16 para 12
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13), // Fonte ligeiramente menor
            ),
            const SizedBox(height: 4), // Reduzido de 8 para 4
            Text(
              value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), // Fonte ligeiramente menor
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildGraficoVendas() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('vendas').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 250,
            child:
            Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        if (snapshot.hasError) {
          debugPrint('Erro no StreamBuilder do gráfico de vendas: ${snapshot.error}');
          return const SizedBox(
            height: 250,
            child: Center(
                child: Text('Erro ao carregar dados de vendas',
                    style: TextStyle(color: Colors.redAccent))),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox(
            height: 250,
            child: Center(
                child: Text('Sem dados de vendas',
                    style: TextStyle(color: Colors.white54))),
          );
        }

        final vendas = snapshot.data!.docs;

        vendas.sort((a, b) {
          final aTimestamp = a['criadoEm'] as Timestamp?;
          final bTimestamp = b['criadoEm'] as Timestamp?;
          if (aTimestamp == null || bTimestamp == null) return 0;
          return aTimestamp.compareTo(bTimestamp);
        });

        final Map<String, int> vendasPorDia = {};
        for (var doc in vendas) {
          final data = doc['criadoEm'] as Timestamp?;
          if (data != null) {
            final dia = DateTime(
                data.toDate().year, data.toDate().month, data.toDate().day)
                .toIso8601String()
                .substring(0, 10);
            final quantidadeVendida = (doc['quantidade'] as num?)?.toInt() ?? 0;
            vendasPorDia[dia] = (vendasPorDia[dia] ?? 0) + quantidadeVendida;
          }
        }

        final diasOrdenados = vendasPorDia.keys.toList()..sort();
        final List<FlSpot> spots = [];
        for (int i = 0; i < diasOrdenados.length; i++) {
          final dia = diasOrdenados[i];
          final qtd = vendasPorDia[dia]!.toDouble();
          spots.add(FlSpot(i.toDouble(), qtd));
        }

        Widget getBottomTitles(double value, TitleMeta meta) {
          final index = value.toInt();
          if (index >= 0 && index < diasOrdenados.length) {
            final date = DateTime.parse(diasOrdenados[index]);
            return SideTitleWidget(
              axisSide: meta.axisSide,
              child: Text(
                '${date.day}/${date.month}',
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            );
          }
          return SideTitleWidget(
              axisSide: meta.axisSide,
              child: const Text('',
                  style: TextStyle(color: Colors.white70, fontSize: 10)));
        }

        return Container(
          height: 250,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Pallete.borderColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: LineChart(
            LineChartData(
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  tooltipBgColor: Pallete.gradient1.withOpacity(0.8),
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final dia = diasOrdenados[spot.x.toInt()];
                      final vendas = spot.y.toInt();
                      return LineTooltipItem(
                        'Vendas: $vendas\nDia: $dia',
                        const TextStyle(color: Colors.white),
                      );
                    }).toList();
                  },
                ),
              ),
              gridData: FlGridData(
                show: true,
                drawHorizontalLine: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) =>
                const FlLine(color: Colors.white12, strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: getBottomTitles,
                    interval: 1,
                    reservedSize: 30,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        value.toInt().toString(),
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                      );
                    },
                  ),
                ),
                topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: Pallete.borderColor, width: 1),
              ),
              lineBarsData: [
                LineChartBarData(
                  isCurved: true,
                  color: Colors.cyanAccent,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  spots: spots,
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        Colors.cyanAccent.withOpacity(0.3),
                        Colors.transparent,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Lista de atividades recentes
  Widget _buildRecentActivityList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('atividades')
          .orderBy('timestamp', descending: true)
          .limit(6)
          .snapshots(), // Alterado para snapshots() para real-time
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.white));
        } else if (snapshot.hasError) {
          return const Text('Erro ao carregar atividades recentes',
              style: TextStyle(color: Colors.redAccent));
        } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Text('Nenhuma atividade recente.',
              style: TextStyle(color: Colors.white70));
        }

        return Card(
          color: Pallete.borderColor,
          child: Column(
            children: snapshot.data!.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final mensagem = data['mensagem'] ?? 'Ação desconhecida';
              final usuario = data['usuario'] ?? 'Sistema';
              return _buildActivityItem('$usuario → $mensagem');
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildActivityItem(String activity) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.arrow_right, color: Colors.white54, size: 20),
          const SizedBox(width: 6),
          Flexible(
              child: Text(activity, style: const TextStyle(color: Colors.white))),
        ],
      ),
    );
  }


  Widget _buildActionButton(
      BuildContext context, String label, IconData icon, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white),
      label: Text(label, style: const TextStyle(color: Colors.white)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Pallete.gradient2,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}


class _DetalhesVendasScreen extends StatelessWidget {
  const _DetalhesVendasScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: const Text('Detalhes das Vendas'),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('vendas').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Nenhum dado de vendas encontrado.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          final vendasDocs = snapshot.data!.docs;
          final Map<String, Map<String, int>> vendasPorTipoPorEvento = {};
          final List<String> eventIds = [];

          for (var venda in vendasDocs) {
            final data = venda.data() as Map<String, dynamic>;
            final eventoId = data['eventoId'] as String?;
            final tipoBilhete = data['tipoBilhete'] as String?;
            final quantidade = (data['quantidade'] as num?)?.toInt() ?? 0;
            if (eventoId != null && tipoBilhete != null && quantidade > 0) {
              if (!vendasPorTipoPorEvento.containsKey(eventoId)) {
                vendasPorTipoPorEvento[eventoId] = {'Normal': 0, 'VIP': 0};
              }
              vendasPorTipoPorEvento[eventoId]![tipoBilhete] =
                  (vendasPorTipoPorEvento[eventoId]![tipoBilhete] ?? 0) + quantidade;
              if (!eventIds.contains(eventoId)) {
                eventIds.add(eventoId);
              }
            }
          }

          if (eventIds.isEmpty) {
            return const Center(
              child: Text(
                'Nenhum bilhete vendido encontrado.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection('eventos')
                .where(FieldPath.documentId, whereIn: eventIds)
                .get(),
            builder: (context, eventSnapshot) {
              if (eventSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!eventSnapshot.hasData || eventSnapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    'Não foi possível carregar os nomes dos eventos.',
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              }

              final eventosDocs = eventSnapshot.data!.docs;
              final Map<String, Map<String, dynamic>> eventosDataMap = {
                for (var doc in eventosDocs)
                  doc.id: {
                    'titulo': doc['titulo'] as String,
                    'imagem': doc['imagem'] as String,
                    'qtdNormal': (doc['qtdNormal'] as num?)?.toInt() ?? 0,
                    'qtdVIP': (doc['qtdVIP'] as num?)?.toInt() ?? 0,
                  }
              };
              final List<String> sortedEventIds = vendasPorTipoPorEvento.keys.toList()
                ..sort((a, b) =>
                    (eventosDataMap[a]?['titulo'] ?? '')
                        .compareTo(eventosDataMap[b]?['titulo'] ?? ''));

              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: sortedEventIds.length,
                itemBuilder: (context, index) {
                  final eventoId = sortedEventIds[index];
                  final eventoData = eventosDataMap[eventoId]!;
                  final nomeEvento = eventoData['titulo'] as String;
                  final imagemUrl = eventoData['imagem'] as String;
                  final totalQtdNormal = eventoData['qtdNormal'] as int;
                  final totalQtdVIP = eventoData['qtdVIP'] as int;
                  final vendasNormal = vendasPorTipoPorEvento[eventoId]?['Normal'] ?? 0;
                  final vendasVIP = vendasPorTipoPorEvento[eventoId]?['VIP'] ?? 0;
                  final bilhetesVendidosTotal = vendasNormal + vendasVIP;

                  final restantesNormal = totalQtdNormal - vendasNormal;
                  final restantesVIP = totalQtdVIP - vendasVIP;

                  return Card(
                    color: Pallete.borderColor,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imagemUrl,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[800],
                            child: const Icon(Icons.broken_image,
                                size: 30, color: Colors.white70),
                          ),
                        ),
                      ),
                      title: Text(
                        nomeEvento,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bilhetes vendidos: $bilhetesVendidosTotal',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Normal: $restantesNormal restantes',
                            style: TextStyle(
                                color: restantesNormal > 0
                                    ? Colors.greenAccent
                                    : Colors.redAccent),
                          ),
                          Text(
                            'VIP: $restantesVIP restantes',
                            style: TextStyle(
                                color: restantesVIP > 0
                                    ? Colors.greenAccent
                                    : Colors.redAccent),
                          ),
                        ],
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
