import 'dart:typed_data';

import 'package:commons/commons.dart';
import 'package:intl/intl.dart';

import '../../../../config/agenda_dispositivo.dart';
import '../../../../config/compartilhamento.dart';
import '../../../../config/seletor_arquivo.dart';
import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../comunidade_endereco/repository/comunidade_endereco_repository.dart';
import '../repository/comunidade_evento_repository.dart';

/// Opções do formulário do evento: os endereços da comunidade. Se não carregarem, a lista fica vazia (o campo some).
typedef EventoFormOpcoes = ({List<ComunidadeEnderecoModel> enderecos});

/// Data à mostra na lista e, nos eventos diários, as seguintes ([ComunidadeEventoUseCase.agrupar]).
typedef EventoGrupo = ({EventoOcorrenciaModel data, List<EventoOcorrenciaModel> demais});

/// Regras da agenda da comunidade:
/// - listagem da comunidade (separada em próximas e passadas, [separar]), próximas do usuário (card da Dashboard) e
///   resumo;
/// - gravação (inclusão com aviso opcional aos membros, alteração), cancelamento, exclusão e alteração de uma data,
///   com a validação de [validar] (as mesmas regras da API);
/// - presença (responder, presenças e check-in);
/// - no aparelho: fuso do evento, exportar para o calendário (`.ics`), lembrete local ([antecedenciaLembrete] antes)
///   e compartilhar;
/// - arquivos do evento (folhetos, imagem de divulgação): escolher no aparelho, conferir (imagem JPG, PNG ou WEBP ou
///   PDF, até 10 MB, pelo conteúdo, como a API) e enviar; definir a capa e excluir.
class ComunidadeEventoUseCase {
  ComunidadeEventoUseCase({
    required this.comunidadeEventoRepository,
    required this.agendaDispositivo,
    required this.compartilhamento,
    this.comunidadeEnderecoRepository,
    this.seletorArquivo,
    DateTime Function()? agora,
  }) : agora = agora ?? DateTime.now;

  final ComunidadeEventoRepository comunidadeEventoRepository;
  final AgendaDispositivo agendaDispositivo;
  final Compartilhamento compartilhamento;

  /// Endereços da comunidade (opções do formulário); nulo, a lista fica vazia.
  final ComunidadeEnderecoRepository? comunidadeEnderecoRepository;

  /// Escolha dos arquivos no aparelho; nulo, não há como adicionar arquivos.
  final SeletorArquivo? seletorArquivo;

  /// Tamanho máximo do nome do arquivo (como na API).
  static const arquivoNomeMax = 200;

  /// Tamanho máximo do texto opcional de uma imagem (como na API).
  static const imagemTextoMax = 300;

  /// Relógio (substituível nos testes).
  final DateTime Function() agora;

  /// Lembrete local: quanto tempo antes do início.
  static const antecedenciaLembrete = Duration(hours: 1);

  static final _dataHora = DateFormat('dd/MM/yyyy HH:mm');
  static final _hora = DateFormat('HH:mm');
  static final _dia = DateFormat('dd/MM/yyyy');

  // ---------------------------------------------------------------------------------------------------------------
  // API

  Future<Result<EventosComunidadeModel>> listar(int comuId) => comunidadeEventoRepository.listar(comuId);

  /// Próximas datas do usuário (até 30 dias), sem as canceladas.
  Future<Result<List<EventoOcorrenciaModel>>> proximos() => comunidadeEventoRepository.proximos();

  Future<Result<EventoResumoModel>> resumo(int comuId) => comunidadeEventoRepository.resumo(comuId);

  /// Grava o evento, se for válido ([validar]); senão `HandledException` com a chave do problema.
  Future<Result<ComunidadeEventoModel>> salvar(ComunidadeEventoModel evento, {bool avisar = false}) async {
    final erro = validar(evento);
    if (erro != null) return Result.error(HandledException(message: erro));
    return comunidadeEventoRepository.salvar(evento, avisar: avisar);
  }

  Future<Result<void>> excluir(int ceveId) => comunidadeEventoRepository.excluir(ceveId);

