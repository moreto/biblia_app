import 'dart:typed_data';

import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../use_case/comunidade_evento_usecase.dart';

/// Gravação do evento: o evento e se avisa os membros (só na inclusão).
typedef EventoGravacao = ({ComunidadeEventoModel evento, bool avisar});

/// Cancelamento ou reativação do evento inteiro.
typedef EventoCancelamento = ({int ceveId, bool cancelado, bool avisar});

/// Remarcação de uma data.
typedef EventoRemarcacao = ({EventoOcorrenciaModel data, DateTime inicio, DateTime? fim});

/// Resposta de presença numa data.
typedef EventoRespostaPedido = ({EventoOcorrenciaModel data, String resposta});

/// Lembrete local de uma data: ligar ou desligar, com o texto da notificação.
typedef EventoLembretePedido = ({EventoOcorrenciaModel data, bool ligar, String texto});

/// Arquivo a adicionar ao evento: uma imagem ([imagem]) ou um PDF, escolhido no aparelho. Nas imagens, [pedirTexto]
/// pergunta o texto opcional antes do envio (nulo: a pessoa desistiu).
typedef EventoArquivoPedido = ({int ceveId, bool imagem, Future<String?> Function(Uint8List bytes)? pedirTexto});

/// Novo texto (legenda) de uma imagem do evento; vazio remove.
typedef EventoTextoPedido = ({EventoArquivoModel arquivo, String texto});

/// Capa do evento: tornar o arquivo a capa ou deixar de ser.
typedef EventoCapaPedido = ({EventoArquivoModel arquivo, bool capa});

/// Estado da tela de eventos de uma comunidade ([comuId]).
///
/// - Ao criar, [carregarCommand] carrega as datas (30 dias atrás a 90 à frente), o resumo (só para membros) e os
///   lembretes agendados no aparelho; também atualiza. [dados] é nulo até o primeiro carregamento dar certo; depois,
///   um erro mantém a lista.
/// - Toda alteração que dá certo recarrega a lista ([salvarCommand], [excluirCommand], [cancelarCommand],
///   [cancelarDataCommand], [restaurarDataCommand], [remarcarDataCommand], [responderCommand]).
/// - [presencasCommand] carrega as pessoas de uma data ([presencas]); [checkinCommand] marca a presença e atualiza
///   a pessoa na lista.
/// - [lembreteCommand] liga ou desliga o lembrete local ([temLembrete]).
/// - Arquivos do evento aberto no detalhe: [arquivosCommand] carrega ([arquivosDe]); [adicionarArquivoCommand]
///   (escolhe e envia; `Ok(null)` se a pessoa desistiu), [capaCommand], [textoCommand] e [excluirArquivoCommand] recarregam os
///   arquivos e a lista (capa e quantidade no card).
class ComunidadeEventoViewmodel extends ChangeNotifier {
  ComunidadeEventoViewmodel({required this.comunidadeEventoUseCase, required this.comuId, this.comuNome}) {
    carregarCommand.execute();
  }

  final ComunidadeEventoUseCase comunidadeEventoUseCase;
  final int comuId;

  /// Nome da comunidade (título da tela); sem ele, o da primeira data carregada.
  final String? comuNome;

  late final carregarCommand = Command0<void>(_carregar);
  late final salvarCommand = Command1<ComunidadeEventoModel, EventoGravacao>(_salvar);
  late final excluirCommand = Command1<void, int>(_recarregarDepois((id) => comunidadeEventoUseCase.excluir(id)));
  late final cancelarCommand = Command1<void, EventoCancelamento>(
    _recarregarDepois((c) => comunidadeEventoUseCase.cancelar(c.ceveId, cancelado: c.cancelado, avisar: c.avisar)),
  );
  late final cancelarDataCommand = Command1<void, EventoOcorrenciaModel>(
    _recarregarDepois(comunidadeEventoUseCase.cancelarData),
  );
  late final restaurarDataCommand = Command1<void, EventoOcorrenciaModel>(
    _recarregarDepois(comunidadeEventoUseCase.restaurarData),
  );
  late final remarcarDataCommand = Command1<void, EventoRemarcacao>(
    _recarregarDepois((r) => comunidadeEventoUseCase.remarcarData(r.data, r.inicio, r.fim)),
  );
  late final responderCommand = Command1<bool, EventoRespostaPedido>(_responder);
  late final presencasCommand = Command1<List<EventoPresencaModel>, EventoOcorrenciaModel>(_carregarPresencas);
  late final checkinCommand = Command1<void, ({int usuaId, bool presente})>(_checkin);
  late final lembreteCommand = Command1<bool, EventoLembretePedido>(_lembrete);
  late final opcoesCommand = Command0<EventoFormOpcoes>(_opcoes);
  late final arquivosCommand = Command1<List<EventoArquivoModel>, int>(_carregarArquivos);
  late final adicionarArquivoCommand = Command1<EventoArquivoModel?, EventoArquivoPedido>(_adicionarArquivo);
  late final capaCommand = Command1<void, EventoCapaPedido>(
    _arquivoDepois((p) => comunidadeEventoUseCase.definirCapa(p.arquivo, capa: p.capa), (p) => p.arquivo.ceveId),
  );
  late final textoCommand = Command1<void, EventoTextoPedido>(
    _arquivoDepois((p) => comunidadeEventoUseCase.alterarTexto(p.arquivo, p.texto), (p) => p.arquivo.ceveId),
  );
  late final excluirArquivoCommand = Command1<void, EventoArquivoModel>(
    _arquivoDepois(comunidadeEventoUseCase.excluirArquivo, (a) => a.ceveId),
  );

