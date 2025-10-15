import 'package:flutter/material.dart';

class TelaTesteLogin extends StatelessWidget {
  const TelaTesteLogin({super.key});

  @override
  Widget build(BuildContext context) {
    print('✅ TelaTesteLogin carregou!');

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Botão funciona! 🎉')),
            );
          },
          child: const Text('Clique aqui'),
        ),
      ),
    );
  }
}