import 'package:bilhetes/bilhetes.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bilhetes/pallete.dart';
import 'package:bilhetes/tela_favoritos.dart';
import 'package:bilhetes/tela_perfil.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final TextEditingController _feedbackController = TextEditingController();
  double _rating = 3.0; // Avaliação inicial de 3 estrelas
  int _selectedIndex = 2; // ✅ Define o índice do botão 'Feedback' como selecionado por padrão

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, faça login para enviar feedback.')),
      );
      return;
    }

    if (_feedbackController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O feedback não pode estar vazio.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('feedbacks').add({
        'userId': user.uid,
        'feedback': _feedbackController.text.trim(),
        'rating': _rating,
        'timestamp': FieldValue.serverTimestamp(),
      });


      _feedbackController.clear();
      setState(() {
        _rating = 3.0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feedback enviado com sucesso!')),
      );

      // Volta para a tela anterior
      Navigator.pop(context);

    } catch (e) {
      debugPrint("DEBUG: Erro ao enviar feedback: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao enviar feedback. Tente novamente mais tarde.')),
      );
    }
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
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TelaFavoritos()),
        );
        break;
      case 2:
      // Já estamos na tela de Feedback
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
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: const Text("Deixe seu Feedback", style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.gradient2,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Avalie o nosso sistema:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Pallete.gradient2,
                inactiveTrackColor: Colors.white24,
                thumbColor: Pallete.gradient3,
                overlayColor: Pallete.gradient2.withOpacity(0.2),
                valueIndicatorColor: Pallete.gradient2,
                showValueIndicator: ShowValueIndicator.always,
              ),
              child: Slider(
                value: _rating,
                min: 1.0,
                max: 5.0,
                divisions: 4,
                label: '${_rating.toInt()} estrelas',
                onChanged: (newRating) {
                  setState(() {
                    _rating = newRating;
                  });
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(5, (index) {
                return Text(
                  '${index + 1}',
                  style: const TextStyle(color: Colors.white70),
                );
              }),
            ),
            const SizedBox(height: 30),
            const Text(
              'Nos diga o que você acha do nosso sistema?:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _feedbackController,
              maxLines: 5,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Escreva seu feedback aqui...',
                hintStyle: const TextStyle(color: Colors.white70),
                filled: true,
                fillColor: Pallete.borderColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _submitFeedback,
              style: ElevatedButton.styleFrom(
                backgroundColor: Pallete.gradient2,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Enviar Feedback',
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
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
        backgroundColor: Pallete.borderColor.withOpacity(0.3),
      ),
    );
  }
}
