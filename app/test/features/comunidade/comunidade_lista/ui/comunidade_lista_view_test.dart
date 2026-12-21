import 'dart:async';

import 'package:app/config/icons_map.dart';
import 'package:app/data/model/comunidade/comunidade_contato_model.dart';
import 'package:app/data/model/comunidade/comunidade_endereco_model.dart';
import 'package:app/data/model/comunidade/comunidade_humanograma_model.dart';
import 'package:app/data/model/comunidade/comunidade_local_model.dart';
import 'package:app/data/model/comunidade/comunidade_solicitacao_model.dart';
import 'package:app/data/model/comunidade/comunidade_usuario_model.dart';
import 'package:app/data/model/localidade/estado_model.dart';
import 'package:app/data/model/localidade/pais_model.dart';
import 'package:app/data/model/localidade/municipio_model.dart';
import 'package:app/features/comunidade/comunidade_contato/use_case/comunidade_contato_usecase.dart';
import 'package:app/features/comunidade/comunidade_endereco/use_case/comunidade_endereco_usecase.dart';
import 'package:app/data/model/comunidade/comunidade_imagem_model.dart';
import 'package:app/features/comunidade/comunidade_imagem/repository/comunidade_imagem_repository.dart';
import 'package:app/features/comunidade/comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_imagem/use_case/comunidade_imagem_usecase.dart';
import 'package:app/features/comunidade/comunidade_lista/ui/widgets/ligacao_hierarquia.dart';
import 'package:app/features/comunidade/comunidade_lista/repository/comunidade_lista_repository.dart';
import 'package:app/features/comunidade/comunidade_lista/ui/comunidade_lista_view.dart';
import 'package:app/features/comunidade/comunidade_lista/ui/comunidade_lista_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_lista/use_case/comunidade_lista_usecase.dart';
import 'package:app/features/comunidade/comunidade_participo/ui/comunidade_participo_view.dart';
import 'package:app/features/comunidade/comunidade_participo/ui/comunidade_participo_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_participo/use_case/comunidade_participo_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show DialogBottomSheetMainBody;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

const _matriz = ComunidadeLocalModel(
  comuId: 1,
  comuNome: 'paróquia Matriz',
  ctipNome: 'Paróquia',
  ctipIcone: 'home-group',
  cdenNome: 'Católica',
  cendLogradouro: 'Quadra 10',
  cendNumero: '6',
  cendComplemento: 'Lote 2',
  cendBairro: 'Sobradinho',
  muniId: 5300108,
  muniNome: 'Brasília',
  estaId: 53,
  estaSigla: 'DF',
);
const _capela = ComunidadeLocalModel(
  comuId: 2,
  comuNome: 'Capela',
  muniId: 5300108,
  estaId: 53,
  ctipIcone: 'cathedral',
);

/// Usuário logado nos testes (não é membro de nenhuma comunidade do fake).
const _eu = 9;

const _goiania = ComunidadeLocalModel(comuId: 3, comuNome: 'Igreja Goiânia', muniId: 5208707, estaId: 52);

/// Comunidades por estado em memória; [espera] segura a próxima busca até ser completada.
class _FakeComunidadeListaRepository implements ComunidadeListaRepository {
  final porEstado = <int, List<ComunidadeLocalModel>>{
    53: [_matriz, _capela],
    52: [_goiania],
  };
  final buscas = <(int, int?)>[];
  int chamadasEstados = 0;
  final chamadasMunicipios = <int>[];
  Exception? erroBusca;
  Completer<void>? espera;

