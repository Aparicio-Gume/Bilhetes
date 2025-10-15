import 'package:flutter/material.dart';
import 'package:bilhetes/pallete.dart';

class LoginFiled extends StatelessWidget {
  final String hintText;
  final bool isPasswordField;
  final TextEditingController controller; // 🔹 Adicionando controller

  const LoginFiled({
    super.key,
    required this.hintText,
    required this.controller, // 🔹 Obrigatório agora
    this.isPasswordField = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      height: 50,
      child: TextFormField(
        controller: controller, // 🔹 Agora está sendo utilizado corretamente
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: Pallete.borderColor,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: Pallete.gradient2,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          hintText: hintText,
          hintStyle: const TextStyle(color: Colors.white70),
        ),
        obscureText: isPasswordField,
      ),
    );
  }
}