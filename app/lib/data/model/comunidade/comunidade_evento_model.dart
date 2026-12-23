import '../biblia/json_reader.dart';

/// Respostas de presença numa data do evento (`cepr_resposta`).
abstract final class EventoResposta {
  static const vou = 'vou';
  static const talvez = 'talvez';
  static const naoVou = 'naoVou';

  static const todas = [vou, talvez, naoVou];
}

/// Repetição do evento (`ceve_recorrencia`); nula = evento único.
abstract final class EventoRecorrencia {
  static const diaria = 'diaria';
  static const semanal = 'semanal';
  static const quinzenal = 'quinzenal';
  static const mensal = 'mensal';

  static const todas = [diaria, semanal, quinzenal, mensal];
}

/// Dias da semana de um evento diário, como em [DateTime.weekday] e na API: 1 = segunda a 7 = domingo.
const kEventoDiasSemana = [1, 2, 3, 4, 5, 6, 7];

/// Fuso padrão do evento, quando o do aparelho não é conhecido (o mesmo da API).
const kEventoFusoPadrao = 'America/Sao_Paulo';

/// Limites de texto do evento (os mesmos da API).
const kEventoTituloMax = 120;
const kEventoDescricaoMax = 2000;
const kEventoLocalMax = 256;
const kEventoLinkMax = 500;

/// Duração máxima de uma data do evento (a mesma da API).
const kEventoDuracaoMax = Duration(days: 31);

/// Tamanho máximo de um arquivo do evento (como na API). A quantidade por evento é o limite do plano da comunidade
/// ([EventosComunidadeModel.arquivosLimite]).
const kEventoArquivoMaxBytes = 10 * 1024 * 1024;

/// Tipos aceitos nos arquivos dos eventos: imagens JPG, PNG e WEBP e PDF.
abstract final class EventoArquivoTipo {
  static const jpeg = 'image/jpeg';
  static const png = 'image/png';
  static const webp = 'image/webp';
  static const pdf = 'application/pdf';
}

bool _booleano(Map<String, dynamic> json, String camel, String snake) =>
    JsonReader.booleanoOpcional(json, camel, snake) ?? false;

/// Data `AAAA-MM-DD` (fim da recorrência), sem hora nem fuso.
DateTime? _dia(Map<String, dynamic> json, String camel, String snake) {
  final texto = JsonReader.textoOpcional(json, camel, snake);
  if (texto == null || texto.length < 10) return null;
  final data = DateTime.tryParse(texto.substring(0, 10));
  return data == null ? null : DateTime(data.year, data.month, data.day);
}

/// Dias da semana (lista de inteiros); nula se ausente.
List<int>? _diasSemana(Map<String, dynamic> json) {
  final valor = json['ceveDiasSemana'] ?? json['ceve_dias_semana'];
  if (valor is! List) return null;
  final dias = [for (final d in valor) ?int.tryParse('$d')]..sort();
  return dias.isEmpty ? null : dias;
}

String _diaTexto(DateTime dia) =>
    '${dia.year.toString().padLeft(4, '0')}-${dia.month.toString().padLeft(2, '0')}-${dia.day.toString().padLeft(2, '0')}';

/// Instante em ISO 8601 (UTC), como a API grava e identifica as datas (`ocorrencia`).
String eventoInstante(DateTime data) => data.toUtc().toIso8601String();

/// Evento da agenda da comunidade (`biblia.comunidade_evento`): o que se cadastra. As datas ([inicio], [fim]) são
/// instantes (em hora local no app); [fuso] é o fuso IANA em que a recorrência é calculada.
class ComunidadeEventoModel {
  const ComunidadeEventoModel({
    this.ceveId,
    required this.comuId,
    required this.titulo,
    this.descricao,
    required this.inicio,
    this.fim,
    this.fuso = kEventoFusoPadrao,
    this.cendId,
    this.local,
    this.link,
    this.publico = false,
    this.cancelado = false,
    this.vagas,
    this.recorrencia,
    this.recorrenciaFim,
    this.diasSemana,
    this.livrId,
    this.capitulo,
    this.versiculoInicio,
    this.versiculoFim,
    this.leitId,
  });

