import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bilhetes/pallete.dart';

class ClienteCadastroScreen extends StatefulWidget {
  const ClienteCadastroScreen({super.key});

  @override
  _ClienteCadastroScreenState createState() => _ClienteCadastroScreenState();
}

class _ClienteCadastroScreenState extends State<ClienteCadastroScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefoneController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();
  final TextEditingController _confirmarSenhaController =
      TextEditingController();
  bool _isLoading = false;

  // 🔹 Função para cadastrar no Firebase Authentication e salvar no Firestore
  Future<void> _cadastrarCliente() async {
    if (_formKey.currentState!.validate()) {
      print("✅ Validação passou, cadastrando usuário");

      setState(() => _isLoading = true);

      try {
        // 🔹 Criando o usuário no Firebase Authentication
        UserCredential userCredential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _senhaController.text.trim(),
        );

        // 🔹 Salvando os dados no Firestore com o `uid` correto
        await FirebaseFirestore.instance
            .collection("clientes")
            .doc(userCredential.user!.uid)
            .set({
          "nome": _nomeController.text.trim(),
          "email": _emailController.text.trim(),
          "telefone": _telefoneController.text.trim(),
          "createdAt": FieldValue.serverTimestamp(),
          // ⏱ Data de criação
          "lastLogin": FieldValue.serverTimestamp(),
          // 🔁 Última vez que acessou
          "uid": userCredential.user!.uid,
        });

        await FirebaseFirestore.instance.collection('atividades').add({
          'mensagem': 'Novo cliente cadastrado: ${_nomeController.text.trim()}',
          'usuario': FirebaseAuth.instance.currentUser?.email ?? 'Sistema',
          'timestamp': FieldValue.serverTimestamp(),
        });

        print("🎉 Cadastro realizado com sucesso!");

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Cadastro realizado com sucesso!")),
        );

        _nomeController.clear();
        _emailController.clear();
        _telefoneController.clear();
        _senhaController.clear();
      } catch (e) {
        print("❌ Erro ao cadastrar: $e");

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Erro ao cadastrar: $e")),
        );
      }

      setState(() => _isLoading = false);
    } else {
      print("❌ Validação falhou, os campos estão incorretos.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: const Text("Cadastro"),
        backgroundColor: Pallete.gradient2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nomeController, "Nome", Icons.person),
              _buildTextField(_emailController, "E-mail", Icons.email,
                  email: true),
              _buildTextField(_telefoneController, "Telefone", Icons.phone,
                  phone: true),
              _buildTextField(_senhaController, "Senha", Icons.lock,
                  obscureText: true),
              _buildTextField(_confirmarSenhaController, "Confirmar senha",
                  Icons.lock_outline,
                  obscureText: true),
              const SizedBox(height: 20),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: () {
                        if (_senhaController.text !=
                            _confirmarSenhaController.text) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text("❌ As senhas não coincidem")),
                          );
                          return;
                        }
                        _cadastrarCliente();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Pallete.gradient3,
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 30),
                      ),
                      child: const Text("Cadastrar",
                          style: TextStyle(fontSize: 18, color: Colors.white)),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {bool obscureText = false, bool email = false, bool phone = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: email
            ? TextInputType.emailAddress
            : (phone ? TextInputType.phone : TextInputType.text),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Pallete.gradient3),
          filled: true,
          fillColor: Pallete.borderColor.withOpacity(0.2),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) return "Campo obrigatório!";
          if (email && !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value))
            return "E-mail inválido!";
          if (phone && value.length < 9) return "Telefone inválido!";
          if (obscureText && value.length < 6)
            return "Senha deve ter pelo menos 6 caracteres!";
          return null;
        },
      ),
    );
  }
}
