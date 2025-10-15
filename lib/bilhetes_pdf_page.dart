import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:bilhetes/evento.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:bilhetes/pallete.dart';
import 'package:http/http.dart' as http; // Adicionando a biblioteca http para carregar imagens

class BilhetesPdfPage extends StatelessWidget {
  final List<Map<String, dynamic>> bilhetesData;

  const BilhetesPdfPage({super.key, required this.bilhetesData});

  Future<Uint8List> generatePdf() async {
    final doc = pw.Document();
    final uuid = const Uuid();
    final NumberFormat formatadorMoeda =
    NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT', decimalDigits: 2);

    // Carregar a imagem do evento usando http para URLs externas
    pw.MemoryImage? eventoPdfImage;
    if (bilhetesData.isNotEmpty) {
      final evento = bilhetesData.first['evento'] as Evento;
      try {
        final response = await http.get(Uri.parse(evento.imagem));
        if (response.statusCode == 200) {
          eventoPdfImage = pw.MemoryImage(response.bodyBytes);
        } else {
          debugPrint("Erro: Imagem não encontrada com status code ${response.statusCode}");
        }
      } catch (e) {
        debugPrint("Erro ao carregar imagem: $e");
      }
    }

    // Criar um bilhete para cada item na lista
    for (var data in bilhetesData) {
      final evento = data['evento'] as Evento;
      final String tipoBilhete = data['tipo'];
      final String nomeComprador = data['nomeComprador'];
      final double precoUnitario = data['precoUnitario'];

      final bilheteId = uuid.v4();

      final qrPainter = QrPainter(
        data: bilheteId,
        version: QrVersions.auto,
        gapless: false,
        color: const Color.fromARGB(255, 0, 0, 0),
      );

      final ui.Image qrCodeImage = await qrPainter.toImage(200);
      final ByteData? qrCodeByteData =
      await qrCodeImage.toByteData(format: ui.ImageByteFormat.png);
      final qrCodePdfImage = qrCodeByteData != null
          ? pw.MemoryImage(qrCodeByteData.buffer.asUint8List())
          : null;

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Container(
                width: 500,
                height: 200,
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex("#ffffff"),
                  borderRadius: pw.BorderRadius.circular(15),
                  boxShadow: [
                    pw.BoxShadow(
                        color: PdfColor.fromHex("#000000"),
                        blurRadius: 15,
                        offset: const PdfPoint(0, 8))
                  ],
                ),
                child: pw.Row(
                  children: [
                    // Seção de Imagem (lado esquerdo)
                    pw.Expanded(
                      flex: 2,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromInt(Pallete.gradient2.value),
                          borderRadius: const pw.BorderRadius.only(
                            topLeft: pw.Radius.circular(15),
                            bottomLeft: pw.Radius.circular(15),
                          ),
                          image: eventoPdfImage != null
                              ? pw.DecorationImage(
                            image: eventoPdfImage!,
                            fit: pw.BoxFit.cover,
                          )
                              : null,
                        ),
                      ),
                    ),
                    // Linha de corte pontilhada (estilo visual)
                    pw.Container(
                      width: 1,
                      height: 200,
                      child: pw.ListView.builder(
                        itemCount: 40,
                        itemBuilder: (context, index) {
                          return pw.Container(
                              width: 1,
                              height: 3,
                              color: PdfColor.fromHex("#aaaaaa"));
                        },
                      ),
                    ),
                    // Seção de detalhes, QR Code e ID (lado direito)
                    pw.Expanded(
                      flex: 3,
                      child: pw.Padding(
                        padding: const pw.EdgeInsets.all(20),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  'RAFSTONE EVENTOS', // Nome da discoteca alterado
                                  style: pw.TextStyle(
                                      fontSize: 14, // Tamanho da fonte aumentado
                                      fontWeight: pw.FontWeight.bold,
                                      color: PdfColor.fromInt(Pallete.gradient2.value)),
                                ),
                                pw.SizedBox(height: 5),
                                pw.Text(
                                  evento.titulo,
                                  style: pw.TextStyle(
                                      fontSize: 18,
                                      fontWeight: pw.FontWeight.bold,
                                      color: PdfColor.fromHex("#333333")),
                                ),
                                pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text(
                                      'Bilhete $tipoBilhete',
                                      style: pw.TextStyle(
                                          fontSize: 12,
                                          color: PdfColor.fromHex("#666666")),
                                    ),
                                    pw.SizedBox(height: 5),
                                    pw.Text('Data: ${evento.data}',
                                        style: pw.TextStyle(
                                            fontSize: 12,
                                            fontWeight: pw.FontWeight.bold,
                                            color: PdfColor.fromHex("#333333"))),
                                    pw.SizedBox(height: 5),
                                    pw.Text(
                                      'Preço: ${formatadorMoeda.format(precoUnitario)}',
                                      style: pw.TextStyle(
                                          fontSize: 12,
                                          fontWeight: pw.FontWeight.bold,
                                          color: PdfColor.fromHex("#333333")),
                                    ),
                                  ],
                                ),
                                pw.Text(
                                  'Comprador: $nomeComprador',
                                  style: pw.TextStyle(
                                      fontSize: 10,
                                      color: PdfColor.fromHex("#999999")),
                                ),
                              ],
                            ),
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.center,
                              mainAxisAlignment: pw.MainAxisAlignment.center,
                              children: [
                                if (qrCodePdfImage != null)
                                  pw.Image(qrCodePdfImage, width: 80, height: 80),
                                pw.SizedBox(height: 5),
                                pw.Text(
                                  bilheteId.substring(0, 8).toUpperCase(),
                                  style: pw.TextStyle(
                                      fontSize: 10,
                                      fontWeight: pw.FontWeight.bold,
                                      color: PdfColor.fromHex("#333333")),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }
    return doc.save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallete.backgroundColor,
      appBar: AppBar(
        title: const Text('Seus Bilhetes', style: TextStyle(color: Colors.white)),
        backgroundColor: Pallete.gradient2,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: PdfPreview(
        build: (format) => generatePdf(),
      ),
    );
  }
}