  /// Nulo enquanto o evento não foi gravado.
  final int? ceveId;
  final int comuId;
  final String titulo;
  final String? descricao;
  final DateTime inicio;
  final DateTime? fim;
  final String fuso;

  /// Endereço da comunidade (`comunidade_endereco`); sem ele, [local] em texto livre.
  final int? cendId;
  final String? local;

  /// Link da reunião on-line ou da inscrição.
  final String? link;

  /// Público: qualquer usuário vê e responde; senão, só os membros.
  final bool publico;

  /// Cancelado por inteiro (todas as datas).
  final bool cancelado;

  /// Vagas (respostas "vou"); nulo = sem limite.
  final int? vagas;

  /// [EventoRecorrencia]; nula = evento único.
  final String? recorrencia;

  /// Último dia da recorrência; nulo = sem fim.
  final DateTime? recorrenciaFim;

  /// Dias em que o evento diário acontece ([kEventoDiasSemana]); nulo = todos.
  final List<int>? diasSemana;

  /// Trecho bíblico: livro e capítulo (os dois ou nenhum) e, opcionalmente, os versículos. Fora das telas por
  /// enquanto; lido e regravado na alteração para não se perder.
  final int? livrId;
  final int? capitulo;
  final int? versiculoInicio;
  final int? versiculoFim;

  /// Grupo de leitura ligado ao evento (fora das telas por enquanto, como o trecho).
  final int? leitId;

  bool get recorrente => recorrencia != null;

  factory ComunidadeEventoModel.fromJson(Map<String, dynamic> json) => ComunidadeEventoModel(
    ceveId: JsonReader.inteiroOpcional(json, 'ceveId', 'ceve_id'),
    comuId: JsonReader.inteiro(json, 'comuId', 'comu_id'),
    titulo: JsonReader.texto(json, 'ceveTitulo', 'ceve_titulo'),
    descricao: JsonReader.textoOpcional(json, 'ceveDescricao', 'ceve_descricao'),
    inicio: (JsonReader.data(json, 'ceveInicio', 'ceve_inicio') ?? (throw const FormatException('campoInvalido')))
        .toLocal(),
    fim: JsonReader.data(json, 'ceveFim', 'ceve_fim')?.toLocal(),
    fuso: JsonReader.textoOpcional(json, 'ceveFuso', 'ceve_fuso') ?? kEventoFusoPadrao,
    cendId: JsonReader.inteiroOpcional(json, 'cendId', 'cend_id'),
    local: JsonReader.textoOpcional(json, 'ceveLocal', 'ceve_local'),
    link: JsonReader.textoOpcional(json, 'ceveLink', 'ceve_link'),
    publico: _booleano(json, 'cevePublico', 'ceve_publico'),
    cancelado: _booleano(json, 'ceveCancelado', 'ceve_cancelado'),
    vagas: JsonReader.inteiroOpcional(json, 'ceveVagas', 'ceve_vagas'),
    recorrencia: JsonReader.textoOpcional(json, 'ceveRecorrencia', 'ceve_recorrencia'),
    recorrenciaFim: _dia(json, 'ceveRecorrenciaFim', 'ceve_recorrencia_fim'),
    diasSemana: _diasSemana(json),
    livrId: JsonReader.inteiroOpcional(json, 'livrId', 'livr_id'),
    capitulo: JsonReader.inteiroOpcional(json, 'ceveCapitulo', 'ceve_capitulo'),
    versiculoInicio: JsonReader.inteiroOpcional(json, 'ceveVersiculoInicio', 'ceve_versiculo_inicio'),
    versiculoFim: JsonReader.inteiroOpcional(json, 'ceveVersiculoFim', 'ceve_versiculo_fim'),
    leitId: JsonReader.inteiroOpcional(json, 'leitId', 'leit_id'),
  );