  /// Comandos que alteram os arquivos (a tela mostra o sucesso e o erro de cada um).
  List<Command> get alteracoesArquivos => [adicionarArquivoCommand, capaCommand, textoCommand, excluirArquivoCommand];

  /// Algum comando de arquivo em andamento.
  bool get gravandoArquivo => alteracoesArquivos.any((c) => c.running);

  /// Todos os comandos que alteram a agenda (a tela mostra o sucesso e o erro de cada um).
  List<Command> get alteracoes => [
    salvarCommand,
    excluirCommand,
    cancelarCommand,
    cancelarDataCommand,
    restaurarDataCommand,
    remarcarDataCommand,
  ];

  EventosComunidadeModel? _dados;
  EventosComunidadeModel? get dados => _dados;

  EventoResumoModel? _resumo;
  EventoResumoModel? get resumo => _resumo;

  Set<int> _lembretes = const {};

  EventoOcorrenciaModel? _presencasDe;
  List<EventoPresencaModel>? _presencas;

  /// Pessoas da data aberta no check-in; nula antes de carregar.
  List<EventoPresencaModel>? get presencas => _presencas;

  EventoFormOpcoes? _opcoesFormulario;

  int? _arquivosEvento;
  List<EventoArquivoModel>? _arquivos;

  /// Arquivos do evento [ceveId], se forem os carregados por último; nulo antes de carregar.
  List<EventoArquivoModel>? arquivosDe(int ceveId) => _arquivosEvento == ceveId ? _arquivos : null;

  /// A tela pode adicionar arquivos (há seletor no aparelho).
  bool get podeAdicionarArquivo => comunidadeEventoUseCase.seletorArquivo != null;

  /// Arquivos por evento no plano da comunidade: nulo = sem limite, 0 = indisponível.
  int? get arquivosLimite => _dados?.arquivosLimite;

  /// O evento com [quantidade] arquivos chegou ao limite do plano.
  bool arquivosNoLimite(int quantidade) => ComunidadeEventoUseCase.arquivosNoLimite(quantidade, arquivosLimite);

  /// Opções do formulário, carregadas uma vez ([opcoesCommand]).
  EventoFormOpcoes? get opcoesFormulario => _opcoesFormulario;

  bool get gerencia => _dados?.gerencia ?? false;
  bool get participa => _dados?.participa ?? false;

  /// Algum comando de alteração em andamento.
  bool get gravando => alteracoes.any((c) => c.running) || responderCommand.running;

  String? get titulo => comuNome ?? _dados?.eventos.firstOrNull?.comuNome;

  ({List<EventoOcorrenciaModel> proximas, List<EventoOcorrenciaModel> passadas}) get separadas =>
      comunidadeEventoUseCase.separar(_dados?.eventos ?? const []);

  /// A data atual (depois de recarregar) com a mesma chave de [data]; a própria [data] se sumiu.
  EventoOcorrenciaModel atual(EventoOcorrenciaModel data) =>
      _dados?.eventos.where((d) => d.chave == data.chave).firstOrNull ?? data;

  bool temLembrete(EventoOcorrenciaModel data) => _lembretes.contains(ComunidadeEventoUseCase.idLembrete(data));

  bool podeResponder(EventoOcorrenciaModel data) => comunidadeEventoUseCase.podeResponder(data);

  bool podeLembrar(EventoOcorrenciaModel data) =>
      !data.cancelada && comunidadeEventoUseCase.horarioLembrete(data) != null;

  /// Recarrega, salvo se já houver um carregamento em andamento.
  void atualizar() {
    if (!carregarCommand.running) carregarCommand.execute();
  }

  Future<String> fusoLocal() => comunidadeEventoUseCase.fusoLocal();

  Future<Result<void>> adicionarAgenda(EventoOcorrenciaModel data) => comunidadeEventoUseCase.adicionarAgenda(data);

  Future<Result<void>> compartilhar(EventoOcorrenciaModel data, String texto) =>
      comunidadeEventoUseCase.compartilhar(data, texto);

