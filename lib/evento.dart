import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class Evento {
  final String id;
  final String titulo;
  final String descricao;
  final String imagem;
  final String data;
  final String local; // Adicionado para incluir o local do evento
  final double precoNormal;
  final double precoVIP;
  final int qtdNormal;
  final int qtdVIP;

  Evento({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.imagem,
    required this.data,
    required this.local,
    required this.precoNormal,
    required this.precoVIP,
    required this.qtdNormal,
    required this.qtdVIP,
  });

  factory Evento.fromFirestore(DocumentSnapshot<Object?> doc) {
    final data = doc.data()! as Map<String, dynamic>;

    DateTime? eventDateTime;
    final dynamic rawDate = data['dataEvento'];

    if (rawDate is Timestamp) {
      eventDateTime = rawDate.toDate();
    } else if (rawDate is String) {
      eventDateTime = DateTime.tryParse(rawDate);
    }

    final String dataFormatada = eventDateTime != null
        ? DateFormat('dd MMMM yyyy', 'pt_BR').format(eventDateTime)
        : 'Data não disponível';

    final String localEvento = data['local'] ?? 'Local não disponível';

    return Evento(
      id: doc.id,
      titulo: data['titulo'] ?? 'Título indisponível',
      descricao: data['descricao'] ?? 'Descrição indisponível',
      imagem: data['imagem'] ?? 'assets/placeholder.png',
      data: dataFormatada,
      local: localEvento,
      precoNormal: (data['precoNormal'] as num?)?.toDouble() ?? 0.0,
      precoVIP: (data['precoVIP'] as num?)?.toDouble() ?? 0.0,
      qtdNormal: (data['qtdNormal'] as num?)?.toInt() ?? 0,
      qtdVIP: (data['qtdVIP'] as num?)?.toInt() ?? 0,
    );
  }

  // Novo método para verificar se o evento já é um favorito.
  Future<bool> isFavorito() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final favoritosRef = FirebaseFirestore.instance
          .collection('clientes')
          .doc(user.uid)
          .collection('favoritos')
          .doc(id);
      final doc = await favoritosRef.get();
      return doc.exists;
    }
    return false;
  }

  // Método para adicionar ou remover o evento dos favoritos no Firestore.
  // Agora retorna um booleano para indicar o novo estado.
  Future<bool> toggleFavorito() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final favoritosRef = FirebaseFirestore.instance
          .collection('clientes')
          .doc(user.uid)
          .collection('favoritos')
          .doc(id);

      final isCurrentlyFavorite = await favoritosRef.get().then((doc) => doc.exists);

      if (isCurrentlyFavorite) {
        await favoritosRef.delete();
        return false; // Retorna false porque o evento foi removido.
      } else {
        await favoritosRef.set({'adicionadoEm': FieldValue.serverTimestamp()});
        return true; // Retorna true porque o evento foi adicionado.
      }
    }
    return false;
  }
}
