import 'dart:async';

import 'package:app/config/icons_map.dart';
import 'package:app/data/model/comunidade/comunidade_contato_model.dart';
import 'package:app/data/model/comunidade/comunidade_endereco_model.dart';
import 'package:app/data/model/comunidade/comunidade_humanograma_model.dart';
import 'package:app/data/model/comunidade/comunidade_local_model.dart';
import 'package:app/data/model/comunidade/comunidade_solicitacao_model.dart';
import 'package:app/data/model/comunidade/comunidade_usuario_model.dart';
import 'package:app/data/model/localidade/estado_model.dart';
import 'package:app/data/model/localidade/municipio_model.dart';
import 'package:app/features/comunidade/comunidade_contato/use_case/comunidade_contato_usecase.dart';
import 'package:app/features/comunidade/comunidade_lista/repository/comunidade_lista_repository.dart';
import 'package:app/features/comunidade/comunidade_lista/ui/comunidade_lista_view.dart';
import 'package:app/features/comunidade/comunidade_lista/ui/comunidade_lista_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_lista/use_case/comunidade_lista_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show DialogBottomSheetMainBody;
import 'package:flutter/foundation.dart';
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
    ]);
  }

  @override
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId) async {
    if (comuId != 1) return Result.error(HttpServiceException(message: 'registroNaoEncontrado'));
    return const Result.ok([
      ComunidadeHumanogramaModel(chumId: 2, comuId: 1, chumNome: 'Zeca', chcaCargo: 'Tesoureiro'),
      ComunidadeHumanogramaModel(chumId: 3, comuId: 1, chumNome: 'Ana'),
      ComunidadeHumanogramaModel(chumId: 1, comuId: 1, chumNome: 'Padre João', chcaCargo: 'Pároco'),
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

  @override
  Future<Result<void>> cancelarSolicitacao(int csolId) async {
    cancelados.add(csolId);
    minhas.removeWhere((p) => p.csolId == csolId);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<EstadoModel>>> estados() async {
    chamadasEstados++;
    return const Result.ok([
      EstadoModel(estaId: 53, estaNome: 'Distrito Federal', estaSigla: 'DF'),
      EstadoModel(estaId: 52, estaNome: 'Goiás', estaSigla: 'GO'),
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

  Future<void> montar(WidgetTester tester, ComunidadeListaViewmodel viewModel) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: ComunidadeListaView(viewModel: viewModel),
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

    test('estados e municípios ficam em cache', () async {
      final useCase = criarUseCase();
      await useCase.estados();
      await useCase.estados();
      await useCase.municipios(53);
      await useCase.municipios(53);
      expect(repository.chamadasEstados, 1);
      expect(repository.chamadasMunicipios, [53]);
    });

    test('detalhe: membros ativos, contatos com campo, liderança por cargo; falha e 404 por seção', () async {
      final useCase = criarUseCase();
      final detalhe = await useCase.detalhe(1);
      expect(detalhe.membrosAtivos, 2);
      expect(detalhe.enderecos, hasLength(1));
      expect(detalhe.contatos?.single.cconId, 1, reason: 'contato sem campo preenchido sai');
      expect(detalhe.lideranca?.map((p) => p.chumNome), ['Padre João', 'Zeca', 'Ana'], reason: 'sem cargo por último');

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
      expect(find.text('Pároco: Padre João'), findsOneWidget);

      await tester.tap(find.text('(61) 99999-4444'));
      await tester.pumpAndSettle();
      expect(abertos.single.toString(), 'https://wa.me/5561999994444');

      await tester.tap(find.text('Quadra 10, 6'));
      await tester.pumpAndSettle();
      expect(abertos.last.host, 'www.google.com', reason: 'tocar no endereço abre o mapa');
      expect(abertos.last.queryParameters['query'], 'Quadra 10, 6, Sobradinho, Brasília - DF, 73252-200, Brasil');

      await tester.tap(find.text('fechar'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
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

    testWidgets('detalhe: erro ao pedir aparece em SnackBar', (tester) async {
      repository.erroSolicitar = HttpServiceException(message: 'solicitacaoJaEnviada', code: 409);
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
      expect(find.text('solicitacaoJaEnviada'), findsOneWidget);
      expect(find.byKey(const ValueKey('pedirParaEntrar')), findsOneWidget, reason: 'continua podendo pedir');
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
}
