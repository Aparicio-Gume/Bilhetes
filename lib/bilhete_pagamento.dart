import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BilheteWidget extends StatelessWidget {
  final String titulo;
  final String data;
  final String preco;
  final String imagem; // Pode ser URL de rede ou caminho de asset
  final String email;

  const BilheteWidget({
    super.key,
    required this.titulo,
    required this.data,
    required this.preco,
    required this.imagem,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    final qrData = '🎟️ Evento: $titulo\n📆 Data: $data\n💵 Valor: $preco\n👤 Cliente: $email';

    // Lógica para determinar se a imagem é de rede ou asset
    final ImageProvider ticketBackgroundImage;
    if (imagem.startsWith('http')) {
      ticketBackgroundImage = NetworkImage(imagem);
    } else {
      ticketBackgroundImage = AssetImage(imagem);
    }

    return Material( // Importante para o screenshot capturar corretamente o fundo
      color: Colors.transparent, // Define como transparente para que a imagem de fundo do Container seja visível
      child: Container(
        padding: const EdgeInsets.all(16),
        width: 350, // Defina uma largura fixa para a captura ser consistente
        // height: 500, // Opcional: Defina uma altura fixa se quiser mais controle
        decoration: BoxDecoration(
          color: Colors.white, // Cor de fallback caso a imagem não carregue
          borderRadius: BorderRadius.circular(16),
          image: DecorationImage(
            image: ticketBackgroundImage, // Usa a ImageProvider determinada
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.4), BlendMode.darken),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Garante que a coluna não ocupe espaço desnecessário
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(titulo,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text("Data: $data", style: const TextStyle(color: Colors.white70)),
            Text("Preço: $preco", style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            QrImageView(
              data: qrData,
              size: 100,
              foregroundColor: Colors.white,
              // backgroundColor: Colors.white, // Opcional: para um fundo branco no QR
            ),
            const SizedBox(height: 6),
            Text(email, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}