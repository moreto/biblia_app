import 'package:app/config/agenda_dispositivo.dart';
import 'package:app/config/compartilhamento.dart';
import 'package:app/config/seletor_arquivo.dart';
import 'package:app/data/model/comunidade/comunidade_evento_model.dart';
import 'package:app/data/model/plano/plano_model.dart';
import 'package:app/features/comunidade/comunidade_evento/repository/comunidade_evento_repository.dart';
import 'package:app/features/comunidade/comunidade_evento/ui/comunidade_evento_view.dart';
import 'package:app/features/comunidade/comunidade_evento/ui/comunidade_evento_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_evento/ui/widgets/evento_card.dart';
import 'package:app/features/comunidade/comunidade_evento/ui/widgets/evento_form_dialog.dart';
import 'package:app/features/comunidade/comunidade_evento/use_case/comunidade_evento_usecase.dart';
import 'package:app/features/dashboard/widgets/eventos/ui/proximos_eventos_view.dart';
import 'package:app/features/dashboard/widgets/eventos/ui/proximos_eventos_viewmodel.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show FotoView;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

/// "Agora" dos testes: 17/12/2026 10:00 (hora local).
final _agora = DateTime(2026, 12, 17, 10);

Map<String, dynamic> _json({
  int ceveId = 1,
  String titulo = 'Culto de jovens',
  DateTime? inicio,
  DateTime? fim,
  bool cancelada = false,
  bool remarcada = false,
  String? recorrencia,
  int? vagas,
  int vou = 0,
  String? minhaResposta,
  bool minhaEspera = false,
  int? livrId,
  int? capitulo,
  int? versiculoInicio,
  int? versiculoFim,
}) {
  final i = inicio ?? DateTime(2026, 12, 20, 19, 30);
  return {
    'ceveId': ceveId,
    'comuId': 7,
    'comuNome': 'Igreja Central',
    'ceveTitulo': titulo,
    'ceveDescricao': 'Louvor; palavra, comunhão',
    'ceveInicio': i.toUtc().toIso8601String(),
    'ceveFim': fim?.toUtc().toIso8601String(),
    'ceveFuso': 'America/Sao_Paulo',
    'cendId': null,
    'ceveLocal': 'Salão',
    'ceveLink': null,
    'cevePublico': false,
    'ceveCancelado': false,
    'ceveVagas': vagas,
    'ceveRecorrencia': recorrencia,
    'ceveRecorrenciaFim': recorrencia == null ? null : '2027-03-01',
    'livrId': livrId,
    'livrNome': livrId == null ? null : 'João',
    'livrAbrev': livrId == null ? null : 'Jo',
    'ceveCapitulo': capitulo,
    'ceveVersiculoInicio': versiculoInicio,
    'ceveVersiculoFim': versiculoFim,
    'leitId': null,
    'ocorrencia': i.toUtc().toIso8601String(),
    'inicio': i.toUtc().toIso8601String(),
    'fim': fim?.toUtc().toIso8601String(),
    'cancelada': cancelada,
    'remarcada': remarcada,
    'vou': vou,
    'talvez': 1,
    'naoVou': 0,
    'espera': 0,
    'checkins': 0,
    'minhaResposta': minhaResposta,
    'minhaEspera': minhaEspera,
    'meuCheckin': null,
  };
}

EventoOcorrenciaModel _data({
  int ceveId = 1,
  String titulo = 'Culto de jovens',
  DateTime? inicio,
  DateTime? fim,
  bool cancelada = false,
  String? recorrencia,
  int? vagas,
  int vou = 0,
  String? minhaResposta,
  int? livrId,
  int? capitulo,
  int? versiculoInicio,
  int? versiculoFim,
}) => EventoOcorrenciaModel.fromJson(
  _json(
    ceveId: ceveId,
    titulo: titulo,
    inicio: inicio,
    fim: fim,
    cancelada: cancelada,
    recorrencia: recorrencia,
    vagas: vagas,
    vou: vou,
    minhaResposta: minhaResposta,
    livrId: livrId,
    capitulo: capitulo,
    versiculoInicio: versiculoInicio,
    versiculoFim: versiculoFim,
  ),
);

ComunidadeEventoModel _evento({
  String titulo = 'Reunião',
  DateTime? inicio,
  DateTime? fim,
  String? link,
  int? vagas,
  String? recorrencia,
  DateTime? recorrenciaFim,
  List<int>? diasSemana,
  int? livrId,
  int? capitulo,
  int? versiculoInicio,
  int? versiculoFim,
}) => ComunidadeEventoModel(
  comuId: 7,
  titulo: titulo,
  inicio: inicio ?? DateTime(2026, 12, 20, 19),
  fim: fim,
  link: link,
  vagas: vagas,
  recorrencia: recorrencia,
  recorrenciaFim: recorrenciaFim,
  diasSemana: diasSemana,
  livrId: livrId,
  capitulo: capitulo,
  versiculoInicio: versiculoInicio,
  versiculoFim: versiculoFim,
);

class _FakeRepository implements ComunidadeEventoRepository {
  EventosComunidadeModel lista = EventosComunidadeModel(gerencia: true, participa: true, eventos: [_data()]);
  Result<EventosComunidadeModel>? erroLista;
  Result<ComunidadeEventoModel>? respostaSalvar;
  List<EventoOcorrenciaModel> proximosEventos = const [];
  List<EventoPresencaModel> pessoas = const [
    EventoPresencaModel(usuaId: 3, nome: 'Ana', resposta: EventoResposta.vou),
    EventoPresencaModel(usuaId: 4, usuario: 'beto'),
  ];
  bool espera = false;

  int listagens = 0;
  int resumos = 0;
  final salvos = <(ComunidadeEventoModel, bool)>[];
  final respostas = <(int, DateTime, String)>[];
  final checkins = <(int, bool)>[];
  final datas = <String>[];
  final cancelados = <(int, bool, bool)>[];
  final excluidos = <int>[];
  List<EventoArquivoModel> arquivosEvento = const [
    EventoArquivoModel(cearId: 9, ceveId: 1, nome: 'Folheto.pdf', tipo: EventoArquivoTipo.pdf, url: 'https://s/f.pdf'),
  ];
  final enviados = <(int, String, String, int, bool)>[];
  Object? erroEnvio;
  final textosEnviados = <String?>[];
  final textos = <(int, String)>[];
  final capas = <(int, bool)>[];
  final arquivosExcluidos = <int>[];
  int leiturasArquivos = 0;

