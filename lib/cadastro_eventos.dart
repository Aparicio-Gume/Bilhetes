import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'package:bilhetes/pallete.dart';

class CadastroEventoScreen extends StatefulWidget {
  final String? eventoId;
  final Map<String, dynamic>? dadosExistentes;

  const CadastroEventoScreen({super.key, this.eventoId, this.dadosExistentes});

  @override
  State<CadastroEventoScreen> createState() => _CadastroEventoScreenState();
}

class _CadastroEventoScreenState extends State<CadastroEventoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _precoNormalController = TextEditingController();
  final _precoVIPController = TextEditingController();
  final _quantidadeNormalController = TextEditingController();
  final _quantidadeVIPController = TextEditingController();
  final _dataEventoController = TextEditingController();
  final _localEventoController = TextEditingController();

  // A variável `_dataSelecionada` é o que vamos usar para salvar no Firestore
  // porque é um objeto DateTime, que o Firestore converte para Timestamp.
  DateTime? _dataSelecionada;

  bool _isLoading = false;
  bool _eventoDestaque = false;

  final NumberFormat _formatadorMoeda =
  NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT', decimalDigits: 2);

  final TextInputFormatter moedaFormatter = TextInputFormatter.withFunction(
        (oldValue, newValue) {
      String numLimpo = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
      if (numLimpo.isEmpty) numLimpo = '0';
      final double valor = double.parse(numLimpo) / 100;
      final novoTexto =
      NumberFormat.currency(locale: 'pt_MZ', symbol: 'MT').format(valor);

      return TextEditingValue(
        text: novoTexto,
        selection: TextSelection.collapsed(offset: novoTexto.length),
      );
    },
  );

  File? _imagemEvento;
  Uint8List? _imagemBytesWeb;

  @override
  void initState() {
    super.initState();
    if (widget.dadosExistentes != null) {
      _tituloController.text = widget.dadosExistentes!['titulo'] ?? '';
      _descricaoController.text = widget.dadosExistentes!['descricao'] ?? '';

      final double precoNormalExistente =
          (widget.dadosExistentes!['precoNormal'] as num?)?.toDouble() ?? 0.0;
      if (precoNormalExistente > 0) {
        _precoNormalController.text =
            _formatadorMoeda.format(precoNormalExistente);
      } else {
        _precoNormalController.text = '';
      }

      final double precoVIPExistente =
          (widget.dadosExistentes!['precoVIP'] as num?)?.toDouble() ?? 0.0;
      if (precoVIPExistente > 0) {
        _precoVIPController.text = _formatadorMoeda.format(precoVIPExistente);
      } else {
        _precoVIPController.text = '';
      }

      // ✅ ALTERAÇÃO: Lógica para converter o Timestamp do Firestore para uma String
      final Timestamp? timestamp = widget.dadosExistentes!['dataEvento'];
      if (timestamp != null) {
        _dataSelecionada = timestamp.toDate();
        _dataEventoController.text =
            DateFormat('dd/MM/yyyy').format(_dataSelecionada!);
      }

      _localEventoController.text = widget.dadosExistentes!['local'] ?? '';
      _quantidadeNormalController.text =
          widget.dadosExistentes!['qtdNormal']?.toString() ?? '';
      _quantidadeVIPController.text =
          widget.dadosExistentes!['qtdVIP']?.toString() ?? '';
      _eventoDestaque = widget.dadosExistentes!['destaque'] ?? false;
    }
  }

  Future<void> _selecionarDataEvento() async {
    final selecionada = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada ?? DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: Pallete.gradient2,
              onPrimary: Colors.white,
              surface: Pallete.backgroundColor,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: Pallete.backgroundColor,
          ),
          child: child!,
        );
      },
    );

    if (selecionada != null) {
      setState(() {
        _dataSelecionada = selecionada;
        _dataEventoController.text =
        "${selecionada.day.toString().padLeft(2, '0')}/"
            "${selecionada.month.toString().padLeft(2, '0')}/"
            "${selecionada.year}";
      });
    }
  }

  Future<void> _selecionarImagem() async {
    debugPrint('DEBUG: [selecionarImagem] Iniciando seleção de imagem...');
    final picker = ImagePicker();
    final imagemSelecionada =
    await picker.pickImage(source: ImageSource.gallery);

    if (imagemSelecionada != null) {
      debugPrint(
          'DEBUG: [selecionarImagem] Imagem selecionada: ${imagemSelecionada.path}');
      try {
        final bytes = await imagemSelecionada.readAsBytes();
        setState(() {
          if (kIsWeb) {
            _imagemBytesWeb = bytes;
            debugPrint(
                'DEBUG: [selecionarImagem] WEB - _imagemBytesWeb preenchido com ${bytes.length} bytes.');
          } else {
            _imagemEvento = File(imagemSelecionada.path);
            debugPrint(
                'DEBUG: [selecionarImagem] MOBILE/DESKTOP - _imagemEvento preenchido com o caminho: ${_imagemEvento?.path}');
          }
        });
        debugPrint(
            'DEBUG: [selecionarImagem] setState concluído. Variável da imagem atualizada.');
      } catch (e, stackTrace) {
        debugPrint(
            'ERRO: [selecionarImagem] Falha ao ler bytes da imagem ou ao atualizar o estado: $e');
        debugPrint('STACK: $stackTrace');
      }
    } else {
      debugPrint(
          'DEBUG: [selecionarImagem] Nenhuma imagem foi selecionada ou a seleção foi cancelada pelo usuário.');
    }
  }

  Future<void> _cadastrarEvento() async {
    if (!_formKey.currentState!.validate()) {
      debugPrint('Debug: Formulário inválido. Retornando.');
      return;
    }

    // ✅ Validação para garantir que uma data foi selecionada
    if (_dataSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Por favor, selecione a data do evento.")),
      );
      return;
    }

    setState(() => _isLoading = true);
    String? urlImagemEvento;

    try {
      debugPrint('Debug: Iniciando tentativa de cadastro de evento.');

      if ((kIsWeb && _imagemBytesWeb != null) ||
          (!kIsWeb && _imagemEvento != null)) {
        debugPrint('Debug: Imagem detectada para upload.');
        final fileName = DateTime.now().millisecondsSinceEpoch.toString();
        final ref = FirebaseStorage.instance
            .ref()
            .child('eventos_imagens/evento_$fileName.jpg');

        if (kIsWeb && _imagemBytesWeb != null) {
          debugPrint('Debug: Processando imagem para Web...');
          final original = img.decodeImage(_imagemBytesWeb!);
          if (original != null) {
            final reduzida = img.copyResize(original, width: 600);
            final compactada = img.encodeJpg(reduzida, quality: 75);
            debugPrint('Debug: Tentando upload de imagem compactada (Web)...');
            await ref
                .putData(Uint8List.fromList(compactada))
                .timeout(const Duration(seconds: 60));
            debugPrint('Debug: Upload de imagem Web concluído.');
          } else {
            debugPrint('Debug: Falha ao decodificar imagem para Web.');
          }
        } else if (_imagemEvento != null) {
          debugPrint('Debug: Tentando upload de imagem (Mobile/Desktop)...');
          await ref
              .putFile(_imagemEvento!)
              .timeout(const Duration(seconds: 60));
          debugPrint('Debug: Upload de imagem Mobile/Desktop concluído.');
        }

        urlImagemEvento = await ref.getDownloadURL();
        debugPrint('Debug: URL da imagem obtida: $urlImagemEvento');
      } else {
        debugPrint('Debug: Nenhuma nova imagem selecionada para upload.');
        urlImagemEvento = widget.dadosExistentes?['imagem'];
        debugPrint('Debug: Usando URL da imagem existente: $urlImagemEvento');
      }

      double precoNormal = 0.0;
      if (_precoNormalController.text.isNotEmpty) {
        try {
          precoNormal = _formatadorMoeda.parse(_precoNormalController.text).toDouble();
        } catch (e) {
          throw FormatException("O valor do preço normal é inválido: '${_precoNormalController.text}'");
        }
      }

      double precoVIP = 0.0;
      if (_precoVIPController.text.isNotEmpty) {
        try {
          precoVIP = _formatadorMoeda.parse(_precoVIPController.text).toDouble();
        } catch (e) {
          throw FormatException("O valor do preço VIP é inválido: '${_precoVIPController.text}'");
        }
      }

      final dados = {
        'titulo': _tituloController.text.trim(),
        'descricao': _descricaoController.text.trim(),
        'precoNormal': precoNormal,
        'precoVIP': precoVIP,
        'imagem': urlImagemEvento,
        'criadoEm': FieldValue.serverTimestamp(),
        // ✅ ALTERAÇÃO: Salva a data como um Timestamp
        'dataEvento': _dataSelecionada,
        'local': _localEventoController.text.trim(),
        'qtdNormal': int.tryParse(_quantidadeNormalController.text.trim()) ?? 0,
        'qtdVIP': int.tryParse(_quantidadeVIPController.text.trim()) ?? 0,
        'destaque': _eventoDestaque,
      };

      debugPrint('Debug: Dados do evento a serem salvos: $dados');

      if (widget.eventoId != null) {
        debugPrint('Debug: Atualizando evento no Firestore (ID: ${widget.eventoId})...');
        await FirebaseFirestore.instance
            .collection('eventos')
            .doc(widget.eventoId)
            .update(dados);
        debugPrint('Debug: Evento atualizado no Firestore.');
      } else {
        debugPrint('Debug: Adicionando novo evento no Firestore...');
        final eventoRef =
        await FirebaseFirestore.instance.collection('eventos').add(dados);
        debugPrint('Debug: Novo evento adicionado no Firestore.');

        await FirebaseFirestore.instance.collection('atividades').add({
          'mensagem': "Evento criado: ${dados['titulo']}",
          'usuario': FirebaseAuth.instance.currentUser?.email ?? 'Sistema',
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.eventoId != null
                ? "✅ Evento atualizado com sucesso!"
                : "✅ Evento cadastrado com sucesso!",
          ),
        ),
      );

      _formKey.currentState!.reset();
      _tituloController.clear();
      _descricaoController.clear();
      _precoNormalController.clear();
      _precoVIPController.clear();
      _dataEventoController.clear();
      _localEventoController.clear();
      _quantidadeNormalController.clear();
      _quantidadeVIPController.clear();

      setState(() {
        _imagemEvento = null;
        _imagemBytesWeb = null;
        _isLoading = false;
        _eventoDestaque = false;
      });

      if (widget.eventoId != null) {
        Navigator.pop(context);
      }
    } on FormatException catch (e) {
      setState(() => _isLoading = false);
      debugPrint('❌ Erro de formato: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "❌ Erro de formato: ${e.message}",
            style: const TextStyle(fontSize: 14),
          ),
        ),
      );
    } catch (e, stackTrace) {
      setState(() => _isLoading = false);
      debugPrint('❌ Erro GERAL ao cadastrar: $e');
      debugPrint('🧩 Tipo da exceção: ${e.runtimeType}');
      debugPrint('📍 Stack trace: $stackTrace');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "❌ Ocorreu um erro ao cadastrar o evento. Verifique os campos e tente novamente.",
            style: TextStyle(fontSize: 14),
          ),
        ),
      );
    }
  }

  Widget _campoTexto(
      String label,
      TextEditingController controller, {
        bool obrigatorio = false,
        TextInputType tipo = TextInputType.text,
        List<TextInputFormatter>? formatadores,
        TextCapitalization capitalizacao = TextCapitalization.none,
      }) {
    return TextFormField(
      controller: controller,
      keyboardType: tipo,
      inputFormatters: formatadores,
      textCapitalization: capitalizacao,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Pallete.borderColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      validator: obrigatorio
          ? (value) =>
      value == null || value.trim().isEmpty ? "Campo obrigatório" : null
          : null,
    );
  }

  Widget _blocoImagem(
      File? imagemMobile,
      Uint8List? imagemWeb,
      VoidCallback aoSelecionar,
      String label,
      String? imageUrl,
      ) {
    Widget imageWidget;
    if (kIsWeb && imagemWeb != null) {
      imageWidget = Image.memory(imagemWeb, fit: BoxFit.cover);
    } else if (imagemMobile != null) {
      imageWidget = Image.file(imagemMobile, fit: BoxFit.cover);
    } else if (imageUrl != null && imageUrl.isNotEmpty) {
      imageWidget = Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.broken_image, size: 40, color: Colors.white70),
                SizedBox(height: 8),
                Text("Falha ao carregar imagem",
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
              ],
            ),
          );
        },
      );
    } else {
      imageWidget = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.image, size: 40, color: Colors.white70),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 16)),
        ],
      );
    }

    return GestureDetector(
      onTap: () {
        debugPrint('DEBUG: [blocoImagem] GestureDetector detectou um toque! Chamando aoSelecionar()...');
        aoSelecionar();
      },
      child: Container(
        height: 150,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Pallete.borderColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white24),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: imageWidget,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: _isLoading,
      child: Scaffold(
        backgroundColor: Pallete.backgroundColor,
        appBar: AppBar(
          title: Text(
              widget.eventoId != null ? "Editar Evento" : "Cadastrar Evento"),
          backgroundColor: Pallete.gradient2,
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Imagem do Evento",
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                _blocoImagem(
                  _imagemEvento,
                  _imagemBytesWeb,
                  _selecionarImagem,
                  "Clique para selecionar a imagem do evento",
                  widget.dadosExistentes?['imagem'],
                ),
                const SizedBox(height: 20),
                _campoTexto("Título do Evento", _tituloController,
                    obrigatorio: true, capitalizacao: TextCapitalization.words),
                const SizedBox(height: 15),
                _campoTexto("Descrição", _descricaoController,
                    obrigatorio: true,
                    capitalizacao: TextCapitalization.sentences),
                const SizedBox(height: 15),
                _campoTexto("Preço Ingresso Normal", _precoNormalController,
                    tipo: TextInputType.number, formatadores: [moedaFormatter]),
                const SizedBox(height: 15),
                _campoTexto("Preço Ingresso VIP", _precoVIPController,
                    tipo: TextInputType.number, formatadores: [moedaFormatter]),
                const SizedBox(height: 15),
                _campoTexto("Local do Evento", _localEventoController,
                    obrigatorio: true, capitalizacao: TextCapitalization.words),
                const SizedBox(height: 15),
                GestureDetector(
                  onTap: _selecionarDataEvento,
                  child: AbsorbPointer(
                    child: _campoTexto("Data do Evento", _dataEventoController,
                        obrigatorio: true),
                  ),
                ),
                const SizedBox(height: 15),
                _campoTexto(
                    "Qtd Ingressos Normais", _quantidadeNormalController,
                    tipo: TextInputType.number,
                    formatadores: [
                      FilteringTextInputFormatter.digitsOnly
                    ]),
                const SizedBox(height: 15),
                _campoTexto("Qtd Ingressos VIP", _quantidadeVIPController,
                    tipo: TextInputType.number,
                    formatadores: [
                      FilteringTextInputFormatter.digitsOnly
                    ]),
                const SizedBox(height: 25),
                CheckboxListTile(
                  title: const Text("Destaque no carrossel",
                      style: TextStyle(color: Colors.white)),
                  value: _eventoDestaque,
                  onChanged: (val) => setState(() => _eventoDestaque = val!),
                  activeColor: Pallete.gradient2,
                  controlAffinity:
                  ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: _isLoading
                      ? const Center(
                      child: CircularProgressIndicator(color: Colors.white))
                      : ElevatedButton.icon(
                    onPressed: _cadastrarEvento,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      widget.eventoId != null
                          ? "Atualizar Evento"
                          : "Cadastrar Evento",
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Pallete.gradient2,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