  // detalhe (comunidade 1 tem tudo; as outras, nada)
  Exception? erroContatos;
  @override
  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId) async => Result.ok([
    if (comuId == 1)
      const ComunidadeEnderecoModel(
        cendId: 1,
        comuId: 1,
        cendCep: '73252200',
        cendLogradouro: 'Quadra 10',
        cendNumero: '6',
        cendBairro: 'Sobradinho',
        muniId: 5300108,
        muniNome: 'Brasília',
        estaSigla: 'DF',
      ),
  ]);

  @override
  Future<Result<List<ComunidadeContatoModel>>> contatos(int comuId) async {
    final erro = erroContatos;
    if (erro != null) return Result.error(erro);
    return Result.ok([
      if (comuId == 1) const ComunidadeContatoModel(cconId: 1, comuId: 1, cconWhatsapp: '61999994444'),
      if (comuId == 1) const ComunidadeContatoModel(cconId: 2, comuId: 1, cconSite: ' '),
      // comunidade 5: um contato de cada tipo de ação
      if (comuId == 5)
        const ComunidadeContatoModel(
          cconId: 5,
          comuId: 5,
          cconTelefonePrincipal: '6133334444',
          cconWhatsapp: '61999994444',
          cconEmail: 'contato@matriz.org',
          cconSite: 'matriz.org',
          cconInstagram: '@matriz',
        ),
    ]);
  }

  /// Liderança da comunidade 1 no lugar da padrão.
  List<ComunidadeHumanogramaModel>? lideranca;

  @override
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId) async {
    if (comuId != 1) return Result.error(HttpServiceException(message: 'registroNaoEncontrado'));
    final propria = lideranca;
    if (propria != null) return Result.ok(propria);
    return const Result.ok([
      ComunidadeHumanogramaModel(chumId: 2, comuId: 1, usuaId: 12, udetNome: 'Zeca', chcaCargo: 'Tesoureiro'),
      ComunidadeHumanogramaModel(chumId: 3, comuId: 1, usuaId: _eu, udetUsuario: 'Ana'), // o usuário logado
      ComunidadeHumanogramaModel(chumId: 1, comuId: 1, usuaId: 11, udetNome: 'Padre João', chcaCargo: 'Pároco'),
    ]);
  }

  @override
  Future<Result<List<ComunidadeUsuarioModel>>> usuarios(int comuId) async => Result.ok([
    if (comuId == 1) const ComunidadeUsuarioModel(cusuId: 1, comuId: 1, usuaId: 3),
    if (comuId == 1) const ComunidadeUsuarioModel(cusuId: 2, comuId: 1, usuaId: 4, cusuAtivo: false),
    if (comuId == 1) const ComunidadeUsuarioModel(cusuId: 3, comuId: 1, usuaId: 5),
  ]);

  // pedidos para entrar do usuário logado
  final minhas = <ComunidadeSolicitacaoModel>[];
  final solicitados = <(int, String?)>[];
  final cancelados = <int>[];
  Exception? erroSolicitar;

  @override
  Future<Result<List<ComunidadeSolicitacaoModel>>> minhasSolicitacoes() async => Result.ok(List.of(minhas));

  @override
  Future<Result<ComunidadeSolicitacaoModel>> solicitar(int comuId, String? mensagem) async {
    solicitados.add((comuId, mensagem));
    final erro = erroSolicitar;
    if (erro != null) return Result.error(erro);
    final pedido = ComunidadeSolicitacaoModel(csolId: 70, comuId: comuId, usuaId: _eu, csolMensagem: mensagem);
    minhas.add(pedido);
    return Result.ok(pedido);
  }

  // mensagens à liderança
  final mensagens = <(int, String)>[];
  Exception? erroMensagem;

  @override
  Future<Result<void>> enviarMensagemLideranca(int chumId, String texto) async {
    mensagens.add((chumId, texto));
    final erro = erroMensagem;
    return erro != null ? Result.error(erro) : const Result.ok(null);
  }

  @override
  Future<Result<void>> cancelarSolicitacao(int csolId) async {
    cancelados.add(csolId);
    minhas.removeWhere((p) => p.csolId == csolId);
    return const Result.ok(null);
  }

  /// Brasil (preferido, no topo) e Portugal, como a API devolve.
  static const paisesFake = [
    PaisModel(paisId: 76, paisIso2: 'BR', paisNome: 'Brasil', paisSeq: 1),
    PaisModel(paisId: 620, paisIso2: 'PT', paisNome: 'Portugal'),
  ];

  /// Países pedidos em [estados], na ordem.
  final estadosDoPais = <int>[];
  int chamadasPaises = 0;

  @override
  Future<Result<List<PaisModel>>> paises() async {
    chamadasPaises++;
    return const Result.ok(paisesFake);
  }

  @override
  Future<Result<List<EstadoModel>>> estados(int paisId) async {
    chamadasEstados++;
    estadosDoPais.add(paisId);
    return Result.ok([
      if (paisId == 76) ...const [
        EstadoModel(estaId: 53, estaNome: 'Distrito Federal', estaSigla: 'DF', paisId: 76),
        EstadoModel(estaId: 52, estaNome: 'Goiás', estaSigla: 'GO', paisId: 76),
      ],
      if (paisId == 620) const EstadoModel(estaId: 1000, estaNome: 'Lisboa', estaSigla: '11', paisId: 620),
    ]);
  }

  @override
  Future<Result<List<MunicipioModel>>> municipios(int estaId) async {
    chamadasMunicipios.add(estaId);
    return Result.ok([
      if (estaId == 53) const MunicipioModel(muniId: 5300108, muniNome: 'Brasília', estaId: 53),
      if (estaId == 52) const MunicipioModel(muniId: 5208707, muniNome: 'Goiânia', estaId: 52),
    ]);
  }

  // comunidades com vínculo ativo do usuário logado ("Comunidades que participo")
  List<ComunidadeLocalModel> participa = const [];
  Exception? erroParticipo;
  int chamadasParticipo = 0;

  @override
  Future<Result<List<ComunidadeLocalModel>>> participo() async {
    chamadasParticipo++;
    final erro = erroParticipo;
    if (erro != null) return Result.error(erro);
    return Result.ok(participa);
  }

  @override
  Future<Result<List<ComunidadeLocalModel>>> comunidades({required int estaId, int? muniId}) async {
    buscas.add((estaId, muniId));
    final aguardar = espera;
    if (aguardar != null) {
      espera = null;
      await aguardar.future;
    }
    final erro = erroBusca;
    if (erro != null) return Result.error(erro);
    return Result.ok([
      for (final c in porEstado[estaId] ?? const <ComunidadeLocalModel>[])
        if (muniId == null || c.muniId == muniId) c,
    ]);
  }
}

/// Uma imagem, que a liderança pode tornar a capa.
class _FakeImagemRepository implements ComunidadeImagemRepository {
  @override
  Future<Result<ComunidadeImagensModel>> listar(int comuId) async =>
      Result.ok(ComunidadeImagensModel(gerencia: true, imagens: [ComunidadeImagemModel(cimaId: 5, comuId: comuId)]));

