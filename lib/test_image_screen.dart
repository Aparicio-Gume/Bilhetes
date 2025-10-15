import 'dart:io'; // Para File em plataformas não-web
import 'dart:typed_data'; // Para Uint8List
import 'package:flutter/foundation.dart'; // Para kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img; // Certifique-se de ter esta dependência no pubspec.yaml

class TestImageScreen extends StatefulWidget {
  const TestImageScreen({super.key});

  @override
  State<TestImageScreen> createState() => _TestImageScreenState();
}

class _TestImageScreenState extends State<TestImageScreen> {
  // Variáveis para armazenar a imagem selecionada
  File? _imagemEvento; // Para mobile/desktop
  Uint8List? _imagemBytesWeb; // Para web

  // Variável para indicar se a imagem foi selecionada
  bool _imagemSelecionadaComSucesso = false;

  // Método para selecionar a imagem
  Future<void> _selecionarImagem() async {
    debugPrint('DEBUG TESTE: [selecionarImagem] Iniciando seleção de imagem...');
    final picker = ImagePicker();
    final imagemSelecionada = await picker.pickImage(source: ImageSource.gallery);

    if (imagemSelecionada != null) {
      debugPrint('DEBUG TESTE: [selecionarImagem] Imagem selecionada: ${imagemSelecionada.path}');
      try {
        final bytes = await imagemSelecionada.readAsBytes();
        setState(() {
          if (kIsWeb) {
            _imagemBytesWeb = bytes;
            debugPrint('DEBUG TESTE: [selecionarImagem] WEB - _imagemBytesWeb preenchido com ${bytes.length} bytes.');
          } else {
            _imagemEvento = File(imagemSelecionada.path);
            debugPrint('DEBUG TESTE: [selecionarImagem] MOBILE/DESKTOP - _imagemEvento preenchido com o caminho: ${_imagemEvento?.path}');
          }
          _imagemSelecionadaComSucesso = true; // Define como verdadeiro se a seleção for bem-sucedida
        });
        debugPrint('DEBUG TESTE: [selecionarImagem] setState concluído. Variável da imagem atualizada.');
      } catch (e, stackTrace) {
        debugPrint('ERRO TESTE: [selecionarImagem] Falha ao ler bytes da imagem ou ao atualizar o estado: $e');
        debugPrint('STACK TESTE: $stackTrace');
        setState(() {
          _imagemSelecionadaComSucesso = false; // Define como falso em caso de erro
        });
      }
    } else {
      debugPrint('DEBUG TESTE: [selecionarImagem] Nenhuma imagem foi selecionada ou a seleção foi cancelada pelo usuário.');
      setState(() {
        _imagemSelecionadaComSucesso = false; // Define como falso se nada for selecionado
      });
    }
  }

  // Bloco visual para exibir a imagem e o botão de seleção
  Widget _blocoImagemTeste() {
    return GestureDetector(
      onTap: () {
        debugPrint('DEBUG TESTE: [blocoImagemTeste] GestureDetector detectou um toque! Chamando _selecionarImagem()...');
        _selecionarImagem();
      },
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.blueGrey[800], // Cor de fundo simples
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white24),
        ),
        child: kIsWeb && _imagemBytesWeb != null
            ? ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.memory(_imagemBytesWeb!, fit: BoxFit.cover),
        )
            : _imagemEvento != null
            ? ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Image.file(_imagemEvento!, fit: BoxFit.cover),
        )
            : const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image, size: 60, color: Colors.white70),
            SizedBox(height: 10),
            Text("Toque para selecionar imagem",
                style: TextStyle(color: Colors.white70, fontSize: 18)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Teste de Seleção de Imagem"),
        backgroundColor: Colors.blue[700],
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _blocoImagemTeste(),
            const SizedBox(height: 20),
            // Indicador de sucesso ou falha na seleção
            if (_imagemSelecionadaComSucesso)
              const Text(
                "✅ Imagem selecionada com sucesso na UI!",
                style: TextStyle(color: Colors.green, fontSize: 16),
                textAlign: TextAlign.center,
              )
            else if (_imagemEvento == null && _imagemBytesWeb == null)
              const Text(
                "Aguardando seleção da imagem...",
                style: TextStyle(color: Colors.orange, fontSize: 16),
                textAlign: TextAlign.center,
              )
            else
              const Text(
                "❌ Falha na seleção da imagem ou cancelada.",
                style: TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 20),
            // Botão de teste para reforçar (opcional, pode remover se o GestureDetector funcionar)
            ElevatedButton(
              onPressed: () {
                debugPrint('DEBUG TESTE: Botão "Tentar Novamente" pressionado!');
                _selecionarImagem();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: const Text(
                "Tentar Selecionar Imagem Novamente",
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}