  Future<Result<void>> _carregar() async {
    notifyListeners();
    final result = await comunidadeEventoUseCase.listar(comuId);
    switch (result) {
      case Ok(:final value):
        _dados = value;
        final resumo = value.participa ? await comunidadeEventoUseCase.resumo(comuId) : null;
        if (resumo case Ok(value: final r)) _resumo = r;
        _lembretes = await comunidadeEventoUseCase.lembretes();
      case Error(:final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    notifyListeners();
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(:final error) => Result.error(error),
    };
  }

  /// A ação e, se deu certo, o recarregamento da lista.
  CommandAction1<void, A> _recarregarDepois<A>(Future<Result<void>> Function(A) acao) => (argumento) async {
    notifyListeners();
    final result = await acao(argumento);
    if (result is Ok) await _carregar();
    notifyListeners();
    return result;
  };

  Future<Result<ComunidadeEventoModel>> _salvar(EventoGravacao gravacao) async {
    notifyListeners();
    final result = await comunidadeEventoUseCase.salvar(gravacao.evento, avisar: gravacao.avisar);
    if (result is Ok) await _carregar();
    notifyListeners();
    return result;
  }

  Future<Result<bool>> _responder(EventoRespostaPedido pedido) async {
    notifyListeners();
    final result = await comunidadeEventoUseCase.responder(pedido.data, pedido.resposta);
    if (result is Ok) await _carregar();
    notifyListeners();
    return result;
  }

  Future<Result<List<EventoPresencaModel>>> _carregarPresencas(EventoOcorrenciaModel data) async {
    _presencasDe = data;
    _presencas = null;
    notifyListeners();
    final result = await comunidadeEventoUseCase.presencas(data);
    if (result case Ok(:final value) when _presencasDe?.chave == data.chave) _presencas = value;
    notifyListeners();
    return result;
  }

  Future<Result<void>> _checkin(({int usuaId, bool presente}) pedido) async {
    final data = _presencasDe;
    if (data == null) return Result.error(HandledException(message: kDefaultAppError));
    final result = await comunidadeEventoUseCase.checkin(data, pedido.usuaId, presente: pedido.presente);
    if (result is Ok) {
      _presencas = [
        for (final p in _presencas ?? const <EventoPresencaModel>[])
          p.usuaId == pedido.usuaId
              ? p.copyWith(checkin: pedido.presente ? DateTime.now() : null, limparCheckin: !pedido.presente)
              : p,
      ];
    }
    notifyListeners();
    return result;
  }

  Future<Result<bool>> _lembrete(EventoLembretePedido pedido) async {
    final result = pedido.ligar
        ? await comunidadeEventoUseCase.lembrar(pedido.data, texto: pedido.texto)
        : await comunidadeEventoUseCase.esquecer(pedido.data);
    if (result is Ok) {
      final id = ComunidadeEventoUseCase.idLembrete(pedido.data);
      _lembretes = pedido.ligar ? {..._lembretes, id} : {..._lembretes.where((l) => l != id)};
    }
    notifyListeners();
    return switch (result) {
      Ok() => Result.ok(pedido.ligar),
      Error(:final error) => Result.error(error),
    };
  }

  Future<Result<List<EventoArquivoModel>>> _carregarArquivos(int ceveId) async {
    if (_arquivosEvento != ceveId) {
      _arquivosEvento = ceveId;
      _arquivos = null;
    }
    notifyListeners();
    final result = await comunidadeEventoUseCase.arquivos(ceveId);
    if (result case Ok(:final value) when _arquivosEvento == ceveId) _arquivos = value;
    notifyListeners();
    return result;
  }

  Future<Result<EventoArquivoModel?>> _adicionarArquivo(EventoArquivoPedido pedido) async {
    notifyListeners();
    // a primeira imagem vira a capa (a API só marca se o evento ainda não tiver uma)
    final result = await comunidadeEventoUseCase.adicionarArquivo(
      pedido.ceveId,
      imagem: pedido.imagem,
      capa: pedido.imagem,
      pedirTexto: pedido.pedirTexto,
    );
    if (result case Ok(value: _?)) await _recarregarArquivos(pedido.ceveId);
    notifyListeners();
    return result;
  }

  /// A ação de arquivo e, se deu certo, o recarregamento dos arquivos do evento e da lista.
  CommandAction1<void, A> _arquivoDepois<A>(Future<Result<void>> Function(A) acao, int Function(A) evento) =>
      (argumento) async {
        notifyListeners();
        final result = await acao(argumento);
        if (result is Ok) await _recarregarArquivos(evento(argumento));
        notifyListeners();
        return result;
      };

  Future<void> _recarregarArquivos(int ceveId) async {
    final arquivos = await comunidadeEventoUseCase.arquivos(ceveId);
    if (arquivos case Ok(:final value) when _arquivosEvento == ceveId) _arquivos = value;
    await _carregar();
  }

  Future<Result<EventoFormOpcoes>> _opcoes() async {
    final opcoes = _opcoesFormulario ?? await comunidadeEventoUseCase.opcoesFormulario(comuId);
    _opcoesFormulario = opcoes;
    return Result.ok(opcoes);
  }

  @override
  void dispose() {
    for (final command in [
      carregarCommand,
      ...alteracoes,
      responderCommand,
      presencasCommand,
      checkinCommand,
      lembreteCommand,
      opcoesCommand,
      arquivosCommand,
      ...alteracoesArquivos,
    ]) {
      command.dispose();
    }
    super.dispose();
  }
}