  /// Corpo de `POST`/`PUT /v1/comunidade-evento` (com [avisar], a API avisa os membros na inclusão).
  Map<String, dynamic> toJson({bool avisar = false}) => {
    'ceveId': ?ceveId,
    'comuId': comuId,
    'ceveTitulo': titulo,
    'ceveDescricao': descricao,
    'ceveInicio': eventoInstante(inicio),
    'ceveFim': fim == null ? null : eventoInstante(fim!),
    'ceveFuso': fuso,
    'cendId': cendId,
    'ceveLocal': cendId == null ? local : null,
    'ceveLink': link,
    'cevePublico': publico,
    'ceveVagas': vagas,
    'ceveRecorrencia': recorrencia,
    'ceveRecorrenciaFim': recorrencia == null || recorrenciaFim == null ? null : _diaTexto(recorrenciaFim!),
    'ceveDiasSemana': recorrencia == EventoRecorrencia.diaria ? diasSemana : null,
    'livrId': livrId,
    'ceveCapitulo': livrId == null ? null : capitulo,
    'ceveVersiculoInicio': livrId == null ? null : versiculoInicio,
    'ceveVersiculoFim': livrId == null || versiculoInicio == null ? null : versiculoFim,
    'leitId': leitId,
    if (avisar) 'avisar': true,
  };
}

/// Uma data (ocorrência) de um evento, como a listagem devolve (`GET /v1/comunidade-evento/:comuId` e
/// `/proximos`): o [evento], os nomes ligados a ele, o início e fim da data (já remarcados), as contagens de presença
/// e a resposta do usuário.
class EventoOcorrenciaModel {
  const EventoOcorrenciaModel({
    required this.evento,
    required this.ocorrencia,
    required this.inicio,
    this.fim,
    this.comuNome,
    this.enderecoTexto,
    this.cancelada = false,
    this.remarcada = false,
    this.vou = 0,
    this.talvez = 0,
    this.naoVou = 0,
    this.espera = 0,
    this.checkins = 0,
    this.minhaResposta,
    this.minhaEspera = false,
    this.meuCheckin,
    this.capaUrl,
    this.arquivos = 0,
  });

  final ComunidadeEventoModel evento;

  /// Início original da data: identifica a data na API (exceções e presença).
  final DateTime ocorrencia;

  /// Início e fim desta data (os remarcados, se houver).
  final DateTime inicio;
  final DateTime? fim;

  final String? comuNome;

  /// Endereço da comunidade escolhido (logradouro, número, bairro e cidade).
  final String? enderecoTexto;

  /// A data ou o evento inteiro está cancelado.
  final bool cancelada;
  final bool remarcada;

  /// "Vou" com vaga, "talvez", "não vou", na lista de espera e check-ins.
  final int vou;
  final int talvez;
  final int naoVou;
  final int espera;
  final int checkins;

  /// Resposta do usuário ([EventoResposta]); nula se não respondeu.
  final String? minhaResposta;

  /// O "vou" do usuário está na lista de espera.
  final bool minhaEspera;
  final DateTime? meuCheckin;

  /// URL assinada (temporária) da imagem de capa do evento; nula sem capa.
  final String? capaUrl;

  /// Quantos arquivos (folhetos, imagens) o evento tem.
  final int arquivos;

  int get ceveId => evento.ceveId ?? 0;

  /// Fim efetivo: o fim ou, sem ele, o início.
  DateTime get termino => fim ?? inicio;

  /// A data já terminou.
  bool encerrada(DateTime agora) => termino.isBefore(agora);

  /// Local para mostrar: o endereço da comunidade ou o texto livre.
  String? get localTexto => (enderecoTexto?.trim().isNotEmpty ?? false) ? enderecoTexto : evento.local;

