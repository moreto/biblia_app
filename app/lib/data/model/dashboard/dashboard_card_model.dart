/// Um card da Dashboard e se o usuário quer vê-lo (`/v1/usuario-configuracao/dashboard`). A posição é a da lista.
class DashboardCardModel {
  const DashboardCardModel({required this.codigo, this.visivel = true});

  /// Código do card (`DashboardCards.codigos`).
  final String codigo;
  final bool visivel;

  DashboardCardModel comVisivel(bool valor) => DashboardCardModel(codigo: codigo, visivel: valor);

  /// Item do `GET`: `{ dcarCodigo, ucdbVisivel, ucdbOrdem }` (já vem na ordem do usuário; sem escolha, visível).
  factory DashboardCardModel.fromJson(Map<String, dynamic> json) => DashboardCardModel(
    codigo: (json['dcarCodigo'] ?? json['dcar_codigo']) as String? ?? '',
    visivel: (json['ucdbVisivel'] ?? json['ucdb_visivel']) as bool? ?? true,
  );

  /// Corpo do `PUT`: a lista inteira, na ordem escolhida.
  static Map<String, dynamic> corpo(List<DashboardCardModel> cards) => {
    'cards': [
      for (final c in cards) {'dcarCodigo': c.codigo, 'ucdbVisivel': c.visivel},
    ],
  };

  @override
  bool operator ==(Object other) => other is DashboardCardModel && other.codigo == codigo && other.visivel == visivel;

  @override
  int get hashCode => Object.hash(codigo, visivel);

  @override
  String toString() => '$codigo${visivel ? '' : ' (oculto)'}';
}
