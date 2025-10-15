import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bilhetes/pallete.dart';
import 'package:intl/intl.dart';

class AdminFeedbackScreen extends StatelessWidget {
  const AdminFeedbackScreen({super.key});


  List<Widget> _buildStarRating(double rating) {
    List<Widget> stars = [];
    int fullStars = rating.floor();

    for (int i = 0; i < 5; i++) {
      if (i < fullStars) {
        stars.add(const Icon(Icons.star, color: Colors.amber, size: 20));
      } else {
        stars.add(const Icon(Icons.star_border, color: Colors.grey, size: 20));
      }
    }
    return stars;
  }

  Future<String> _fetchUserName(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('clientes').doc(userId).get();
      return doc.data()?['nome'] ?? 'Usuário Desconhecido';
    } catch (e) {
      debugPrint('Erro ao buscar nome do usuário: $e');
      return 'Usuário Desconhecido';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: const Text('Feedbacks dos Usuários', style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('feedbacks')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Erro ao carregar feedbacks.',
                style: TextStyle(color: Colors.red),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Nenhum feedback disponível no momento.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          final feedbacks = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: feedbacks.length,
            itemBuilder: (context, index) {
              final feedbackData = feedbacks[index].data() as Map<String, dynamic>;
              final rating = feedbackData['rating'] as double? ?? 0.0;
              final feedbackText = feedbackData['feedback'] as String? ?? 'Sem feedback';
              final userId = feedbackData['userId'] as String? ?? 'Desconhecido';
              final timestamp = feedbackData['timestamp'] as Timestamp?;

              final formattedDate = timestamp != null
                  ? DateFormat('dd/MM/yyyy HH:mm').format(timestamp.toDate())
                  : 'Data desconhecida';

              return FutureBuilder<String>(
                future: _fetchUserName(userId),
                builder: (context, userSnapshot) {
                  final userName = userSnapshot.data ?? 'Carregando...';

                  return Card(
                    color: Pallete.borderColor,
                    margin: const EdgeInsets.only(bottom: 16.0),
                    elevation: 4.0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: _buildStarRating(rating),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            feedbackText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.0,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Divider(color: Colors.white24),
                          const SizedBox(height: 8),
                          Text(
                            'Usuário: $userName',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12.0,
                            ),
                          ),
                          Text(
                            'Enviado em: $formattedDate',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12.0,
                            ),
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
