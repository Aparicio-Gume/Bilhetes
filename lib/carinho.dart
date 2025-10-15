class ItemCarrinho {
  final String titulo;
  final String imagemUrl;
  final String tipo;
  final int quantidade;
  final double precoUnitario;
  final int subtotal;

  ItemCarrinho({
    required this.titulo,
    required this.imagemUrl,
    required this.tipo,
    required this.quantidade,
    required this.precoUnitario,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'imagemUrl': imagemUrl,
      'tipo': tipo,
      'quantidade': quantidade,
      'precoUnitario': precoUnitario,
      'subtotal': subtotal,
    };
  }
}