  @override
  Future<Result<EventosComunidadeModel>> listar(int comuId, {DateTime? de, DateTime? ate}) async {
    listagens++;
    return erroLista ?? Result.ok(lista);
  }

  @override
  Future<Result<List<EventoOcorrenciaModel>>> proximos({int? dias}) async => Result.ok(proximosEventos);

  @override
  Future<Result<EventoResumoModel>> resumo(int comuId) async {
    resumos++;
    return const Result.ok(EventoResumoModel(realizados: 4, proximos: 2, checkins: 30));
  }

  @override
  Future<Result<ComunidadeEventoModel>> salvar(ComunidadeEventoModel evento, {bool avisar = false}) async {
    salvos.add((evento, avisar));
    return respostaSalvar ?? Result.ok(evento);
  }

  @override
  Future<Result<void>> excluir(int ceveId) async {
    excluidos.add(ceveId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> cancelar(int ceveId, {required bool cancelado, bool avisar = false}) async {
    cancelados.add((ceveId, cancelado, avisar));
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> alterarData(
    int ceveId,
    DateTime ocorrencia, {
    bool cancelada = false,
    DateTime? inicio,
    DateTime? fim,
    bool restaurar = false,
  }) async {
    datas.add(restaurar ? 'restaurar' : (inicio != null ? 'remarcar' : 'cancelar'));
    return const Result.ok(null);
  }

  @override
  Future<Result<bool>> responder(int ceveId, DateTime ocorrencia, String resposta) async {
    respostas.add((ceveId, ocorrencia, resposta));
    return Result.ok(espera);
  }

  @override
  Future<Result<List<EventoPresencaModel>>> presencas(int ceveId, DateTime ocorrencia) async => Result.ok(pessoas);

  @override
  Future<Result<void>> checkin(int ceveId, DateTime ocorrencia, int usuaId, {required bool presente}) async {
    checkins.add((usuaId, presente));
    return const Result.ok(null);
  }

  @override
  Future<Result<List<EventoArquivoModel>>> arquivos(int ceveId) async {
    leiturasArquivos++;
    return Result.ok(arquivosEvento);
  }

  @override
  Future<Result<EventoArquivoModel>> enviarArquivo(
    int ceveId, {
    required String nome,
    required String tipo,
    required Uint8List bytes,
    bool capa = false,
    String? texto,
  }) async {
    if (erroEnvio case final erro?) return Result.error(erro is Exception ? erro : Exception('$erro'));
    enviados.add((ceveId, nome, tipo, bytes.length, capa));
    textosEnviados.add(texto);
    return Result.ok(EventoArquivoModel(cearId: 10, ceveId: ceveId, nome: nome, tipo: tipo));
  }

  @override
  Future<Result<void>> definirCapa(int cearId, {required bool capa}) async {
    capas.add((cearId, capa));
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> alterarTexto(int cearId, String texto) async {
    textos.add((cearId, texto));
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> excluirArquivo(int cearId) async {
    arquivosExcluidos.add(cearId);
    return const Result.ok(null);
  }
}

/// Início de um PDF e de um JPEG (o tipo é reconhecido pelo conteúdo).
final _pdf = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31, 0x2e, 0x37]);
final _jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 0x10]);

class _FakeSeletor implements SeletorArquivo {
  _FakeSeletor([this.escolhido]);

  ArquivoEscolhido? escolhido;
  final pedidos = <bool>[];
  int leituras = 0;

  /// Arquivo com [bytes] e o tamanho informado pelo sistema ([tamanho], padrão o dos bytes).
  static ArquivoEscolhido arquivo(String nome, Uint8List bytes, {int? tamanho}) =>
      (nome: nome, tamanho: tamanho ?? bytes.length, ler: () async => bytes);

  @override
  Future<ArquivoEscolhido?> escolher({required bool imagem}) async {
    pedidos.add(imagem);
    final e = escolhido;
    if (e == null) return null;
    return (
      nome: e.nome,
      tamanho: e.tamanho,
      ler: () {
        leituras++;
        return e.ler();
      },
    );
  }

  /// Os eventos não usam a câmera.
  @override
  Future<ArquivoEscolhido?> tirarFoto({bool frontal = false}) => throw UnimplementedError();
}

class _FakeAgenda implements AgendaDispositivo {
  bool permitir = true;
  final agendados = <int, DateTime>{};
  final exportados = <String>[];

  @override
  Future<String?> fusoLocal() async => 'America/Manaus';

  @override
  Future<void> exportarIcs(String conteudo, {required String nomeArquivo, String? assunto}) async =>
      exportados.add(conteudo);

  @override
  Future<bool> lembrar({
    required int id,
    required DateTime quando,
    required String titulo,
    required String texto,
  }) async {
    if (!permitir) return false;
    agendados[id] = quando;
    return true;
  }

  @override
  Future<void> esquecer(int id) async => agendados.remove(id);

  @override
  Future<Set<int>> lembretes() async => agendados.keys.toSet();
}

class _FakeCompartilhamento implements Compartilhamento {
  final textos = <String>[];

  @override
  Future<void> compartilhar(String texto, {String? assunto}) async => textos.add(texto);
}

ComunidadeEventoUseCase _useCase(_FakeRepository repository, [_FakeAgenda? agenda, _FakeSeletor? seletor]) =>
    ComunidadeEventoUseCase(
      comunidadeEventoRepository: repository,
      agendaDispositivo: agenda ?? _FakeAgenda(),
      compartilhamento: _FakeCompartilhamento(),
      seletorArquivo: seletor,
      agora: () => _agora,
    );

String? _erro(Result<Object?>? result) => switch (result) {
  Error(error: HandledException(:final message)) => message,
  _ => null,
};

/// Traduções de teste: devolvem a própria chave.
class _TestLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _TestLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale: locale, translations: const []));

  @override
  bool shouldReload(_TestLocalizationsDelegate old) => false;
}