  /// Vagas restantes; nulo sem limite.
  int? get vagasRestantes {
    final vagas = evento.vagas;
    if (vagas == null) return null;
    final restantes = vagas - vou;
    return restantes < 0 ? 0 : restantes;
  }

  /// Chave única da data (evento e início original).
  String get chave => '$ceveId@${eventoInstante(ocorrencia)}';

  factory EventoOcorrenciaModel.fromJson(Map<String, dynamic> json) => EventoOcorrenciaModel(
    evento: ComunidadeEventoModel.fromJson(json),
    ocorrencia: (JsonReader.data(json, 'ocorrencia', 'ocorrencia') ?? (throw const FormatException('campoInvalido')))
        .toLocal(),
    inicio: (JsonReader.data(json, 'inicio', 'inicio') ?? (throw const FormatException('campoInvalido'))).toLocal(),
    fim: JsonReader.data(json, 'fim', 'fim')?.toLocal(),
    comuNome: JsonReader.textoOpcional(json, 'comuNome', 'comu_nome'),
    enderecoTexto: JsonReader.textoOpcional(json, 'cendTexto', 'cend_texto'),
    cancelada: _booleano(json, 'cancelada', 'cancelada'),
    remarcada: _booleano(json, 'remarcada', 'remarcada'),
    vou: JsonReader.inteiroOpcional(json, 'vou', 'vou') ?? 0,
    talvez: JsonReader.inteiroOpcional(json, 'talvez', 'talvez') ?? 0,
    naoVou: JsonReader.inteiroOpcional(json, 'naoVou', 'nao_vou') ?? 0,
    espera: JsonReader.inteiroOpcional(json, 'espera', 'espera') ?? 0,
    checkins: JsonReader.inteiroOpcional(json, 'checkins', 'checkins') ?? 0,
    minhaResposta: JsonReader.textoOpcional(json, 'minhaResposta', 'minha_resposta'),
    minhaEspera: _booleano(json, 'minhaEspera', 'minha_espera'),
    meuCheckin: JsonReader.data(json, 'meuCheckin', 'meu_checkin')?.toLocal(),
    capaUrl: JsonReader.textoOpcional(json, 'capaUrl', 'capa_url'),
    arquivos: JsonReader.inteiroOpcional(json, 'arquivos', 'arquivos') ?? 0,
  );
}

/// Agenda de uma comunidade (`GET /v1/comunidade-evento/:comuId`): se o usuário [gerencia] (criador ou liderança),
/// se [participa] (membro), quantos arquivos cada evento pode ter no plano da comunidade ([arquivosLimite]) e as
/// datas.
class EventosComunidadeModel {
  const EventosComunidadeModel({
    required this.gerencia,
    required this.participa,
    this.arquivosLimite,
    required this.eventos,
  });

  final bool gerencia;
  final bool participa;

  /// Arquivos por evento no plano da comunidade (`arquivosEvento`): nulo = sem limite, 0 = indisponível no plano.
  final int? arquivosLimite;
  final List<EventoOcorrenciaModel> eventos;

  factory EventosComunidadeModel.fromJson(Map<String, dynamic> json) => EventosComunidadeModel(
    gerencia: json['gerencia'] == true,
    participa: json['participa'] == true,
    arquivosLimite: JsonReader.inteiroOpcional(json, 'arquivosLimite', 'arquivos_limite'),
    eventos: [
      for (final item in json['eventos'] as List? ?? const [])
        if (item is Map) EventoOcorrenciaModel.fromJson(Map<String, dynamic>.from(item)),
    ],
  );
}

/// Uma pessoa numa data do evento (`GET /v1/comunidade-evento/presenca/:ceveId`): membro ou quem respondeu, com a
/// resposta e o check-in.
class EventoPresencaModel {
  const EventoPresencaModel({
    required this.usuaId,
    this.nome,
    this.usuario,
    this.resposta,
    this.espera = false,
    this.checkin,
  });

  final int usuaId;
  final String? nome;
  final String? usuario;
  final String? resposta;
  final bool espera;
  final DateTime? checkin;