  @override
  Future<Result<void>> definirCapa(int cimaId, {required bool capa}) async => const Result.ok(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

void main() {
  late _FakeComunidadeListaRepository repository;

  setUp(() => repository = _FakeComunidadeListaRepository());

  late List<Uri> abertos;
  setUp(() => abertos = []);

  ComunidadeListaUseCase criarUseCase() => ComunidadeListaUseCase(
    usuarioLogado: () => _eu,
    comunidadeListaRepository: repository,
    abrirUrl: (url) async {
      abertos.add(url);
      return true;
    },
  );

  ComunidadeListaViewmodel criar() => ComunidadeListaViewmodel(comunidadeListaUseCase: criarUseCase());

  Future<void> montar(
    WidgetTester tester,
    ComunidadeListaViewmodel viewModel, {
    CriarComunidadeImagens? criarImagens,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: ComunidadeListaView(viewModel: viewModel, criarImagens: criarImagens),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> escolher(WidgetTester tester, String rotulo, String opcao) async {
    await tester.tap(find.byWidgetPredicate((w) => w is InputDecorator && w.decoration.labelText == rotulo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(opcao).last);
    await tester.pumpAndSettle();
  }

  group('ComunidadeLocalModel', () {
    test('fromJson aceita camelCase e snake_case; número inteiro vira texto', () {
      final camel = ComunidadeLocalModel.fromJson({
        'comuId': 1,
        'comuNome': 'Matriz',
        'ctipIcone': 'church',
        'cendNumero': 6,
        'muniId': '5300108',
        'estaId': 53,
      });
      expect((camel.comuId, camel.ctipIcone, camel.cendNumero, camel.muniId), (1, 'church', '6', 5300108));

      final snake = ComunidadeLocalModel.fromJson({
        'comu_id': 2,
        'comu_nome': 'Capela',
        'cden_nome': 'Católica',
        'muni_id': 1,
        'esta_id': 2,
        'esta_sigla': 'GO',
      });
      expect((snake.cdenNome, snake.estaSigla, snake.cendLogradouro), ('Católica', 'GO', null));
    });

    test('fromJson sem nome lança FormatException', () {
      expect(() => ComunidadeLocalModel.fromJson({'comuId': 1, 'muniId': 1, 'estaId': 1}), throwsFormatException);
    });
  });

  group('ComunidadeListaUseCase', () {
    test('sem estado não chama a API (selecioneEstado)', () async {
      final result = await criarUseCase().comunidades();
      expect(((result as Error).error as HandledException).message, 'selecioneEstado');
      expect(repository.buscas, isEmpty);
    });

    test('ordena por nome sem diferenciar maiúsculas; cidade de outro estado é ignorada', () async {
      final useCase = criarUseCase();
      final lista = (await useCase.comunidades(estaId: 53) as Ok<List<ComunidadeLocalModel>>).value;
      expect(lista.map((c) => c.comuNome), ['Capela', 'paróquia Matriz']);

      await useCase.comunidades(
        estaId: 53,
        muniId: 5208707,
        municipiosDoEstado: const [MunicipioModel(muniId: 5300108, muniNome: 'Brasília', estaId: 53)],
      );
      expect(repository.buscas.last, (53, null));
    });

    test('404 registroNaoEncontrado vira lista vazia; outro erro passa', () async {
      final useCase = criarUseCase();
      repository.erroBusca = HttpServiceException(message: 'registroNaoEncontrado');
      expect((await useCase.comunidades(estaId: 53) as Ok<List<ComunidadeLocalModel>>).value, isEmpty);
      repository.erroBusca = HttpServiceException(message: 'erroGeralApi', code: 500);
      expect(await useCase.comunidades(estaId: 53), isA<Error<List<ComunidadeLocalModel>>>());
    });

    test('países, estados (por país) e municípios ficam em cache', () async {
      final useCase = criarUseCase();
      await useCase.paises();
      await useCase.paises();
      await useCase.estados(76);
      await useCase.estados(76);
      await useCase.estados(620);
      await useCase.municipios(53);
      await useCase.municipios(53);
      expect(repository.chamadasPaises, 1);
      expect(repository.estadosDoPais, [76, 620]);
      expect(repository.chamadasMunicipios, [53]);
    });

    test('detalhe: membros ativos, contatos com campo, liderança por cargo; falha e 404 por seção', () async {
      final useCase = criarUseCase();
      final detalhe = await useCase.detalhe(1);
      expect(detalhe.membrosAtivos, 2);
      expect(detalhe.enderecos, hasLength(1));
      expect(detalhe.contatos?.single.cconId, 1, reason: 'contato sem campo preenchido sai');
      expect(detalhe.lideranca?.map((p) => p.nome), ['Padre João', 'Zeca', 'Ana'], reason: 'sem cargo por último');

      repository.erroContatos = HttpServiceException(message: 'erroGeralApi', code: 500);
      final outra = await useCase.detalhe(2);
      expect(outra.contatos, isNull, reason: 'falhou');
      expect(outra.lideranca, isEmpty, reason: '404 vira vazio');
      expect(outra.membrosAtivos, 0);
    });

    test('abrir contato usa o link do campo', () async {
      await criarUseCase().abrir(ContatoCampo.whatsapp, '61999994444');
      expect(abertos.single.toString(), 'https://wa.me/5561999994444');
    });

    test('textos do card', () {
      expect(ComunidadeListaUseCase.descricao(_matriz), 'Paróquia · Católica');
      expect(ComunidadeListaUseCase.linhaEndereco(_matriz), 'Quadra 10, 6 - Lote 2');
      expect(ComunidadeListaUseCase.linhaLocal(_matriz), 'Sobradinho · Brasília - DF');
      expect(ComunidadeListaUseCase.descricao(_capela), isNull);
      expect(ComunidadeListaUseCase.linhaEndereco(_capela), isNull);
      expect(ComunidadeListaUseCase.linhaLocal(_capela), isNull);
    });
  });

  group('ComunidadeListaViewmodel', () {
    test(
      'o país começa no primeiro da lista (Brasil); trocar o país carrega os estados dele e limpa o filtro',
      () async {
        final viewModel = criar();
        await pumpEventQueue();
        expect(viewModel.paises?.map((p) => p.paisNome), ['Brasil', 'Portugal']);
        expect(viewModel.paisId, 76);
        expect(repository.estadosDoPais, [76]);

        await viewModel.selecionarEstado(53);
        expect(viewModel.comunidades, isNotNull);

        await viewModel.selecionarPais(620);
        expect(viewModel.paisId, 620);
        expect(viewModel.estados?.single.estaNome, 'Lisboa');
        expect(viewModel.rotuloEstado(viewModel.estados!.single), 'Lisboa', reason: 'fora do Brasil, sem a sigla');
        expect(
          (viewModel.estaId, viewModel.muniId, viewModel.municipios, viewModel.comunidades),
          (null, null, null, null),
        );
        expect(repository.chamadasPaises, 1, reason: 'os países só carregam uma vez');
      },
    );

    test('linha do local de uma comunidade fora do Brasil traz o país', () {
      const lisboa = ComunidadeLocalModel(
        comuId: 9,
        comuNome: 'Sé de Lisboa',
        muniNome: 'Lisboa',
        estaSigla: '11',
        estaNome: 'Lisboa',
        paisIso2: 'PT',
        paisNome: 'Portugal',
      );
      expect(ComunidadeListaUseCase.linhaLocal(lisboa), 'Lisboa - Lisboa · Portugal', reason: 'estado pelo nome');
    });

    test('carrega os estados ao criar; estado busca e carrega cidades; cidade filtra', () async {
      final viewModel = criar();
      await pumpEventQueue();
      expect(viewModel.estados, hasLength(2));
      expect(viewModel.comunidades, isNull);

      await viewModel.selecionarEstado(53);
      expect(viewModel.municipios?.single.muniNome, 'Brasília');
      expect(viewModel.comunidades, hasLength(2));

      await viewModel.selecionarCidade(5300108);
      expect(repository.buscas.last, (53, 5300108));

      await viewModel.selecionarEstado(52);
      expect(viewModel.muniId, isNull, reason: 'trocar o estado limpa a cidade');
      expect(viewModel.comunidades?.single.comuNome, 'Igreja Goiânia');
    });

    test('filtro trocado durante a busca: busca de novo e mostra só o atual', () async {
      final viewModel = criar();
      await pumpEventQueue();
      final espera = repository.espera = Completer<void>();
      final primeira = viewModel.selecionarEstado(53);
      await pumpEventQueue();
      final segunda = viewModel.selecionarEstado(52);
      espera.complete();
      await Future.wait([primeira, segunda]);
      await pumpEventQueue();

      expect(repository.buscas.last, (52, null));
      expect(viewModel.comunidades?.single.comuNome, 'Igreja Goiânia');
    });
  });

  group('ComunidadeListaView', () {
    testWidgets('sem estado pede para selecionar; ao escolher, lista com ícone do tipo e endereço', (tester) async {
      await montar(tester, criar());
      expect(find.text('encontrarComunidades'), findsOneWidget);
      expect(find.text('selecioneEstado'), findsOneWidget);
      expect(repository.buscas, isEmpty);

      await escolher(tester, 'estado', 'DF · Distrito Federal');

      expect(find.text('paróquia Matriz'), findsOneWidget);
      expect(find.text('Paróquia · Católica'), findsOneWidget);
      expect(find.text('Quadra 10, 6 - Lote 2'), findsOneWidget);
      expect(find.text('Sobradinho · Brasília - DF'), findsOneWidget);
      expect(find.text('Capela'), findsOneWidget);

      Icon iconeDoCard(String nome) => tester.widget<Icon>(
        find.descendant(
          of: find.ancestor(of: find.text(nome), matching: find.byType(Card)),
          matching: find.descendant(of: find.byType(CircleAvatar), matching: find.byType(Icon)),
        ),
      );
      expect(iconeDoCard('paróquia Matriz').icon, IconsMap.mdiIcons['home-group']);
      expect(iconeDoCard('Capela').icon, IconsMap.mdiIcons['church'], reason: 'ícone fora do mapa usa o padrão');
    });

    testWidgets('cidade filtra; "todas as cidades" volta a listar o estado', (tester) async {
      await montar(tester, criar());
      await escolher(tester, 'estado', 'GO · Goiás');
      await escolher(tester, 'municipio', 'Goiânia');
      expect(repository.buscas.last, (52, 5208707));
      expect(find.text('Igreja Goiânia'), findsOneWidget);

      await escolher(tester, 'municipio', 'todasAsCidades');
      expect(repository.buscas.last, (52, null));
    });

    testWidgets('sem comunidades no local mostra a mensagem', (tester) async {
      repository.porEstado.remove(52);
      await montar(tester, criar());
      await escolher(tester, 'estado', 'GO · Goiás');
      expect(find.text('nenhumaComunidadeNoLocal'), findsOneWidget);
    });

    testWidgets('erro na primeira busca mostra tentar novamente', (tester) async {
      repository.erroBusca = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      expect(find.text('erroGeralApi'), findsOneWidget);

      repository.erroBusca = null;
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('Capela'), findsOneWidget);
    });

    testWidgets('tocar na comunidade abre o detalhe com membros, endereços, contatos e liderança', (tester) async {
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      final dialog = find.byType(DialogBottomSheetMainBody);
      expect(find.descendant(of: dialog, matching: find.text('paróquia Matriz')), findsOneWidget);
      expect(find.descendant(of: dialog, matching: find.text('Paróquia · Católica')), findsOneWidget);
      expect(find.text('membrosAtivos: 2'), findsOneWidget);
      expect(find.text('Quadra 10, 6'), findsOneWidget);
      expect(find.text('CEP 73252-200'.replaceFirst('CEP', 'cep')), findsOneWidget);
      expect(find.text('(61) 99999-4444'), findsOneWidget);
      expect(find.text('Padre João'), findsOneWidget);
      expect(find.text('Pároco'), findsOneWidget);

      await tester.tap(find.text('(61) 99999-4444'));
      await tester.pumpAndSettle();
      expect(abertos.single.toString(), 'https://wa.me/5561999994444');

      await tester.tap(find.text('Quadra 10, 6'));
      await tester.pumpAndSettle();
      expect(abertos.last.host, 'www.google.com', reason: 'tocar no endereço abre o mapa');
      expect(abertos.last.queryParameters['query'], 'Quadra 10, 6, Sobradinho, Brasília - DF, 73252-200, Brasil');
      expect(find.byKey(const Key('eventosComunidade')), findsOneWidget, reason: 'atalho para a agenda');

      await tester.ensureVisible(find.text('fechar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fechar'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
    });

    testWidgets('detalhe mostra as imagens; trocar a capa busca a lista de novo', (tester) async {
      await montar(
        tester,
        criar(),
        criarImagens: (comuId) => ComunidadeImagemViewmodel(
          comunidadeImagemUseCase: ComunidadeImagemUseCase(comunidadeImagemRepository: _FakeImagemRepository()),
          comuId: comuId,
        ),
      );
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();
      final buscas = repository.buscas.length;

      await tester.ensureVisible(find.byKey(const ValueKey('comunidadeImagemMenu5')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('comunidadeImagemMenu5')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('eventoDefinirCapa'));
      await tester.pumpAndSettle();
      expect(repository.buscas, hasLength(buscas + 1));
      expect(find.byKey(const ValueKey('comunidadeImagem5')), findsOneWidget, reason: 'o detalhe continua aberto');
    });

    test('participação: criador, membro ativo, último pedido pendente/recusado e livre', () async {
      const membros = [
        ComunidadeUsuarioModel(cusuId: 1, comuId: 1, usuaId: _eu),
        ComunidadeUsuarioModel(cusuId: 2, comuId: 1, usuaId: 4, cusuAtivo: false),
      ];
      Participacao situacao({
        List<ComunidadeUsuarioModel> m = const [],
        List<ComunidadeSolicitacaoModel> p = const [],
      }) => ComunidadeListaUseCase.situacaoDe(comuId: 1, eu: _eu, membros: m, pedidos: p);

      expect(situacao(m: membros).situacao, ParticipacaoSituacao.membro);
      expect(
        ComunidadeListaUseCase.situacaoDe(comuId: 1, eu: 4, membros: membros, pedidos: const []).situacao,
        ParticipacaoSituacao.livre,
        reason: 'vínculo inativo não conta',
      );
      final recusadoDepoisPendente = [
        const ComunidadeSolicitacaoModel(csolId: 1, comuId: 1, usuaId: _eu, situacao: SolicitacaoSituacao.recusada),
        const ComunidadeSolicitacaoModel(csolId: 2, comuId: 1, usuaId: _eu),
        const ComunidadeSolicitacaoModel(csolId: 3, comuId: 2, usuaId: _eu, situacao: SolicitacaoSituacao.recusada),
      ];
      expect(situacao(p: recusadoDepoisPendente), (situacao: ParticipacaoSituacao.pendente, csolId: 2));
      expect(
        situacao(
          p: [
            const ComunidadeSolicitacaoModel(csolId: 5, comuId: 1, usuaId: _eu, situacao: SolicitacaoSituacao.recusada),
          ],
        ).situacao,
        ParticipacaoSituacao.recusada,
      );
      expect(
        situacao(
          p: [
            const ComunidadeSolicitacaoModel(csolId: 5, comuId: 1, usuaId: _eu, situacao: SolicitacaoSituacao.aprovada),
          ],
        ).situacao,
        ParticipacaoSituacao.livre,
        reason: 'aprovado e depois removido pode pedir de novo',
      );

      final criador = await criarUseCase().participacao(
        const ComunidadeLocalModel(comuId: 1, comuNome: 'X', usuaId: _eu, muniId: 1, estaId: 1),
      );
      expect((criador as Ok<Participacao>).value.situacao, ParticipacaoSituacao.criador);
    });

    test('solicitar: mensagem limpa, vazia vai nula e longa é recusada', () async {
      final useCase = criarUseCase();
      await useCase.solicitar(1, '  Oi!  ');
      await useCase.solicitar(2, '   ');
      expect(repository.solicitados, [(1, 'Oi!'), (2, null)]);

      final longa = await useCase.solicitar(1, 'x' * (ComunidadeListaUseCase.kMensagemMax + 1));
      expect(((longa as Error).error as HandledException).message, 'mensagemMuitoLonga');
      expect(repository.solicitados, hasLength(2));
    });

    testWidgets('detalhe: pedir para entrar com mensagem e depois desistir', (tester) async {
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('pedirParaEntrar')));
      await tester.tap(find.byKey(const ValueKey('pedirParaEntrar')));
      await tester.pumpAndSettle();
      expect(find.text('pedidoEntradaExplicacao'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('mensagemPedido')), 'Moro perto.');
      await tester.tap(find.byKey(const ValueKey('enviarPedido')));
      await tester.pumpAndSettle();

      expect(repository.solicitados, [(1, 'Moro perto.')]);
      expect(find.text('solicitacaoEnviada'), findsOneWidget);
      expect(find.text('pedidoEnviadoAguardando'), findsOneWidget);
      expect(find.byKey(const ValueKey('pedirParaEntrar')), findsNothing);

      await tester.ensureVisible(find.byKey(const ValueKey('desistirDoPedido')));
      await tester.tap(find.byKey(const ValueKey('desistirDoPedido')));
      await tester.pumpAndSettle();
      expect(repository.cancelados, [70]);
      expect(find.text('solicitacaoCancelada'), findsOneWidget);
      expect(find.byKey(const ValueKey('pedirParaEntrar')), findsOneWidget);
    });

    testWidgets('detalhe: erro ao pedir (ex.: moderação) aparece no sheet, que continua aberto', (tester) async {
      repository.erroSolicitar = HttpServiceException(message: 'textoNaoPermitido', code: 400);
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('pedirParaEntrar')));
      await tester.tap(find.byKey(const ValueKey('pedirParaEntrar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('enviarPedido')));
      await tester.pumpAndSettle();
      expect(repository.solicitados, [(1, null)]);
      expect(find.text('textoNaoPermitido'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byKey(const ValueKey('mensagemPedido')), findsOneWidget, reason: 'o sheet não fechou');

      await tester.tap(find.text('cancelar'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pedirParaEntrar')), findsOneWidget, reason: 'continua podendo pedir');
    });

    testWidgets('detalhe: enviar mensagem a uma pessoa da liderança (não a si mesmo)', (tester) async {
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('mensagemLideranca1')), findsOneWidget);
      expect(find.byKey(const ValueKey('mensagemLideranca2')), findsOneWidget);
      expect(find.byKey(const ValueKey('mensagemLideranca3')), findsNothing, reason: 'Ana é o usuário logado');

      await tester.ensureVisible(find.byKey(const ValueKey('mensagemLideranca1')));
      await tester.tap(find.byKey(const ValueKey('mensagemLideranca1')));
      await tester.pumpAndSettle();
      expect(find.text('mensagemLiderancaExplicacao'), findsOneWidget);
      expect(find.text('Pároco · paróquia Matriz'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('enviarMensagemLideranca')));
      await tester.pumpAndSettle();
      expect(find.text('mensagemObrigatoria'), findsOneWidget);
      expect(repository.mensagens, isEmpty);

      await tester.enterText(find.byKey(const ValueKey('mensagemLideranca')), '  Quero ajudar na pastoral.  ');
      await tester.tap(find.byKey(const ValueKey('enviarMensagemLideranca')));
      await tester.pumpAndSettle();
      expect(repository.mensagens, [(1, 'Quero ajudar na pastoral.')]);
      // confirmação no próprio sheet (SnackBar ficaria atrás do detalhe)
      expect(find.byKey(const ValueKey('mensagemLiderancaConfirmacao')), findsOneWidget);
      expect(find.text('mensagemLiderancaEnviada'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fecharMensagemLideranca')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mensagemLideranca')), findsNothing);
      expect(find.text('paróquia Matriz'), findsWidgets, reason: 'volta ao detalhe');
    });

    testWidgets('detalhe: recusa da moderação aparece no sheet, que continua aberto para corrigir', (tester) async {
      repository.erroMensagem = HttpServiceException(message: 'textoNaoPermitido', code: 400);
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('mensagemLideranca2')));
      await tester.tap(find.byKey(const ValueKey('mensagemLideranca2')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('mensagemLideranca')), 'Oi');
      await tester.tap(find.byKey(const ValueKey('enviarMensagemLideranca')));
      await tester.pumpAndSettle();
      expect(repository.mensagens, [(2, 'Oi')]);
      expect(find.text('textoNaoPermitido'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byKey(const ValueKey('mensagemLideranca')), findsOneWidget, reason: 'o sheet não fechou');

      // corrige e envia
      repository.erroMensagem = null;
      await tester.enterText(find.byKey(const ValueKey('mensagemLideranca')), 'Olá, tudo bem?');
      await tester.tap(find.byKey(const ValueKey('enviarMensagemLideranca')));
      await tester.pumpAndSettle();
      expect(repository.mensagens.last, (2, 'Olá, tudo bem?'));
      expect(find.byKey(const ValueKey('mensagemLiderancaConfirmacao')), findsOneWidget);
    });

    test('liderança: cargo pela sequência (sem sequência depois), depois nome do cargo; sem cargo por último', () {
      ComunidadeHumanogramaModel p(String nome, {String? cargo, int? seq}) =>
          ComunidadeHumanogramaModel(comuId: 1, usuaId: 1, udetNome: nome, chcaCargo: cargo, chcaSeq: seq);
      final ordem = ComunidadeListaUseCase.ordenarLideranca([
        p('Sem cargo'),
        p('Tesoureiro', cargo: 'Tesoureiro'),
        p('Aux', cargo: 'Auxiliar'),
        p('Vigário', cargo: 'Vigário', seq: 2),
        p('Pároco', cargo: 'Pároco', seq: 1),
        p('Bia', cargo: 'Coordenador', seq: 2),
      ]);
      expect(ordem.map((x) => x.nome), ['Pároco', 'Bia', 'Vigário', 'Aux', 'Tesoureiro', 'Sem cargo']);
    });

    test('hierarquia: cada pessoa abaixo do superior, irmãos por cargo e nome, ciclo não trava', () {
      ComunidadeHumanogramaModel p(int id, String nome, {int? superior, String? cargo}) => ComunidadeHumanogramaModel(
        chumId: id,
        comuId: 1,
        comuParentId: superior,
        usuaId: id,
        udetNome: nome,
        chcaCargo: cargo,
      );
      final lista = [
        p(4, 'Zeca', superior: 1),
        p(1, 'Padre João', cargo: 'Pároco'),
        p(2, 'Ana', superior: 1, cargo: 'Coordenadora'),
        p(3, 'Bia', superior: 2),
        p(5, 'Fora', superior: 99), // superior de fora: vai para o topo
      ];
      expect(ComunidadeListaUseCase.hierarquia(lista).map((n) => '${n.nivel}:${n.pessoa.nome}'), [
        '0:Padre João',
        '1:Ana',
        '2:Bia',
        '1:Zeca',
        '0:Fora',
      ]);
      // dados das linhas de ligação: Padre João → Ana → Bia, e Zeca (último abaixo do Padre João)
      final linhas = {
        for (final n in ComunidadeListaUseCase.hierarquia(lista))
          n.pessoa.nome: 'último ${n.ultimo}, subordinados ${n.temSubordinados}, linhas ${n.linhas}',
      };
      expect(linhas['Padre João'], 'último false, subordinados true, linhas []');
      expect(linhas['Ana'], 'último false, subordinados true, linhas []', reason: 'Zeca vem depois dela');
      expect(
        linhas['Bia'],
        'último true, subordinados false, linhas [true]',
        reason: 'a linha do nível 1 segue até o Zeca',
      );
      expect(linhas['Zeca'], 'último true, subordinados false, linhas []');
      expect(linhas['Fora'], 'último true, subordinados false, linhas []');
      expect(ComunidadeListaUseCase.abaixoDe(lista, 1), {2, 3, 4});
      expect(ComunidadeListaUseCase.abaixoDe(lista, 3), isEmpty);

      final ciclo = ComunidadeListaUseCase.hierarquia([p(1, 'A', superior: 2), p(2, 'B', superior: 1)]);
      expect(ciclo.map((n) => n.pessoa.chumId).toSet(), {1, 2}, reason: 'ninguém some nem se repete');
      expect(ciclo, hasLength(2));
    });

    test('use case: recolher esconde os descendentes e conta só os subordinados diretos', () {
      ComunidadeHumanogramaModel p(int id, String nome, {int? superior}) =>
          ComunidadeHumanogramaModel(chumId: id, comuId: 1, comuParentId: superior, usuaId: id, udetNome: nome);
      final estrutura = ComunidadeListaUseCase.hierarquia([
        p(1, 'Padre João'),
        p(2, 'Ana', superior: 1),
        p(3, 'Bia', superior: 2),
        p(4, 'Zeca', superior: 1),
        p(5, 'Fora'),
      ]);
      expect(ComunidadeListaUseCase.subordinadosDiretos(estrutura), {1: 2, 2: 1});
      expect(ComunidadeListaUseCase.visiveis(estrutura, {}), estrutura);

      String nomes(Set<int> recolhidos) => ComunidadeListaUseCase.visiveis(
        estrutura,
        recolhidos,
      ).map((n) => '${n.pessoa.nome}${n.temSubordinados ? '+' : ''}').join(', ');
      expect(nomes({2}), 'Fora, Padre João+, Ana, Zeca', reason: 'Ana recolhida: sem linha para baixo');
      expect(nomes({1}), 'Fora, Padre João');
      expect(nomes({1, 2}), 'Fora, Padre João');
    });

    testWidgets('detalhe: liderança na estrutura hierárquica, subordinado recuado', (tester) async {
      repository.lideranca = const [
        ComunidadeHumanogramaModel(chumId: 1, comuId: 1, usuaId: 11, udetNome: 'Padre João', chcaCargo: 'Pároco'),
        ComunidadeHumanogramaModel(chumId: 2, comuId: 1, comuParentId: 1, usuaId: 12, udetNome: 'Zeca'),
      ];
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      final joao = tester.getTopLeft(find.textContaining('Padre João'));
      final zeca = tester.getTopLeft(find.textContaining('Zeca'));
      expect(zeca.dy, greaterThan(joao.dy));
      expect(zeca.dx, greaterThan(joao.dx));
      expect(find.byType(LigacaoHierarquia), findsNWidgets(2), reason: 'cada pessoa com a ligação ao superior');

      // mesmo visual da aba "Liderança": recolher esconde o subordinado e mostra a quantidade
      final botao = find.byKey(const ValueKey('recolherLideranca1'));
      expect(find.descendant(of: botao, matching: find.text('1')), findsOneWidget);
      expect(find.byKey(const ValueKey('recolherLideranca2')), findsNothing, reason: 'sem subordinados');
      await tester.ensureVisible(botao);
      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(find.textContaining('Zeca'), findsNothing);
      expect(find.byTooltip('expandir'), findsOneWidget);
      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(find.textContaining('Zeca'), findsOneWidget);
    });

    test('mensagem à liderança: validação e quem pode receber', () async {
      final useCase = criarUseCase();
      const lider = ComunidadeHumanogramaModel(chumId: 1, comuId: 1, usuaId: 11);
      expect(useCase.podeEnviarMensagem(lider), isTrue);
      expect(useCase.podeEnviarMensagem(const ComunidadeHumanogramaModel(chumId: 3, comuId: 1, usuaId: _eu)), isFalse);
      expect(useCase.podeEnviarMensagem(const ComunidadeHumanogramaModel(comuId: 1, usuaId: 11)), isFalse);

      expect(ComunidadeListaUseCase.validarMensagemLideranca('  '), 'mensagemObrigatoria');
      expect(
        ComunidadeListaUseCase.validarMensagemLideranca('x' * (ComunidadeListaUseCase.kMensagemLiderancaMax + 1)),
        'mensagemMuitoLonga',
      );
      final vazia = await useCase.enviarMensagemLideranca(lider, ' ');
      expect(((vazia as Error).error as HandledException).message, 'mensagemObrigatoria');
      expect(repository.mensagens, isEmpty);
      await useCase.enviarMensagemLideranca(lider, ' Olá ');
      expect(repository.mensagens, [(1, 'Olá')]);
    });

    testWidgets('detalhe: seção vazia e seção que falhou têm mensagem própria', (tester) async {
      repository.erroContatos = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      await tester.tap(find.text('Capela'));
      await tester.pumpAndSettle();

      expect(find.text('nenhumEnderecoCadastrado'), findsOneWidget);
      expect(find.text('naoFoiPossivelCarregar'), findsOneWidget, reason: 'contatos falharam');
      expect(find.text('nenhumaLiderancaCadastrada'), findsOneWidget);
      expect(find.text('membrosAtivos: 0'), findsOneWidget);
    });

    testWidgets('erro numa atualização mantém a lista e mostra SnackBar', (tester) async {
      await montar(tester, criar());
      await escolher(tester, 'estado', 'DF · Distrito Federal');
      repository.erroBusca = HttpServiceException(message: 'erroGeralApi', code: 500);
      await tester.tap(find.byTooltip('atualizar'));
      await tester.pumpAndSettle();

      expect(find.text('Capela'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'erroGeralApi'), findsOneWidget);
    });
  });

  group('ComunidadeParticipoView', () {
    /// Comunidade sem endereço: a API devolve município e estado nulos.
    const semEndereco = ComunidadeLocalModel(comuId: 4, comuNome: 'Grupo de oração');

    ComunidadeParticipoViewmodel criarParticipo({int eu = 3}) => ComunidadeParticipoViewmodel(
      comunidadeParticipoUseCase: ComunidadeParticipoUseCase(comunidadeListaRepository: repository),
      detalhe: ComunidadeListaViewmodel(
        comunidadeListaUseCase: ComunidadeListaUseCase(usuarioLogado: () => eu, comunidadeListaRepository: repository),
        carregarEstados: false,
      ),
    );

    Future<void> montarParticipo(WidgetTester tester, ComunidadeParticipoViewmodel viewModel) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          home: ComunidadeParticipoView(viewModel: viewModel),
        ),
      );
      await tester.pumpAndSettle();
    }

    test('fromJson aceita comunidade sem endereço (município e estado nulos)', () {
      final c = ComunidadeLocalModel.fromJson({'comuId': 4, 'comuNome': 'Grupo', 'muniId': null, 'estaId': null});
      expect((c.comuId, c.muniId, c.estaId), (4, null, null));
    });

    test('use case ordena pelo nome; 404 vira lista vazia; outro erro passa adiante', () async {
      final useCase = ComunidadeParticipoUseCase(comunidadeListaRepository: repository);
      repository.participa = const [_matriz, semEndereco, _capela];
      expect((await useCase.comunidades() as Ok<List<ComunidadeLocalModel>>).value.map((c) => c.comuNome), [
        'Capela',
        'Grupo de oração',
        'paróquia Matriz',
      ]);

      repository.erroParticipo = HttpServiceException(message: 'registroNaoEncontrado', code: 404);
      expect((await useCase.comunidades() as Ok<List<ComunidadeLocalModel>>).value, isEmpty);

      repository.erroParticipo = HttpServiceException(message: 'erroGeralApi', code: 500);
      expect(await useCase.comunidades(), isA<Error<List<ComunidadeLocalModel>>>());
    });

    testWidgets('lista as comunidades que participo, sem carregar estados', (tester) async {
      repository.participa = const [_matriz, semEndereco];
      await montarParticipo(tester, criarParticipo());

      expect(find.text('comunidadesQueParticipo'), findsOneWidget);
      expect(find.text('paróquia Matriz'), findsOneWidget);
      expect(find.text('Paróquia · Católica'), findsOneWidget);
      expect(find.text('Quadra 10, 6 - Lote 2'), findsOneWidget);
      expect(find.text('Grupo de oração'), findsOneWidget);
      expect(repository.chamadasEstados, 0, reason: 'o detalhe não precisa do filtro de estados');
    });

    testWidgets('tocar abre o detalhe completo, com a participação do usuário', (tester) async {
      repository.participa = const [_matriz];
      await montarParticipo(tester, criarParticipo());
      await tester.tap(find.text('paróquia Matriz'));
      await tester.pumpAndSettle();

      final dialog = find.byType(DialogBottomSheetMainBody);
      expect(find.descendant(of: dialog, matching: find.text('paróquia Matriz')), findsOneWidget);
      expect(find.text('membrosAtivos: 2'), findsOneWidget);
      expect(find.text('(61) 99999-4444'), findsOneWidget);
      expect(find.text('Padre João'), findsOneWidget);
      expect(find.text('Pároco'), findsOneWidget);
      expect(find.text('voceParticipaComunidade'), findsOneWidget);
    });

    testWidgets('sem comunidades mostra a mensagem', (tester) async {
      await montarParticipo(tester, criarParticipo());
      expect(find.text('nenhumaComunidadeParticipo'), findsOneWidget);
    });

    testWidgets('erro no primeiro carregamento mostra tentar novamente', (tester) async {
      repository.erroParticipo = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montarParticipo(tester, criarParticipo());
      expect(find.text('erroGeralApi'), findsOneWidget);

      repository
        ..erroParticipo = null
        ..participa = const [_capela];
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('Capela'), findsOneWidget);
    });

    testWidgets('erro numa atualização mantém a lista e mostra SnackBar', (tester) async {
      repository.participa = const [_capela];
      await montarParticipo(tester, criarParticipo());
      repository.erroParticipo = HttpServiceException(message: 'erroGeralApi', code: 500);
      await tester.tap(find.byTooltip('atualizar'));
      await tester.pumpAndSettle();

      expect(find.text('Capela'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'erroGeralApi'), findsOneWidget);
      expect(repository.chamadasParticipo, 2);
    });
  });

  group('Detalhe: ações clicáveis', () {
    const completa = ComunidadeLocalModel(comuId: 5, comuNome: 'Matriz completa');

    late List<String> copiados;
    setUp(() {
      copiados = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copiados.add((call.arguments as Map)['text'] as String);
          return null;
        },
      );
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    test('cada campo tem a ação certa', () {
      expect(ComunidadeContatoUseCase.acao(ContatoCampo.telefonePrincipal), ContatoAcao.ligar);
      expect(ComunidadeContatoUseCase.acao(ContatoCampo.celular), ContatoAcao.ligar);
      expect(ComunidadeContatoUseCase.acao(ContatoCampo.whatsapp), ContatoAcao.whatsapp);
      expect(ComunidadeContatoUseCase.acao(ContatoCampo.email), ContatoAcao.email);
      for (final campo in [ContatoCampo.site, ContatoCampo.instagram, ContatoCampo.discord]) {
        expect(ComunidadeContatoUseCase.acao(campo), ContatoAcao.link);
      }
    });

    test('endereço completo numa linha (cópia e mapa)', () {
      const endereco = ComunidadeEnderecoModel(
        cendId: 1,
        comuId: 1,
        cendCep: '73252200',
        cendLogradouro: 'Quadra 10',
        cendNumero: '6',
        cendBairro: 'Sobradinho',
        muniId: 5300108,
        muniNome: 'Brasília',
        estaSigla: 'DF',
      );
      expect(
        ComunidadeEnderecoUseCase.enderecoCompleto(endereco),
        'Quadra 10, 6, Sobradinho, Brasília - DF, 73252-200',
      );
    });

    Future<void> abrirDetalhe(WidgetTester tester, ComunidadeLocalModel comunidade) async {
      repository.participa = [comunidade];
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          home: ComunidadeParticipoView(
            viewModel: ComunidadeParticipoViewmodel(
              comunidadeParticipoUseCase: ComunidadeParticipoUseCase(comunidadeListaRepository: repository),
              detalhe: ComunidadeListaViewmodel(comunidadeListaUseCase: criarUseCase(), carregarEstados: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(comunidade.comuNome));
      await tester.pumpAndSettle();
    }

    Future<void> tocar(WidgetTester tester, Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    testWidgets('telefone, WhatsApp, e-mail, site e rede social têm botão de ação com tooltip', (tester) async {
      await abrirDetalhe(tester, completa);

      expect(find.byTooltip('ligar'), findsOneWidget);
      expect(find.byTooltip('abrirWhatsapp'), findsOneWidget);
      expect(find.byTooltip('enviarEmail'), findsOneWidget);
      expect(find.byTooltip('abrirLink'), findsNWidgets(2), reason: 'site e Instagram');

      await tocar(tester, find.byKey(const ValueKey('acaoContato5_telefonePrincipal')));
      await tocar(tester, find.byKey(const ValueKey('acaoContato5_whatsapp')));
      await tocar(tester, find.byKey(const ValueKey('acaoContato5_email')));
      await tocar(tester, find.byKey(const ValueKey('acaoContato5_site')));
      await tocar(tester, find.byKey(const ValueKey('acaoContato5_instagram')));
      expect(abertos.map((u) => u.toString()), [
        'tel:6133334444',
        'https://wa.me/5561999994444',
        'mailto:contato@matriz.org',
        'https://matriz.org',
        'https://instagram.com/matriz',
      ]);
    });

    testWidgets('tocar no valor do contato também abre', (tester) async {
      await abrirDetalhe(tester, completa);
      await tocar(tester, find.text('contato@matriz.org'));
      expect(abertos.single.toString(), 'mailto:contato@matriz.org');
    });

    testWidgets('copiar contato pelo botão e pelo toque longo', (tester) async {
      await abrirDetalhe(tester, completa);

      await tocar(tester, find.byKey(const ValueKey('copiarContato5_telefonePrincipal')));
      expect(copiados, ['(61) 3333-4444']);
      expect(find.widgetWithText(SnackBar, 'copiadoAreaTransferencia'), findsOneWidget);

      await tester.longPress(find.text('contato@matriz.org'));
      await tester.pumpAndSettle();
      expect(copiados.last, 'contato@matriz.org');
      expect(abertos, isEmpty, reason: 'copiar não abre o contato');
    });

    testWidgets('endereço: botão de mapa abre e botão copiar copia a linha completa', (tester) async {
      await abrirDetalhe(tester, _matriz);

      expect(find.byTooltip('abrirNoMapa'), findsOneWidget);
      await tocar(tester, find.byKey(const ValueKey('mapaEndereco1')));
      expect(abertos.single.host, 'www.google.com');

      await tocar(tester, find.byKey(const ValueKey('copiarEndereco1')));
      expect(copiados, ['Quadra 10, 6, Sobradinho, Brasília - DF, 73252-200']);
    });
  });
}
