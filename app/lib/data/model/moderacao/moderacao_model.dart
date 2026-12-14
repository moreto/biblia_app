import '../biblia/json_reader.dart';

/// Tipo de conteúdo moderado (`modeTipo` da API); [valor] é o texto enviado e recebido.
enum ModeracaoTipo {
  mensagem('mensagem'),
  mensagemResposta('mensagemResposta'),
  comunidade('comunidade'),
  leitura('leitura'),
  leituraAgenda('leituraAgenda'),
  leituraAgendaAtividade('leituraAgendaAtividade'),
  indicacao('indicacao'),
  comentarioVersao('comentarioVersao'),
  usuario('usuario');

  const ModeracaoTipo(this.valor);
  final String valor;

  /// Chave de tradução do tipo (ex.: `moderacaoTipoMensagem`).
  String get chave => 'moderacaoTipo${valor[0].toUpperCase()}${valor.substring(1)}';

  static ModeracaoTipo? deValor(String? valor) => values.where((t) => t.valor == valor).firstOrNull;
}

/// Motivo de uma denúncia (`denuMotivo` da API).
enum DenunciaMotivo {
  ofensivo('ofensivo'),
  spam('spam'),
  golpe('golpe'),
  dadosPessoais('dadosPessoais'),
  outro('outro');

  const DenunciaMotivo(this.valor);
  final String valor;

  /// Chave de tradução do motivo (ex.: `denunciaMotivoOfensivo`).
  String get chave => 'denunciaMotivo${valor[0].toUpperCase()}${valor.substring(1)}';

  static DenunciaMotivo? deValor(String? valor) => values.where((m) => m.valor == valor).firstOrNull;
}

/// Situação de um item da fila (`modeStatus` da API).
enum ModeracaoStatus {
  pendente('pendente'),
  mantido('mantido'),
  oculto('oculto');

  const ModeracaoStatus(this.valor);
  final String valor;

  /// Chave de tradução da situação (ex.: `moderacaoStatusPendente`).
  String get chave => 'moderacaoStatus${valor[0].toUpperCase()}${valor.substring(1)}';

  static ModeracaoStatus? deValor(String? valor) => values.where((s) => s.valor == valor).firstOrNull;
}

/// Corpo de `POST /v1/denuncia`.
class DenunciaBodyModel {
  const DenunciaBodyModel({required this.tipo, required this.refId, required this.motivo, this.detalhe});

  final ModeracaoTipo tipo;
  final int refId;
  final DenunciaMotivo motivo;
  final String? detalhe;

  Map<String, dynamic> toJson() => {
    'modeTipo': tipo.valor,
    'modeRefId': refId,
    'denuMotivo': motivo.valor,
    if (detalhe != null) 'denuDetalhe': detalhe,
  };
}

/// Item da fila de moderação (`GET /v1/moderacao`).
class ModeracaoItemModel {
  const ModeracaoItemModel({
    required this.modeId,
    required this.modeTipo,
    required this.modeRefId,
    this.usuaId,
    this.autorNome,
    this.autorUsuario,
    required this.modeOrigem,
    required this.modeStatus,
    required this.modeTexto,
    this.modeMotivo,
    this.modeDenuncias = 0,
    this.denunciaMotivos = const [],
    this.modeObservacao,
    this.modeDecididoEm,
    this.createdAt,
  });

  final int modeId;

  /// Tipo do conteúdo; nulo se a API devolver um tipo que o app ainda não conhece.
  final ModeracaoTipo? modeTipo;
  final int modeRefId;
  final int? usuaId;
  final String? autorNome;
  final String? autorUsuario;

  /// `filtro` (entrou pelo filtro de termos) ou `denuncia`.
  final String modeOrigem;
  final ModeracaoStatus modeStatus;

  /// Texto do conteúdo quando entrou na fila.
  final String modeTexto;

  /// Termos encontrados pelo filtro.
  final String? modeMotivo;
  final int modeDenuncias;
  final List<DenunciaMotivo> denunciaMotivos;
  final String? modeObservacao;
  final DateTime? modeDecididoEm;
  final DateTime? createdAt;

  bool get pendente => modeStatus == ModeracaoStatus.pendente;
  bool get doFiltro => modeOrigem == 'filtro';

  factory ModeracaoItemModel.fromJson(Map<String, dynamic> json) {
    final status = ModeracaoStatus.deValor(JsonReader.texto(json, 'modeStatus', 'mode_status'));
    if (status == null) throw const FormatException('campoInvalido', 'modeStatus');
    final motivos = json['denunciaMotivos'] ?? json['denuncia_motivos'];
    if (motivos != null && motivos is! List) throw const FormatException('campoInvalido', 'denunciaMotivos');

    return ModeracaoItemModel(
      modeId: JsonReader.inteiro(json, 'modeId', 'mode_id'),
      modeTipo: ModeracaoTipo.deValor(JsonReader.textoOpcional(json, 'modeTipo', 'mode_tipo')),
      modeRefId: JsonReader.inteiro(json, 'modeRefId', 'mode_ref_id'),
      usuaId: JsonReader.inteiroOpcional(json, 'usuaId', 'usua_id'),
      autorNome: JsonReader.textoOpcional(json, 'autorNome', 'autor_nome'),
      autorUsuario: JsonReader.textoOpcional(json, 'autorUsuario', 'autor_usuario'),
      modeOrigem: JsonReader.texto(json, 'modeOrigem', 'mode_origem'),
      modeStatus: status,
      modeTexto: JsonReader.texto(json, 'modeTexto', 'mode_texto'),
      modeMotivo: JsonReader.textoOpcional(json, 'modeMotivo', 'mode_motivo'),
      modeDenuncias: JsonReader.inteiroOpcional(json, 'modeDenuncias', 'mode_denuncias') ?? 0,
      denunciaMotivos: [
        for (final motivo in (motivos as List?) ?? const []) ?DenunciaMotivo.deValor(motivo?.toString()),
      ],
      modeObservacao: JsonReader.textoOpcional(json, 'modeObservacao', 'mode_observacao'),
      modeDecididoEm: JsonReader.data(json, 'modeDecididoEm', 'mode_decidido_em')?.toLocal(),
      createdAt: JsonReader.data(json, 'createdAt', 'created_at')?.toLocal(),
    );
  }
}

/// Corpo de `PUT /v1/moderacao`: decisão sobre um item pendente.
class ModeracaoDecisaoBodyModel {
  const ModeracaoDecisaoBodyModel({required this.modeId, required this.ocultar, this.observacao});

  final int modeId;

  /// `true` esconde o conteúdo (`oculto`); `false` o mantém (`mantido`).
  final bool ocultar;
  final String? observacao;

  Map<String, dynamic> toJson() => {
    'modeId': modeId,
    'modeStatus': ocultar ? ModeracaoStatus.oculto.valor : ModeracaoStatus.mantido.valor,
    if (observacao != null) 'modeObservacao': observacao,
  };
}
