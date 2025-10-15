import 'package:flutter/material.dart';
import 'package:bilhetes/pallete.dart';

class GradientButton extends StatelessWidget {
  final VoidCallback onPressed; // 🔹 Adicionando parâmetro para ação no botão

  const GradientButton({super.key, required this.onPressed}); // 🔹 Agora exige `onPressed`

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      height: 50,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Pallete.gradient1, Pallete.gradient2, Pallete.gradient3],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed, //
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 2,
          ),
          child: const Text(
            'Entrar',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}