  bool get presente => checkin != null;

  /// Nome para mostrar: o nome, o usuário ou o id.
  String get exibicao => (nome?.trim().isNotEmpty ?? false) ? nome! : (usuario ?? '#$usuaId');

  EventoPresencaModel copyWith({DateTime? checkin, bool limparCheckin = false}) => EventoPresencaModel(
    usuaId: usuaId,
    nome: nome,
    usuario: usuario,
    resposta: resposta,
    espera: espera,
    checkin: limparCheckin ? null : (checkin ?? this.checkin),
  );

  factory EventoPresencaModel.fromJson(Map<String, dynamic> json) => EventoPresencaModel(
    usuaId: JsonReader.inteiro(json, 'usuaId', 'usua_id'),
    nome: JsonReader.textoOpcional(json, 'udetNome', 'udet_nome'),
    usuario: JsonReader.textoOpcional(json, 'udetUsuario', 'udet_usuario'),
    resposta: JsonReader.textoOpcional(json, 'ceprResposta', 'cepr_resposta'),
    espera: _booleano(json, 'ceprEspera', 'cepr_espera'),
    checkin: JsonReader.data(json, 'ceprCheckin', 'cepr_checkin')?.toLocal(),
  );
}

/// Resultado da agenda da comunidade (`GET /v1/comunidade-evento/:comuId/resumo`): datas realizadas, próximas (90
/// dias) e check-ins.
class EventoResumoModel {
  const EventoResumoModel({this.realizados = 0, this.proximos = 0, this.checkins = 0});

  final int realizados;
  final int proximos;
  final int checkins;

  factory EventoResumoModel.fromJson(Map<String, dynamic> json) => EventoResumoModel(
    realizados: JsonReader.inteiroOpcional(json, 'realizados', 'realizados') ?? 0,
    proximos: JsonReader.inteiroOpcional(json, 'proximos', 'proximos') ?? 0,
    checkins: JsonReader.inteiroOpcional(json, 'checkins', 'checkins') ?? 0,
  );
}

/// Arquivo de um evento (`GET /v1/comunidade-evento-arquivo/:ceveId`): folheto, roteiro ou imagem de divulgação, com
/// a URL assinada (temporária) para baixar.
class EventoArquivoModel {
  const EventoArquivoModel({
    required this.cearId,
    required this.ceveId,
    required this.nome,
    required this.tipo,
    this.tamanho = 0,
    this.capa = false,
    this.texto,
    this.url,
  });

  final int cearId;
  final int ceveId;
  final String nome;

  /// Tipo ([EventoArquivoTipo]).
  final String tipo;

  /// Tamanho em bytes.
  final int tamanho;

  /// É a imagem de capa do evento.
  final bool capa;

  /// Texto opcional da imagem (legenda); nulo sem texto.
  final String? texto;

  /// URL para baixar; nula se o armazenamento não respondeu.
  final String? url;

  bool get imagem => tipo.startsWith('image/');

  factory EventoArquivoModel.fromJson(Map<String, dynamic> json) => EventoArquivoModel(
    cearId: JsonReader.inteiro(json, 'cearId', 'cear_id'),
    ceveId: JsonReader.inteiro(json, 'ceveId', 'ceve_id'),
    nome: JsonReader.textoOpcional(json, 'cearNome', 'cear_nome') ?? '',
    tipo: JsonReader.textoOpcional(json, 'cearTipo', 'cear_tipo') ?? '',
    tamanho: JsonReader.inteiroOpcional(json, 'cearTamanho', 'cear_tamanho') ?? 0,
    capa: _booleano(json, 'cearCapa', 'cear_capa'),
    texto: switch (JsonReader.textoOpcional(json, 'cearTexto', 'cear_texto')?.trim()) {
      null || '' => null,
      final texto => texto,
    },
    url: JsonReader.textoOpcional(json, 'url', 'url'),
  );
}