  /// Arquivos do evento, a capa primeiro.
  Future<Result<List<EventoArquivoModel>>> arquivos(int ceveId) => comunidadeEventoRepository.arquivos(ceveId);

  /// Escolhe no aparelho uma imagem ([imagem]) ou um PDF e envia ao evento; `Result.ok(null)` se a pessoa desistiu.
  /// Antes de enviar, confere o tamanho (`arquivoMuitoGrande`) e o tipo pelo conteúdo (`arquivoTipoInvalido`). Com
  /// [capa], a imagem vira a capa se o evento não tiver uma. [pedirTexto] (só imagens) recebe a imagem escolhida e
  /// devolve o texto opcional dela, ou nulo se a pessoa desistiu do envio.
  Future<Result<EventoArquivoModel?>> adicionarArquivo(
    int ceveId, {
    required bool imagem,
    bool capa = false,
    Future<String?> Function(Uint8List bytes)? pedirTexto,
  }) async {
    final escolhido = await seletorArquivo?.escolher(imagem: imagem);
    if (escolhido == null) return const Result.ok(null);
    if ((escolhido.tamanho ?? 0) > kEventoArquivoMaxBytes) {
      return Result.error(HandledException(message: 'arquivoMuitoGrande'));
    }
    final bytes = await escolhido.ler();
    final erro = validarArquivo(bytes, imagem: imagem);
    if (erro != null) return Result.error(HandledException(message: erro));
    String? texto;
    if (imagem && pedirTexto != null) {
      texto = (await pedirTexto(bytes))?.trim();
      if (texto == null) return const Result.ok(null);
    }
    final nome = escolhido.nome.trim();
    return comunidadeEventoRepository.enviarArquivo(
      ceveId,
      nome: nome.isEmpty ? 'arquivo' : String.fromCharCodes(nome.runes.take(arquivoNomeMax)),
      tipo: tipoArquivo(bytes)!,
      bytes: bytes,
      capa: capa && imagem,
      texto: (texto?.isEmpty ?? true) ? null : texto,
    );
  }

  /// Torna a imagem a capa do evento ([capa]) ou deixa de ser.
  Future<Result<void>> definirCapa(EventoArquivoModel arquivo, {required bool capa}) async {
    if (capa && !arquivo.imagem) return Result.error(HandledException(message: 'eventoCapaInvalida'));
    return comunidadeEventoRepository.definirCapa(arquivo.cearId, capa: capa);
  }

  /// Altera o texto da imagem; vazio remove.
  Future<Result<void>> alterarTexto(EventoArquivoModel arquivo, String texto) async {
    final novo = texto.trim();
    if (novo == (arquivo.texto ?? '')) return const Result.ok(null);
    return comunidadeEventoRepository.alterarTexto(arquivo.cearId, novo);
  }

  Future<Result<void>> excluirArquivo(EventoArquivoModel arquivo) =>
      comunidadeEventoRepository.excluirArquivo(arquivo.cearId);

  /// Problema do arquivo antes do envio (chave de tradução) ou nulo: vazio ou maior que 10 MB (`arquivoMuitoGrande`)
  /// e tipo fora da lista, ou PDF quando se pediu [imagem] (`arquivoTipoInvalido`).
  static String? validarArquivo(Uint8List bytes, {required bool imagem}) {
    if (bytes.isEmpty || bytes.length > kEventoArquivoMaxBytes) return 'arquivoMuitoGrande';
    final tipo = tipoArquivo(bytes);
    if (tipo == null || imagem != tipo.startsWith('image/')) return 'arquivoTipoInvalido';
    return null;
  }

