import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../pallete.dart';

class CadastroAdminScreen extends StatefulWidget {
  final String? adminId;
  final Map<String, dynamic>? dadosExistentes;

  const CadastroAdminScreen({
    super.key,
    this.adminId,
    this.dadosExistentes,
  });

  @override
  State<CadastroAdminScreen> createState() => _CadastroAdminScreenState();
}

class _CadastroAdminScreenState extends State<CadastroAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.adminId != null) {
      _isEditing = true;
      _nomeController.text = widget.dadosExistentes?['nome'] ?? '';
      _emailController.text = widget.dadosExistentes?['email'] ?? '';
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _emailController.dispose();
    _senhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        // Lógica para editar administrador existente
        await FirebaseFirestore.instance
            .collection('admins')
            .doc(widget.adminId)
            .update({
          'nome': _nomeController.text.trim(),
          'email': _emailController.text.trim(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Administrador atualizado com sucesso!")),
        );
      } else {
        // Lógica para cadastrar novo administrador
        final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _senhaController.text.trim(),
        );

        final uid = credential.user!.uid;

        await FirebaseFirestore.instance.collection('admins').doc(uid).set({
          'nome': _nomeController.text.trim(),
          'email': _emailController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'uid': uid,
          'role': 'admin',
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Administrador cadastrado com sucesso!")),
        );

        _formKey.currentState!.reset();
        _nomeController.clear();
        _emailController.clear();
        _senhaController.clear();
        _confirmarSenhaController.clear();
      }
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Erro: ${e.message}")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Erro inesperado: $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _campoTexto({
    required TextEditingController controller,
    required String label,
    bool obscure = false,
    TextInputType tipo = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: tipo,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Pallete.borderColor.withOpacity(0.2),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
        validator: validator ?? (value) {
          if (value == null || value.trim().isEmpty) return "Campo obrigatório!";
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: Text(_isEditing ? "Editar Administrador" : "Cadastrar Administrador"),
        backgroundColor: Pallete.gradient2,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _campoTexto(controller: _nomeController, label: "Nome completo"),
              _campoTexto(
                controller: _emailController,
                label: "E-mail",
                tipo: TextInputType.emailAddress,
              ),
              if (!_isEditing) // Oculta os campos de senha no modo de edição
                Column(
                  children: [
                    _campoTexto(
                      controller: _senhaController,
                      label: "Senha",
                      obscure: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Campo obrigatório!";
                        }
                        if (value.length < 6) {
                          return "Mínimo de 6 caracteres";
                        }
                        return null;
                      },
                    ),
                    _campoTexto(
                      controller: _confirmarSenhaController,
                      label: "Confirmar senha",
                      obscure: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Campo obrigatório!";
                        }
                        if (value != _senhaController.text) {
                          return "As senhas não coincidem!";
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              const SizedBox(height: 10),
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : ElevatedButton.icon(
                onPressed: _submitForm,
                icon: Icon(_isEditing ? Icons.save : Icons.admin_panel_settings),
                label: Text(_isEditing ? "Salvar Alterações" : "Cadastrar"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Pallete.gradient3,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