const _delegates = <LocalizationsDelegate<dynamic>>[
  _TestLocalizationsDelegate(),
  DefaultMaterialLocalizations.delegate,
];

void main() {
  group('modelo', () {
    test('lê a data da listagem e monta o corpo da gravação', () {
      final data = _data(vagas: 10, vou: 12, livrId: 43, capitulo: 3, versiculoInicio: 16, versiculoFim: 18);
      expect(data.ceveId, 1);
      expect(data.comuNome, 'Igreja Central');
      expect(data.inicio, DateTime(2026, 12, 20, 19, 30));
      expect(data.vagasRestantes, 0, reason: 'não fica negativo');
      expect(
        (data.evento.livrId, data.evento.capitulo, data.evento.versiculoFim),
        (43, 3, 18),
        reason: 'lidos e mantidos',
      );
      expect(data.localTexto, 'Salão');
      expect(data.chave, '1@${DateTime(2026, 12, 20, 19, 30).toUtc().toIso8601String()}');

      final recorrente = EventoOcorrenciaModel.fromJson(_json(recorrencia: EventoRecorrencia.semanal));
      expect(recorrente.evento.recorrenciaFim, DateTime(2027, 3, 1), reason: 'AAAA-MM-DD sem fuso');

      final corpo = ComunidadeEventoModel(
        comuId: 7,
        titulo: 'Estudo',
        inicio: DateTime.utc(2026, 12, 20, 22),
        cendId: 5,
        local: 'ignorado com endereço',
        recorrencia: EventoRecorrencia.mensal,
        recorrenciaFim: DateTime(2027, 6, 30),
        capitulo: 3,
      ).toJson(avisar: true);
      expect(corpo['ceveInicio'], '2026-12-20T22:00:00.000Z');
      expect(corpo.containsKey('ceveId'), isFalse);
      expect(corpo['ceveLocal'], isNull);
      expect(corpo['ceveRecorrenciaFim'], '2027-06-30');
      expect(corpo['ceveCapitulo'], isNull, reason: 'capítulo só com livro');
      expect(corpo['avisar'], isTrue);
    });

    test('capa e arquivos da data; arquivo do evento', () {
      final data = EventoOcorrenciaModel.fromJson({..._json(), 'capaUrl': 'https://s/capa.jpg', 'arquivos': '3'});
      expect((data.capaUrl, data.arquivos), ('https://s/capa.jpg', 3));
      expect((_data().capaUrl, _data().arquivos), (null, 0));

      final arquivo = EventoArquivoModel.fromJson({
        'cearId': 5,
        'ceveId': 1,
        'cearNome': 'Cartaz',
        'cearTipo': 'image/png',
        'cearTamanho': '2048',
        'cearCapa': true,
        'url': 'https://s/c.png',
      });
      expect((arquivo.cearId, arquivo.imagem, arquivo.capa, arquivo.tamanho), (5, true, true, 2048));
    });

    test('agenda, presença e resumo', () {
      final agenda = EventosComunidadeModel.fromJson({
        'gerencia': false,
        'participa': true,
        'eventos': [_json(), 'inválido'],
      });
      expect((agenda.gerencia, agenda.participa, agenda.eventos.length), (false, true, 1));
      expect(agenda.arquivosLimite, isNull, reason: 'sem o campo: sem limite');
      expect(EventosComunidadeModel.fromJson({'gerencia': true, 'arquivosLimite': 3}).arquivosLimite, 3);
      expect(const EventoPresencaModel(usuaId: 4, usuario: 'beto').exibicao, 'beto');
      expect(
        EventoPresencaModel.fromJson({'usuaId': 3, 'udetNome': 'Ana', 'ceprCheckin': '2026-12-20T22:00:00Z'}).presente,
        isTrue,
      );
      final resumo = EventoResumoModel.fromJson({'realizados': '4', 'proximos': 2, 'checkins': 30});
      expect((resumo.realizados, resumo.proximos, resumo.checkins), (4, 2, 30));
    });
  });

  group('ComunidadeEventoUseCase', () {
    test('validar segue as regras da API', () {
      expect(ComunidadeEventoUseCase.validar(_evento()), isNull);
      expect(ComunidadeEventoUseCase.validar(_evento(titulo: '  ')), 'eventoTituloObrigatorio');
      expect(ComunidadeEventoUseCase.validar(_evento(fim: DateTime(2026, 12, 20, 18))), 'eventoFimAntesInicio');
      expect(ComunidadeEventoUseCase.validar(_evento(fim: DateTime(2027, 1, 25))), 'eventoDuracaoMaxima');
      expect(ComunidadeEventoUseCase.validar(_evento(link: 'ftp://x.com')), 'eventoLinkInvalido');
      expect(ComunidadeEventoUseCase.validar(_evento(link: 'https://meet.example.com/abc')), isNull);
      expect(ComunidadeEventoUseCase.validar(_evento(vagas: 0)), 'eventoVagasInvalidas');
      expect(
        ComunidadeEventoUseCase.validar(
          _evento(recorrencia: EventoRecorrencia.semanal, recorrenciaFim: DateTime(2026, 12, 19)),
        ),
        'eventoRecorrenciaFimInvalido',
      );
      expect(
        ComunidadeEventoUseCase.validar(
          _evento(recorrencia: EventoRecorrencia.semanal, recorrenciaFim: DateTime(2026, 12, 20)),
        ),
        isNull,
        reason: 'o próprio dia do início vale',
      );
    });

    test('dias da semana do evento diário: leitura, gravação e validação', () {
      final lido = ComunidadeEventoModel.fromJson({
        ..._json(recorrencia: EventoRecorrencia.diaria),
        'ceveDiasSemana': [5, 1],
      });
      expect(lido.diasSemana, [1, 5]);
      expect(lido.toJson()['ceveDiasSemana'], [1, 5]);
      expect(_evento(recorrencia: EventoRecorrencia.semanal, diasSemana: [1]).toJson()['ceveDiasSemana'], isNull);

      // 20/12/2026 é domingo (7).
      String? validar(List<int>? dias) =>
          ComunidadeEventoUseCase.validar(_evento(recorrencia: EventoRecorrencia.diaria, diasSemana: dias));
      expect(validar(null), isNull);
      expect(validar([6, 7]), isNull);
      expect(validar([]), 'eventoDiasObrigatorio');
      expect(validar([1, 2, 3, 4, 5]), 'eventoInicioForaDosDias');
    });

    test('salvar inválido não chama a API; válido passa o aviso', () async {
      final repository = _FakeRepository();
      final useCase = _useCase(repository);
      expect(_erro(await useCase.salvar(_evento(titulo: ''))), 'eventoTituloObrigatorio');
      expect(repository.salvos, isEmpty);

      await useCase.salvar(_evento(), avisar: true);
      expect(repository.salvos.single.$2, isTrue);
    });

    test('agrupar: do evento diário só a próxima data fica à mostra; os outros, data a data', () {
      EventoOcorrenciaModel diaria(int dia) =>
          _data(ceveId: 1, inicio: DateTime(2026, 12, dia, 6), recorrencia: EventoRecorrencia.diaria);
      EventoOcorrenciaModel semanal(int dia) =>
          _data(ceveId: 2, inicio: DateTime(2026, 12, dia, 19), recorrencia: EventoRecorrencia.semanal);
      final grupos = ComunidadeEventoUseCase.agrupar([diaria(18), semanal(18), diaria(19), diaria(20), semanal(25)]);
      expect(grupos.map((g) => (g.data.ceveId, g.data.inicio.day)), [(1, 18), (2, 18), (2, 25)]);
      expect(grupos.first.demais.map((d) => d.inicio.day), [19, 20]);
      expect(grupos.skip(1).every((g) => g.demais.isEmpty), isTrue);
    });

    test('separar: próximas da mais perto e passadas da mais recente', () {
      final useCase = _useCase(_FakeRepository());
      final passada = _data(ceveId: 1, inicio: DateTime(2026, 12, 10, 19));
      final antiga = _data(ceveId: 2, inicio: DateTime(2026, 12, 1, 19));
      final longe = _data(ceveId: 3, inicio: DateTime(2027, 1, 10, 19));
      final perto = _data(ceveId: 4, inicio: DateTime(2026, 12, 18, 19));
      final emAndamento = _data(ceveId: 5, inicio: DateTime(2026, 12, 17, 9), fim: DateTime(2026, 12, 17, 11));
      final (:proximas, :passadas) = useCase.separar([passada, longe, antiga, perto, emAndamento]);
      expect(proximas.map((d) => d.ceveId), [5, 4, 3]);
      expect(passadas.map((d) => d.ceveId), [1, 2]);

      expect(useCase.podeResponder(perto), isTrue);
      expect(useCase.podeResponder(passada), isFalse);
      expect(useCase.podeResponder(_data(cancelada: true)), isFalse);
    });

    test('ics: horários em UTC, texto escapado e a data cancelada', () {
      final useCase = _useCase(_FakeRepository());
      final ics = useCase.ics(_data(inicio: DateTime.utc(2026, 12, 20, 22, 30), livrId: 43, capitulo: 3));
      expect(ics, isNot(contains('Jo 3')), reason: 'sem o trecho bíblico por enquanto');
      expect(ics, contains('BEGIN:VEVENT'));
      expect(ics, contains('DTSTART:20261220T223000Z'));
      expect(ics, contains('DTEND:20261220T233000Z'), reason: 'sem fim: 1 hora');
      expect(ics, contains(r'DESCRIPTION:Louvor\; palavra\, comunhão'));
      expect(ics, contains(r'\n\nBíblia Revelata\nhttps://revelata-api.vercel.app/app'));
      expect(ics, contains('LOCATION:Salão'));
      expect(ics, isNot(contains('STATUS:CANCELLED')));
      expect(ics.split('\r\n').first, 'BEGIN:VCALENDAR');
      expect(useCase.ics(_data(cancelada: true)), contains('STATUS:CANCELLED'));
    });

    test('lembrete: 1 hora antes, id estável; indisponível perto do início e sem permissão', () async {
      final agenda = _FakeAgenda();
      final useCase = _useCase(_FakeRepository(), agenda);
      final data = _data(inicio: DateTime(2026, 12, 20, 19));

      final id = ComunidadeEventoUseCase.idLembrete(data);
      expect(id, ComunidadeEventoUseCase.idLembrete(_data(inicio: DateTime(2026, 12, 20, 19))));
      expect(id, isNot(ComunidadeEventoUseCase.idLembrete(_data(inicio: DateTime(2026, 12, 27, 19)))));
      expect(id, greaterThanOrEqualTo(1000));

      expect(await useCase.lembrar(data, texto: 't'), isA<Ok<void>>());
      expect(agenda.agendados[id], DateTime(2026, 12, 20, 18));
      expect(await useCase.lembretes(), {id});
      await useCase.esquecer(data);
      expect(agenda.agendados, isEmpty);

      final logo = _data(inicio: DateTime(2026, 12, 17, 10, 30));
      expect(_erro(await useCase.lembrar(logo, texto: 't')), 'lembreteIndisponivel');

      agenda.permitir = false;
      expect(_erro(await useCase.lembrar(data, texto: 't')), 'lembretePermissaoNegada');
      expect(await useCase.fusoLocal(), 'America/Manaus');
    });

    test('remarcar valida o período antes de chamar a API', () async {
      final repository = _FakeRepository();
      final useCase = _useCase(repository);
      final data = _data();
      expect(
        _erro(await useCase.remarcarData(data, DateTime(2026, 12, 21, 19), DateTime(2026, 12, 21, 18))),
        'eventoFimAntesInicio',
      );
      expect(repository.datas, isEmpty);
      await useCase.remarcarData(data, DateTime(2026, 12, 21, 19), null);
      await useCase.cancelarData(data);
      await useCase.restaurarData(data);
      expect(repository.datas, ['remarcar', 'cancelar', 'restaurar']);
    });

    test('opções do formulário: sem repositórios, listas vazias', () async {
      final opcoes = await _useCase(_FakeRepository()).opcoesFormulario(7);
      expect(opcoes.enderecos, isEmpty);
    });

    test('arquivos: tipo pelo conteúdo, tamanho e o que foi pedido (imagem ou PDF)', () {
      expect(ComunidadeEventoUseCase.tipoArquivo(_pdf), EventoArquivoTipo.pdf);
      expect(ComunidadeEventoUseCase.tipoArquivo(_jpeg), EventoArquivoTipo.jpeg);
      expect(
        ComunidadeEventoUseCase.tipoArquivo(
          Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 1, 2, 3, 4, 0x57, 0x45, 0x42, 0x50]),
        ),
        EventoArquivoTipo.webp,
      );
      expect(ComunidadeEventoUseCase.tipoArquivo(Uint8List.fromList([0x47, 0x49, 0x46])), isNull, reason: 'GIF');
      expect(ComunidadeEventoUseCase.validarArquivo(_pdf, imagem: false), isNull);
      expect(ComunidadeEventoUseCase.validarArquivo(_pdf, imagem: true), 'arquivoTipoInvalido');
      expect(ComunidadeEventoUseCase.validarArquivo(Uint8List(0), imagem: true), 'arquivoMuitoGrande');
      expect(ComunidadeEventoUseCase.tamanhoArquivo(1500), '2 KB');
      expect(ComunidadeEventoUseCase.tamanhoArquivo(3 * 1024 * 1024 + 300000), '3.3 MB');
    });

    test('adicionar arquivo: desistir, grande demais sem ler, tipo errado e envio', () async {
      final repository = _FakeRepository();
      final seletor = _FakeSeletor();
      final useCase = _useCase(repository, null, seletor);

      expect(await useCase.adicionarArquivo(1, imagem: true), isA<Ok<EventoArquivoModel?>>());
      expect(repository.enviados, isEmpty, reason: 'desistiu');

      seletor.escolhido = _FakeSeletor.arquivo('grande.pdf', _pdf, tamanho: kEventoArquivoMaxBytes + 1);
      expect(_erro(await useCase.adicionarArquivo(1, imagem: false)), 'arquivoMuitoGrande');
      expect(seletor.leituras, 0, reason: 'não lê o arquivo grande');

      seletor.escolhido = _FakeSeletor.arquivo('foto.jpg', _pdf);
      expect(_erro(await useCase.adicionarArquivo(1, imagem: true)), 'arquivoTipoInvalido');

      seletor.escolhido = _FakeSeletor.arquivo('  Cartaz.jpg ', _jpeg);
      await useCase.adicionarArquivo(1, imagem: true, capa: true);
      seletor.escolhido = _FakeSeletor.arquivo('Folheto.pdf', _pdf);
      await useCase.adicionarArquivo(1, imagem: false, capa: true);
      expect(repository.enviados, [
        (1, 'Cartaz.jpg', EventoArquivoTipo.jpeg, _jpeg.length, true),
        (1, 'Folheto.pdf', EventoArquivoTipo.pdf, _pdf.length, false),
      ]);
      expect(seletor.pedidos, [true, false, true, true, false]);

      const pdf = EventoArquivoModel(cearId: 9, ceveId: 1, nome: 'x', tipo: EventoArquivoTipo.pdf);
      expect(_erro(await useCase.definirCapa(pdf, capa: true)), 'eventoCapaInvalida');
      expect(repository.capas, isEmpty);
    });

    test('texto da imagem: opcional ao enviar, nulo desiste, PDF não pergunta; editar só grava se mudou', () async {
      final repository = _FakeRepository();
      final seletor = _FakeSeletor(_FakeSeletor.arquivo('Cartaz.jpg', _jpeg));
      final useCase = _useCase(repository, null, seletor);

      for (final texto in ['  Traga a família ', '  ', null]) {
        await useCase.adicionarArquivo(1, imagem: true, pedirTexto: (bytes) async => texto);
      }
      expect(repository.textosEnviados, ['Traga a família', null], reason: 'o terceiro desistiu');

      seletor.escolhido = _FakeSeletor.arquivo('Folheto.pdf', _pdf);
      await useCase.adicionarArquivo(1, imagem: false, pedirTexto: (_) async => fail('PDF não tem texto'));
      expect(repository.textosEnviados.last, isNull);

      const imagem = EventoArquivoModel(cearId: 5, ceveId: 1, nome: 'x', tipo: EventoArquivoTipo.jpeg, texto: 'Antigo');
      await useCase.alterarTexto(imagem, ' Antigo ');
      await useCase.alterarTexto(imagem, 'Novo');
      await useCase.alterarTexto(imagem, '');
      expect(repository.textos, [(5, 'Novo'), (5, '')]);
    });

    test('eventos e arquivos por evento são recursos do plano da comunidade', () {
      expect(kPlanoRecursosComunidade, containsAll(['eventos', kPlanoRecursoArquivosEvento]));
    });

    test('limite de arquivos por evento do plano: nulo é sem limite; 0, indisponível', () {
      expect(ComunidadeEventoUseCase.arquivosNoLimite(2, 3), isFalse);
      expect(ComunidadeEventoUseCase.arquivosNoLimite(3, 3), isTrue);
      expect(ComunidadeEventoUseCase.arquivosNoLimite(0, 0), isTrue);
      expect(ComunidadeEventoUseCase.arquivosNoLimite(50, null), isFalse);
    });
  });

  group('ComunidadeEventoViewmodel', () {
    ComunidadeEventoViewmodel criar(_FakeRepository repository, [_FakeAgenda? agenda]) =>
        ComunidadeEventoViewmodel(comunidadeEventoUseCase: _useCase(repository, agenda), comuId: 7);

    test('carrega a agenda e o resumo (membro); sem participar, sem resumo', () async {
      final repository = _FakeRepository();
      final viewModel = criar(repository);
      await Future<void>.delayed(Duration.zero);
      expect(viewModel.gerencia, isTrue);
      expect(viewModel.resumo?.checkins, 30);
      expect(viewModel.titulo, 'Igreja Central');

      final visitante = _FakeRepository()
        ..lista = EventosComunidadeModel(gerencia: false, participa: false, eventos: [_data()]);
      final outro = criar(visitante);
      await Future<void>.delayed(Duration.zero);
      expect(outro.resumo, isNull);
      expect(visitante.resumos, 0);
    });

    test('responder recarrega; check-in atualiza a pessoa; lembrete liga e desliga', () async {
      final repository = _FakeRepository();
      final agenda = _FakeAgenda();
      final viewModel = criar(repository, agenda);
      await Future<void>.delayed(Duration.zero);
      final data = viewModel.dados!.eventos.single;

      await viewModel.responderCommand.execute((data: data, resposta: EventoResposta.vou));
      expect(repository.respostas.single.$3, EventoResposta.vou);
      expect(repository.listagens, 2);

      await viewModel.presencasCommand.execute(data);
      expect(viewModel.presencas!.length, 2);
      await viewModel.checkinCommand.execute((usuaId: 4, presente: true));
      expect(repository.checkins.single, (4, true));
      expect(viewModel.presencas!.firstWhere((p) => p.usuaId == 4).presente, isTrue);

      await viewModel.lembreteCommand.execute((data: data, ligar: true, texto: 't'));
      expect(viewModel.temLembrete(data), isTrue);
      await viewModel.lembreteCommand.execute((data: data, ligar: false, texto: 't'));
      expect(viewModel.temLembrete(data), isFalse);
    });

    test('arquivos: carrega, envia (a imagem como capa) e recarrega arquivos e agenda', () async {
      final repository = _FakeRepository();
      final seletor = _FakeSeletor(_FakeSeletor.arquivo('Cartaz.jpg', _jpeg));
      final viewModel = ComunidadeEventoViewmodel(
        comunidadeEventoUseCase: _useCase(repository, null, seletor),
        comuId: 7,
      );
      await Future<void>.delayed(Duration.zero);
      expect(viewModel.arquivosDe(1), isNull);
      expect(viewModel.podeAdicionarArquivo, isTrue);

      await viewModel.arquivosCommand.execute(1);
      expect(viewModel.arquivosDe(1)!.single.nome, 'Folheto.pdf');
      expect(viewModel.arquivosDe(2), isNull);

      await viewModel.adicionarArquivoCommand.execute((ceveId: 1, imagem: true, pedirTexto: null));
      expect(repository.enviados.single.$5, isTrue, reason: 'a primeira imagem vira a capa');
      expect((repository.leiturasArquivos, repository.listagens), (2, 2));

      seletor.escolhido = null;
      await viewModel.adicionarArquivoCommand.execute((ceveId: 1, imagem: false, pedirTexto: null));
      expect(repository.listagens, 2, reason: 'desistiu: não recarrega');

      final arquivo = viewModel.arquivosDe(1)!.single;
      await viewModel.excluirArquivoCommand.execute(arquivo);
      expect(repository.arquivosExcluidos, [9]);
      expect(repository.listagens, 3);
    });

    test('alteração com erro não recarrega', () async {
      final repository = _FakeRepository()
        ..respostaSalvar = Result.error(HttpServiceException(message: kPlanoLimite, code: 403));
      final viewModel = criar(repository);
      await Future<void>.delayed(Duration.zero);
      await viewModel.salvarCommand.execute((evento: _evento(), avisar: false));
      expect(viewModel.salvarCommand.error, isTrue);
      expect(repository.listagens, 1);
    });
  });

  group('ComunidadeEventoView', () {
    Future<void> abrir(WidgetTester tester, _FakeRepository repository) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: _delegates,
          home: ComunidadeEventoView(
            viewModel: ComunidadeEventoViewmodel(
              comunidadeEventoUseCase: _useCase(repository),
              comuId: 7,
              comuNome: 'Igreja Central',
            ),
            abrirLink: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lista próximas e passadas, resumo e "Novo evento" para quem gerencia', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(
          gerencia: true,
          participa: true,
          eventos: [
            _data(ceveId: 1, titulo: 'Culto', minhaResposta: EventoResposta.vou),
            _data(ceveId: 2, titulo: 'Retiro', inicio: DateTime(2026, 12, 5, 9)),
          ],
        );
      await abrir(tester, repository);

      expect(find.text('Igreja Central'), findsOneWidget);
      expect(find.byKey(const Key('eventoResumo')), findsOneWidget);
      expect(find.text('Culto'), findsOneWidget);
      expect(find.text('eventoVou'), findsOneWidget, reason: 'marca da resposta do usuário');
      expect(find.text('Retiro'), findsNothing, reason: 'passadas começam recolhidas');
      await tester.tap(find.text('eventosPassados (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Retiro'), findsOneWidget);
      expect(find.byTooltip('novoEvento'), findsOneWidget);
    });

    testWidgets('evento diário: a próxima data à mostra e as seguintes em "Outras datas"', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(
          gerencia: false,
          participa: true,
          eventos: [
            for (var dia = 18; dia <= 20; dia++)
              _data(titulo: 'Oração', inicio: DateTime(2026, 12, dia, 6), recorrencia: EventoRecorrencia.diaria),
          ],
        );
      await abrir(tester, repository);
      expect(find.byType(EventoCard), findsOneWidget);
      expect(find.text('eventoRecorrenciaDiaria'), findsOneWidget);
      await tester.tap(find.text('eventoOutrasDatas (2)'));
      await tester.pumpAndSettle();
      expect(find.byType(EventoCard), findsNWidgets(3));
    });

    testWidgets('formulário: no evento diário escolhe os dias da semana; a lista mostra os dias', (tester) async {
      final original = {
        ..._json(recorrencia: EventoRecorrencia.diaria),
        'ceveDiasSemana': [5, 6, 7],
      };
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(
          gerencia: true,
          participa: true,
          eventos: [EventoOcorrenciaModel.fromJson(original)],
        );
      await abrir(tester, repository);
      expect(find.text('diaSemanaAbrev5, diaSemanaAbrev6, diaSemanaAbrev7'), findsOneWidget);

      EventoGravacao? gravacao;
      EventoFormDialog.show(
        tester.element(find.byType(EventoCard)),
        comuId: 7,
        fuso: kEventoFusoPadrao,
        opcoes: (enderecos: const []),
        evento: ComunidadeEventoModel.fromJson(original),
      ).then((valor) => gravacao = valor);
      await tester.pumpAndSettle();
      Future<void> tocar(Finder alvo) async {
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }

      final salvar = find.byWidgetPredicate((w) => w is FilledButton || w is ElevatedButton);
      await tocar(find.byKey(const ValueKey('eventoDia7')));
      await tocar(salvar.last);
      expect(find.text('eventoInicioForaDosDias'), findsOneWidget, reason: 'o início é domingo');
      await tocar(find.byKey(const ValueKey('eventoDia7')));
      await tocar(find.byKey(const ValueKey('eventoDia5')));
      await tocar(salvar.last);
      expect(gravacao?.evento.diasSemana, [6, 7]);
    });

    testWidgets('membro sem gerência: sem "Novo evento"; sem datas, a mensagem', (tester) async {
      final repository = _FakeRepository()
        ..lista = const EventosComunidadeModel(gerencia: false, participa: true, eventos: []);
      await abrir(tester, repository);
      expect(find.text('nenhumEvento'), findsOneWidget);
      expect(find.byTooltip('novoEvento'), findsNothing);
    });

    testWidgets('detalhe: responder, lembrete e as ações da liderança', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(
          gerencia: true,
          participa: true,
          eventos: [_data(recorrencia: EventoRecorrencia.semanal, livrId: 43, capitulo: 3)],
        );
      await abrir(tester, repository);
      await tester.tap(find.text('Culto de jovens'));
      await tester.pumpAndSettle();

      expect(find.text('Jo 3'), findsNothing, reason: 'sem o trecho bíblico por enquanto');
      expect(find.text('lerNaBiblia'), findsNothing);
      expect(find.byKey(const ValueKey('eventoAcaopresencas')), findsOneWidget);
      expect(find.byKey(const ValueKey('eventoAcaocancelarData')), findsOneWidget, reason: 'recorrente');
      expect(find.byKey(const ValueKey('eventoAcaoexcluir')), findsOneWidget);

      await tester.tap(
        find.descendant(of: find.byKey(const Key('eventoResposta')), matching: find.text('eventoTalvez')),
      );
      await tester.pumpAndSettle();
      expect(repository.respostas.single.$3, EventoResposta.talvez);
      expect(find.text('eventoRespostaSalva'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('eventoLembrete')));
      await tester.tap(find.byKey(const Key('eventoLembrete')));
      await tester.pumpAndSettle();
      expect(find.text('eventoLembreteAgendado'), findsOneWidget);
    });

    testWidgets('excluir pede confirmação e fecha o detalhe', (tester) async {
      final repository = _FakeRepository();
      await abrir(tester, repository);
      await tester.tap(find.text('Culto de jovens'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('eventoAcaoexcluir')));
      await tester.tap(find.byKey(const ValueKey('eventoAcaoexcluir')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONFIRMAR'));
      await tester.pumpAndSettle();
      expect(repository.excluidos, [1]);
      expect(find.text('registroExcluido'), findsOneWidget);
    });
  });

  group('ComunidadeEventoView arquivos', () {
    Future<void> abrir(
      WidgetTester tester,
      _FakeRepository repository, {
      _FakeSeletor? seletor,
      List<String>? links,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: _delegates,
          home: ComunidadeEventoView(
            viewModel: ComunidadeEventoViewmodel(
              comunidadeEventoUseCase: _useCase(repository, null, seletor),
              comuId: 7,
            ),
            abrirLink: (url) async => links?.add(url),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Culto de jovens'));
      await tester.pumpAndSettle();
    }

    testWidgets('liderança vê os arquivos, envia um PDF e exclui com confirmação', (tester) async {
      final repository = _FakeRepository();
      await abrir(tester, repository, seletor: _FakeSeletor(_FakeSeletor.arquivo('Roteiro.pdf', _pdf)));

      await tester.ensureVisible(find.byKey(const Key('eventoArquivos')));
      expect(find.text('eventoArquivos (1)'), findsOneWidget, reason: 'plano sem limite de arquivos');
      expect(find.text('Folheto.pdf'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('eventoAdicionarPdf')));
      await tester.tap(find.byKey(const Key('eventoAdicionarPdf')));
      await tester.pumpAndSettle();
      expect(repository.enviados.single.$2, 'Roteiro.pdf');
      expect(find.text('eventoArquivoEnviado'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('eventoArquivoMenu9')));
      await tester.pumpAndSettle();
      expect(find.text('eventoDefinirCapa'), findsNothing, reason: 'PDF não é capa');
      await tester.tap(find.text('eventoExcluirArquivo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONFIRMAR'));
      await tester.pumpAndSettle();
      expect(repository.arquivosExcluidos, [9]);
    });

    testWidgets('no limite do plano, adicionar abre o aviso do plano sem enviar', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(gerencia: true, participa: true, arquivosLimite: 1, eventos: [_data()]);
      await abrir(tester, repository, seletor: _FakeSeletor(_FakeSeletor.arquivo('Roteiro.pdf', _pdf)));

      await tester.ensureVisible(find.byKey(const Key('eventoArquivos')));
      expect(find.text('eventoArquivos (1/1)'), findsOneWidget);
      expect(find.text('eventoArquivosLimitePlano'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('eventoAdicionarPdf')));
      await tester.tap(find.byKey(const Key('eventoAdicionarPdf')));
      await tester.pumpAndSettle();
      expect(repository.enviados, isEmpty);
      expect(find.text('planoLimite'), findsOneWidget);
      expect(find.text('planoLimiteComunidadeDescricao\n\nplanoRecursoArquivosEvento: 1'), findsOneWidget);
    });

    testWidgets('403 planoLimite da API no envio abre o aviso do plano', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(gerencia: true, participa: true, arquivosLimite: 3, eventos: [_data()])
        ..erroEnvio = HttpServiceException(
          message: kPlanoLimite,
          code: 403,
          debugMessage: {'recurso': kPlanoRecursoArquivosEvento, 'limite': 3},
        );
      await abrir(tester, repository, seletor: _FakeSeletor(_FakeSeletor.arquivo('Roteiro.pdf', _pdf)));

      await tester.ensureVisible(find.byKey(const Key('eventoAdicionarPdf')));
      expect(find.text('eventoArquivos (1/3)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('eventoAdicionarPdf')));
      await tester.pumpAndSettle();
      expect(find.text('planoLimiteComunidadeDescricao\n\nplanoRecursoArquivosEvento: 3'), findsOneWidget);
    });

    testWidgets('imagem e capa abrem em tela cheia no app; PDF, fora dele', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(
          gerencia: false,
          participa: true,
          eventos: [
            EventoOcorrenciaModel.fromJson({..._json(), 'arquivos': 2, 'capaUrl': 'https://s/capa.jpg'}),
          ],
        )
        ..arquivosEvento = const [
          EventoArquivoModel(
            cearId: 9,
            ceveId: 1,
            nome: 'Folheto.pdf',
            tipo: EventoArquivoTipo.pdf,
            url: 'https://s/f.pdf',
          ),
          EventoArquivoModel(
            cearId: 11,
            ceveId: 1,
            nome: 'Cartaz.jpg',
            tipo: EventoArquivoTipo.jpeg,
            url: 'https://s/cartaz.jpg',
          ),
        ];
      final links = <String>[];
      await abrir(tester, repository, links: links);

      // sem pumpAndSettle: a tela cheia mostra o progresso enquanto a imagem baixa
      Future<void> abreEFecha(Finder alvo, String url) async {
        await tester.ensureVisible(alvo);
        await tester.tap(alvo);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.widget<FotoView>(find.byType(FotoView)).url, url);
        Navigator.of(tester.element(find.byType(FotoView))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(FotoView), findsNothing);
      }

      await abreEFecha(find.byKey(const ValueKey('eventoArquivo11')), 'https://s/cartaz.jpg');
      await abreEFecha(find.byKey(const Key('eventoCapa')).last, 'https://s/capa.jpg');
      expect(links, isEmpty);

      await tester.ensureVisible(find.text('Folheto.pdf'));
      await tester.tap(find.text('Folheto.pdf'));
      await tester.pump();
      expect(links, ['https://s/f.pdf']);
      expect(find.byType(FotoView), findsNothing);
    });

    testWidgets('liderança põe texto ao enviar a imagem e edita depois; a legenda aparece', (tester) async {
      final repository = _FakeRepository()
        ..arquivosEvento = const [
          EventoArquivoModel(
            cearId: 11,
            ceveId: 1,
            nome: 'Cartaz.jpg',
            tipo: EventoArquivoTipo.jpeg,
            texto: 'Traga a família',
          ),
        ];
      await abrir(tester, repository, seletor: _FakeSeletor(_FakeSeletor.arquivo('Nova.jpg', _jpeg)));
      await tester.ensureVisible(find.byKey(const Key('eventoAdicionarImagem')));
      expect(find.text('Traga a família'), findsOneWidget);

      // o detalhe mostra o progresso enquanto o texto é digitado: sem pumpAndSettle
      Future<void> avanca() async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await tester.tap(find.byKey(const Key('eventoAdicionarImagem')));
      await avanca();
      await tester.enterText(find.byKey(const Key('eventoImagemTexto')), 'Entrada franca');
      await tester.tap(find.text('enviar'));
      await tester.pumpAndSettle();
      expect(repository.textosEnviados, ['Entrada franca']);

      await tester.tap(find.byKey(const Key('eventoAdicionarImagem')));
      await avanca();
      await tester.tap(find.text('cancelar'));
      await tester.pumpAndSettle();
      expect(repository.textosEnviados, hasLength(1), reason: 'cancelar desiste do envio');

      await tester.tap(find.byKey(const ValueKey('eventoArquivoMenu11')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('eventoEditarTexto'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('eventoImagemTexto')), '');
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(repository.textos, [(11, '')]);
    });

    testWidgets('membro sem arquivos no evento: sem a seção e sem carregar', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(gerencia: false, participa: true, eventos: [_data()]);
      await abrir(tester, repository);
      expect(find.byKey(const Key('eventoArquivos')), findsNothing);
      expect(repository.leiturasArquivos, 0);
    });

    testWidgets('membro vê os arquivos do evento sem as ações da liderança', (tester) async {
      final repository = _FakeRepository()
        ..lista = EventosComunidadeModel(
          gerencia: false,
          participa: true,
          eventos: [
            EventoOcorrenciaModel.fromJson({..._json(), 'arquivos': 1}),
          ],
        );
      await abrir(tester, repository);
      await tester.ensureVisible(find.byKey(const Key('eventoArquivos')));
      expect(find.text('Folheto.pdf'), findsOneWidget);
      expect(find.byKey(const Key('eventoAdicionarPdf')), findsNothing);
      expect(find.byKey(const ValueKey('eventoArquivoMenu9')), findsNothing);
    });
  });

  group('ProximosEventosView', () {
    testWidgets('mostra as próximas datas com a comunidade; sem datas, a mensagem', (tester) async {
      final repository = _FakeRepository()..proximosEventos = [_data(), _data(ceveId: 2, titulo: 'Vigília')];
      final viewModel = ProximosEventosViewmodel(comunidadeEventoUseCase: _useCase(repository));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: _delegates,
          home: Scaffold(body: ProximosEventosView(viewModel: viewModel)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('proximosEventos'), findsOneWidget);
      expect(find.text('Vigília'), findsOneWidget);
      expect(find.text('Igreja Central'), findsNWidgets(2));

      repository.proximosEventos = const [];
      viewModel.atualizar();
      await tester.pumpAndSettle();
      expect(find.text('nenhumEventoProximo'), findsOneWidget);
      expect(ProximosEventosView.iconeCard, ComunidadeEventoView.icone);
    });
  });
}