  /// Tipo pelo conteúdo (primeiros bytes), como a API confere: JPEG, PNG, WEBP ou PDF; senão nulo.
  static String? tipoArquivo(Uint8List bytes) {
    bool comeca(List<int> assinatura, [int pos = 0]) =>
        bytes.length >= pos + assinatura.length &&
        [for (var i = 0; i < assinatura.length; i++) bytes[pos + i] == assinatura[i]].every((igual) => igual);
    if (comeca([0xff, 0xd8, 0xff])) return EventoArquivoTipo.jpeg;
    if (comeca([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return EventoArquivoTipo.png;
    if (comeca([0x52, 0x49, 0x46, 0x46]) && comeca([0x57, 0x45, 0x42, 0x50], 8)) return EventoArquivoTipo.webp;
    if (comeca([0x25, 0x50, 0x44, 0x46, 0x2d])) return EventoArquivoTipo.pdf;
    return null;
  }

  /// O evento com [quantidade] arquivos chegou ao [limite] do plano da comunidade (nulo = sem limite): não dá para
  /// adicionar outro.
  static bool arquivosNoLimite(int quantidade, int? limite) => limite != null && quantidade >= limite;

  /// Tamanho para mostrar (KB ou MB, com uma casa).
  static String tamanhoArquivo(int bytes) =>
      bytes >= 1024 * 1024 ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB' : '${(bytes / 1024).ceil()} KB';

  Future<Result<void>> cancelar(int ceveId, {required bool cancelado, bool avisar = false}) =>
      comunidadeEventoRepository.cancelar(ceveId, cancelado: cancelado, avisar: avisar);

  /// Cancela uma data.
  Future<Result<void>> cancelarData(EventoOcorrenciaModel data) =>
      comunidadeEventoRepository.alterarData(data.ceveId, data.ocorrencia, cancelada: true);

  /// Desfaz o cancelamento ou a remarcação de uma data.
  Future<Result<void>> restaurarData(EventoOcorrenciaModel data) =>
      comunidadeEventoRepository.alterarData(data.ceveId, data.ocorrencia, restaurar: true);

  /// Remarca uma data (o fim, se houver, depois do início e até 31 dias).
  Future<Result<void>> remarcarData(EventoOcorrenciaModel data, DateTime inicio, DateTime? fim) async {
    final erro = validarPeriodo(inicio, fim);
    if (erro != null) return Result.error(HandledException(message: erro));
    return comunidadeEventoRepository.alterarData(data.ceveId, data.ocorrencia, inicio: inicio, fim: fim);
  }

  /// Responde à data; devolve se o "vou" ficou na lista de espera.
  Future<Result<bool>> responder(EventoOcorrenciaModel data, String resposta) =>
      comunidadeEventoRepository.responder(data.ceveId, data.ocorrencia, resposta);

  Future<Result<List<EventoPresencaModel>>> presencas(EventoOcorrenciaModel data) =>
      comunidadeEventoRepository.presencas(data.ceveId, data.ocorrencia);

  Future<Result<void>> checkin(EventoOcorrenciaModel data, int usuaId, {required bool presente}) =>
      comunidadeEventoRepository.checkin(data.ceveId, data.ocorrencia, usuaId, presente: presente);

  /// Endereços da comunidade; se falhar, lista vazia.
  Future<EventoFormOpcoes> opcoesFormulario(int comuId) async {
    final result = await comunidadeEnderecoRepository?.enderecos(comuId);
    return (enderecos: result is Ok<List<ComunidadeEnderecoModel>> ? result.value : const <ComunidadeEnderecoModel>[]);
  }

  // ---------------------------------------------------------------------------------------------------------------
  // Regras

  /// Chave do problema do período, ou nula: o fim depois do início e até 31 dias.
  static String? validarPeriodo(DateTime inicio, DateTime? fim) {
    if (fim == null) return null;
    if (!fim.isAfter(inicio)) return 'eventoFimAntesInicio';
    if (fim.difference(inicio) > kEventoDuracaoMax) return 'eventoDuracaoMaxima';
    return null;
  }

  /// Chave do problema do evento, ou nula: título obrigatório, período ([validarPeriodo]), link `http(s)`, vagas a
  /// partir de 1, fim da recorrência não antes do início e, no evento diário com dias da semana escolhidos, ao menos um
  /// dia e o início num deles (a primeira data é a do início).
  static String? validar(ComunidadeEventoModel evento) {
    if (evento.titulo.trim().isEmpty) return 'eventoTituloObrigatorio';
    final periodo = validarPeriodo(evento.inicio, evento.fim);
    if (periodo != null) return periodo;
    final link = evento.link?.trim();
    if (link != null && link.isNotEmpty) {
      final uri = Uri.tryParse(link);
      if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
        return 'eventoLinkInvalido';
      }
    }
    if (evento.vagas != null && evento.vagas! < 1) return 'eventoVagasInvalidas';
    final fimRecorrencia = evento.recorrenciaFim;
    if (evento.recorrente && fimRecorrencia != null) {
      final dia = DateTime(evento.inicio.year, evento.inicio.month, evento.inicio.day);
      if (fimRecorrencia.isBefore(dia)) return 'eventoRecorrenciaFimInvalido';
    }
    final dias = evento.diasSemana;
    if (evento.recorrencia == EventoRecorrencia.diaria && dias != null) {
      if (dias.isEmpty) return 'eventoDiasObrigatorio';
      if (!dias.contains(evento.inicio.weekday)) return 'eventoInicioForaDosDias';
    }
    return null;
  }

  /// Separa as datas em próximas (não terminadas, da mais perto para a mais longe) e passadas (da mais recente para
  /// a mais antiga).
  ({List<EventoOcorrenciaModel> proximas, List<EventoOcorrenciaModel> passadas}) separar(
    List<EventoOcorrenciaModel> datas,
  ) {
    final agora = this.agora();
    final proximas = [
      for (final d in datas)
        if (!d.encerrada(agora)) d,
    ]..sort((a, b) => a.inicio.compareTo(b.inicio));
    final passadas = [
      for (final d in datas)
        if (d.encerrada(agora)) d,
    ]..sort((a, b) => b.inicio.compareTo(a.inicio));
    return (proximas: proximas, passadas: passadas);
  }

  /// Agrupa as próximas datas (já em ordem) para a lista: de um evento diário, só a próxima data fica à mostra, com
  /// as seguintes em `demais`; as dos outros eventos ficam uma a uma, com `demais` vazia.
  static List<EventoGrupo> agrupar(List<EventoOcorrenciaModel> proximas) {
    final grupos = <EventoGrupo>[];
    final diarios = <int, List<EventoOcorrenciaModel>>{};
    for (final data in proximas) {
      final demais = diarios[data.ceveId];
      if (demais != null) {
        demais.add(data);
        continue;
      }
      final grupo = (data: data, demais: <EventoOcorrenciaModel>[]);
      if (data.evento.recorrencia == EventoRecorrencia.diaria) diarios[data.ceveId] = grupo.demais;
      grupos.add(grupo);
    }
    return grupos;
  }

  /// O usuário ainda pode responder: a data não terminou e não está cancelada.
  bool podeResponder(EventoOcorrenciaModel data) => !data.cancelada && !data.encerrada(agora());

  /// Período da data para mostrar: `dd/MM/yyyy HH:mm`, com o fim (só a hora, se for no mesmo dia).
  static String periodo(EventoOcorrenciaModel data) {
    final inicio = _dataHora.format(data.inicio);
    final fim = data.fim;
    if (fim == null) return inicio;
    final mesmoDia = fim.year == data.inicio.year && fim.month == data.inicio.month && fim.day == data.inicio.day;
    return '$inicio – ${mesmoDia ? _hora.format(fim) : _dataHora.format(fim)}';
  }

  static String dataHora(DateTime quando) => _dataHora.format(quando);

  static String dia(DateTime quando) => _dia.format(quando);

  // ---------------------------------------------------------------------------------------------------------------
  // Aparelho

  /// Fuso do aparelho para o evento; sem ele, o padrão (o mesmo da API).
  Future<String> fusoLocal() async => (await agendaDispositivo.fusoLocal()) ?? kEventoFusoPadrao;

  /// Texto do calendário (iCalendar, RFC 5545) da data: horários em UTC, sem a recorrência (cada data é
  /// exportada sozinha, já com as remarcações).
  String ics(EventoOcorrenciaModel data) {
    String instante(DateTime d) {
      final u = d.toUtc();
      String dois(int n) => n.toString().padLeft(2, '0');
      return '${u.year.toString().padLeft(4, '0')}${dois(u.month)}${dois(u.day)}T'
          '${dois(u.hour)}${dois(u.minute)}${dois(u.second)}Z';
    }

    String escapar(String texto) => texto
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll('\r\n', r'\n')
        .replaceAll('\n', r'\n');

    final evento = data.evento;
    final descricao = [
      if (evento.descricao?.trim().isNotEmpty ?? false) evento.descricao!.trim(),
      if (evento.link?.trim().isNotEmpty ?? false) evento.link!.trim(),
      kAppAssinatura,
    ].join('\n\n');
    final linhas = [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//Revelata//Agenda da comunidade//PT',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
      'BEGIN:VEVENT',
      'UID:evento-${data.ceveId}-${instante(data.ocorrencia)}@revelata',
      'DTSTAMP:${instante(agora())}',
      'DTSTART:${instante(data.inicio)}',
      'DTEND:${instante(data.fim ?? data.inicio.add(const Duration(hours: 1)))}',
      'SUMMARY:${escapar(evento.titulo)}',
      'DESCRIPTION:${escapar(descricao)}',
      if (data.localTexto?.trim().isNotEmpty ?? false) 'LOCATION:${escapar(data.localTexto!.trim())}',
      if (evento.link?.trim().isNotEmpty ?? false) 'URL:${evento.link!.trim()}',
      if (data.cancelada) 'STATUS:CANCELLED',
      'END:VEVENT',
      'END:VCALENDAR',
    ];
    return '${linhas.join('\r\n')}\r\n';
  }

  /// Exporta a data para o calendário do aparelho.
  Future<Result<void>> adicionarAgenda(EventoOcorrenciaModel data) async {
    try {
      await agendaDispositivo.exportarIcs(
        ics(data),
        nomeArquivo: 'evento-${data.ceveId}.ics',
        assunto: data.evento.titulo,
      );
      return const Result.ok(null);
    } catch (e) {
      return Result.error(e is Exception ? e : Exception(e.toString()));
    }
  }

  /// Compartilha o [texto] da data (montado pela tela, com as traduções).
  Future<Result<void>> compartilhar(EventoOcorrenciaModel data, String texto) async {
    try {
      await compartilhamento.compartilhar(texto, assunto: data.evento.titulo);
      return const Result.ok(null);
    } catch (e) {
      return Result.error(e is Exception ? e : Exception(e.toString()));
    }
  }

  /// Id do lembrete local da data: estável (FNV-1a da chave), positivo de 31 bits e longe do id 1 (lembrete de
  /// leitura).
  static int idLembrete(EventoOcorrenciaModel data) {
    var hash = 0x811c9dc5;
    for (final unidade in data.chave.codeUnits) {
      hash ^= unidade;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return 1000 + (hash & 0x3fffffff);
  }

  /// Quando o lembrete da data dispara; nulo se já passou.
  DateTime? horarioLembrete(EventoOcorrenciaModel data) {
    final quando = data.inicio.subtract(antecedenciaLembrete);
    return quando.isAfter(agora()) ? quando : null;
  }

  /// Ids dos lembretes agendados no aparelho (vazio se não der para saber).
  Future<Set<int>> lembretes() async {
    try {
      return await agendaDispositivo.lembretes();
    } catch (_) {
      return const {};
    }
  }

  /// Agenda o lembrete da data ([antecedenciaLembrete] antes). `lembreteIndisponivel` se o horário já passou;
  /// `lembretePermissaoNegada` sem a permissão de notificações.
  Future<Result<void>> lembrar(EventoOcorrenciaModel data, {required String texto}) async {
    final quando = horarioLembrete(data);
    if (quando == null) return Result.error(HandledException(message: 'lembreteIndisponivel'));
    try {
      final ok = await agendaDispositivo.lembrar(
        id: idLembrete(data),
        quando: quando,
        titulo: data.evento.titulo,
        texto: texto,
      );
      return ok ? const Result.ok(null) : Result.error(HandledException(message: 'lembretePermissaoNegada'));
    } catch (e) {
      return Result.error(e is Exception ? e : Exception(e.toString()));
    }
  }

  /// Cancela o lembrete da data.
  Future<Result<void>> esquecer(EventoOcorrenciaModel data) async {
    try {
      await agendaDispositivo.esquecer(idLembrete(data));
      return const Result.ok(null);
    } catch (e) {
      return Result.error(e is Exception ? e : Exception(e.toString()));
    }
  }
}
