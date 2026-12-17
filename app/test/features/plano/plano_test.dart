import 'dart:async';

import 'package:app/config/aviso_plano.dart';
import 'package:app/data/model/plano/plano_model.dart';
import 'package:app/features/plano/loja/loja_assinaturas.dart';
import 'package:app/features/plano/repository/plano_repository.dart';
import 'package:app/features/plano/ui/plano_view.dart';
import 'package:app/features/plano/ui/plano_viewmodel.dart';
import 'package:app/features/plano/use_case/plano_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

const conta = '0b7f5d3a-1c2e-4f6a-8b9c-0d1e2f3a4b5c';
const contaComunidade = '9e8d7c6b-5a4f-4e3d-8c2b-1a0f9e8d7c6b';

const mensal = PlanoProdutoModel(
  loja: kPlanoLojaGoogle,
  produto: 'revelata_premium',
  planoBase: 'mensal',
  periodo: kPlanoPeriodoMensal,
);
const anual = PlanoProdutoModel(
  loja: kPlanoLojaGoogle,
  produto: 'revelata_premium',
  planoBase: 'anual',
  periodo: kPlanoPeriodoAnual,
);
const comunidadeMensal = PlanoProdutoModel(
  loja: kPlanoLojaGoogle,
  produto: 'revelata_comunidade',
  planoBase: 'mensal',
  periodo: kPlanoPeriodoMensal,
);

const gratis = PlanoModel(planId: 1, codigo: kPlanoGratis, nome: 'Grátis', padrao: true);
// anual antes do mensal, para conferir a ordem das opções
const premium = PlanoModel(
  planId: 2,
  codigo: kPlanoPremium,
  nome: 'Premium',
  produtos: [anual, mensal],
  limites: [PlanoLimiteModel(recurso: 'anotacoes')],
);
const comunidadeGratis = PlanoModel(
  planId: 4,
  codigo: kPlanoComunidadeGratis,
  nome: 'Comunidade Grátis',
  tipo: kPlanoTipoComunidade,
  padrao: true,
);
const comunidadePremium = PlanoModel(
  planId: 5,
  codigo: kPlanoComunidadePremium,
  nome: 'Comunidade Premium',
  tipo: kPlanoTipoComunidade,
  produtos: [comunidadeMensal],
);

PlanoVigenteModel planoVigente({String codigo = kPlanoGratis, String? loja, DateTime? fim, bool renovacao = false}) =>
    PlanoVigenteModel(
      codigo: codigo,
      nome: codigo,
      loja: loja,
      situacao: loja == null ? null : 'ativa',
      fim: fim,
      renovacao: renovacao,
      contaLoja: conta,
      limites: const [
        PlanoLimiteModel(recurso: 'anotacoes', limite: 100, uso: 99),
        PlanoLimiteModel(recurso: 'tags', limite: 5, uso: 5),
        PlanoLimiteModel(recurso: 'versoesOffline', limite: 1),
      ],
    );

PlanoVigenteModel planoComunidade({String codigo = kPlanoComunidadeGratis, String? loja, bool dono = true}) =>
    PlanoVigenteModel(
      codigo: codigo,
      nome: codigo,
      loja: loja,
      situacao: loja == null ? null : 'ativa',
      contaLoja: dono ? contaComunidade : null,
      comuId: 7,
      comuNome: 'Igreja Central',
      dono: dono,
      limites: const [
        PlanoLimiteModel(recurso: 'membros', limite: 50, uso: 50),
        PlanoLimiteModel(recurso: 'lideranca', limite: 10, uso: 3),
      ],
    );

/// A API dos planos em memória: [registros] guarda as compras enviadas; [erroRegistro] faz o registro falhar;
/// [registroDaComunidade] faz a compra registrada ser do plano da comunidade.
class FakePlanoRepository implements PlanoRepository {
  PlanoVigenteModel atual = planoVigente();
  PlanoVigenteModel comunidade = planoComunidade();
  final tiposPedidos = <String>[];
  final registros = <String>[];
  Exception? erroRegistro;
  bool registroDaComunidade = false;

  @override
  Future<Result<List<PlanoModel>>> planos(String tipo) async {
    tiposPedidos.add(tipo);
    return Result.ok(tipo == kPlanoTipoComunidade ? [comunidadeGratis, comunidadePremium] : [gratis, premium]);
  }

  @override
  Future<Result<PlanoVigenteModel>> vigente() async => Result.ok(atual);

  @override
  Future<Result<PlanoVigenteModel>> vigenteComunidade(int comuId) async => Result.ok(comunidade);

  @override
  Future<Result<PlanoVigenteModel>> registrar({
    required String loja,
    required String produto,
    required String compra,
  }) async {
    registros.add('$loja:$produto:$compra');
    if (erroRegistro case final erro?) return Result.error(erro);
    if (registroDaComunidade) {
      comunidade = planoComunidade(codigo: kPlanoComunidadePremium, loja: loja);
      return Result.ok(comunidade);
    }
    atual = planoVigente(codigo: kPlanoPremium, loja: loja, fim: DateTime.utc(2027, 1, 12), renovacao: true);
    return Result.ok(atual);
  }
}

/// A loja do aparelho em memória: [compradas] e [concluidas] guardam as chamadas; [avisar] simula um aviso da loja.
class FakeLoja implements LojaAssinaturas {
  bool lojaDisponivel = true;
  final compradas = <String>[];
  final concluidas = <String>[];
  final restauradas = <String?>[];
  final _compras = StreamController<List<CompraLoja>>.broadcast();

  void avisar(CompraLoja compra) => _compras.add([compra]);

  @override
  String? get loja => kPlanoLojaGoogle;

  @override
  Future<bool> disponivel() async => lojaDisponivel;

  @override
  Future<List<ProdutoLoja>> produtos(List<PlanoProdutoModel> produtos) async => [
    for (final p in produtos)
      ProdutoLoja(produto: p, preco: p.periodo == kPlanoPeriodoAnual ? r'R$ 59,90' : r'R$ 7,90'),
  ];

  @override
  Future<bool> comprar(ProdutoLoja produto, String contaLoja) async {
    compradas.add('${produto.produto.produto}:${produto.produto.planoBase}:$contaLoja');
    return true;
  }

  @override
  Future<void> restaurar(String? contaLoja) async => restauradas.add(contaLoja);

  @override
  Stream<List<CompraLoja>> get compras => _compras.stream;

  @override
  Future<void> concluir(CompraLoja compra) async => concluidas.add(compra.compra);
}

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

CompraLoja compra(SituacaoCompra situacao, {String token = 'tok-1', String produto = 'revelata_premium'}) =>
    CompraLoja(loja: kPlanoLojaGoogle, produto: produto, compra: token, situacao: situacao);

String? erro(Result<Object?>? result) => switch (result) {
  Error(error: HandledException(:final message)) => message,
  _ => null,
};

void main() {
  late FakePlanoRepository repository;
  late FakeLoja loja;
  late PlanoUseCase useCase;
  var logado = true;

  setUp(() {
    logado = true;
    repository = FakePlanoRepository();
    loja = FakeLoja();
    useCase = PlanoUseCase(planoRepository: repository, loja: loja, logado: () => logado);
  });

  group('modelo', () {
    test('lê o plano vigente da API; limite nulo é sem limite e 0, indisponível', () {
      final v = PlanoVigenteModel.fromJson({
        'planCodigo': 'beta',
        'planNome': 'Beta',
        'passLoja': 'manual',
        'passStatus': 'ativa',
        'passFim': null,
        'contaLoja': conta,
        'limites': [
          {'recurso': 'anotacoes', 'limite': null, 'uso': 40},
          {'recurso': 'versoesOffline', 'limite': 0, 'uso': 0},
          {'recurso': 'tags', 'limite': 5, 'uso': 5},
        ],
      });
      expect(
        [v.chaveNome, v.concedido, v.assinaturaNaLoja, v.contaLoja, v.daComunidade, v.gratis],
        ['planoBeta', true, false, conta, false, false],
      );
      expect(
        [v.limite('anotacoes').ilimitado, v.limite('versoesOffline').bloqueado, v.limite('tags').esgotado],
        [true, true, true],
      );
      // recurso sem linha: sem limite
      expect(v.limite('gruposLeitura').ilimitado, isTrue);
    });

    test('lê o plano da comunidade: comunidade, dono e o nome em plano<Codigo>', () {
      final v = PlanoVigenteModel.fromJson({
        'planCodigo': 'comunidadeGratis',
        'planNome': 'Comunidade Grátis',
        'comuId': '7',
        'comuNome': 'Igreja Central',
        'dono': false,
        'limites': [
          {'recurso': 'membros', 'limite': 50, 'uso': 12},
        ],
      });
      expect(
        [v.chaveNome, v.daComunidade, v.comuId, v.dono, v.contaLoja, v.gratis],
        ['planoComunidadeGratis', true, 7, false, null, true],
      );
      expect(v.limite('membros').uso, 12);
    });
  });

  group('use case', () {
    test('vitrine: as opções da loja de cada plano, mensal antes do anual; sem loja, só os planos', () async {
      final vitrine = ((await useCase.vitrine()) as Ok<Vitrine>).value;
      expect(vitrine.opcoes.map((o) => '${o.plano.codigo}:${o.periodo}:${o.preco}'), [
        r'premium:mensal:R$ 7,90',
        r'premium:anual:R$ 59,90',
      ]);
      expect(vitrine.lojaDisponivel, isTrue);

      final daComunidade = ((await useCase.vitrine(kPlanoTipoComunidade)) as Ok<Vitrine>).value;
      expect(daComunidade.opcoes.map((o) => o.plano.codigo), [kPlanoComunidadePremium]);
      expect(repository.tiposPedidos, [kPlanoTipoUsuario, kPlanoTipoComunidade]);

      loja.lojaDisponivel = false;
      final semLoja = ((await useCase.vitrine()) as Ok<Vitrine>).value;
      expect([semLoja.planos.length, semLoja.opcoes.length, semLoja.lojaDisponivel], [2, 0, false]);
    });

    test('comprar: abre na loja com o id de loja do usuário; antes de carregar ou já assinante, não', () async {
      final opcao = ((await useCase.vitrine()) as Ok<Vitrine>).value.opcoes.first;
      expect(erro(await useCase.comprar(opcao)), 'planoNaoCarregado');

      await useCase.carregarVigente();
      expect(await useCase.comprar(opcao), isA<Ok<void>>());
      expect(loja.compradas, ['revelata_premium:mensal:$conta']);

      repository.atual = planoVigente(codigo: kPlanoPremium, loja: kPlanoLojaApple);
      await useCase.carregarVigente();
      expect(erro(await useCase.comprar(opcao)), 'assinaturaJaAtiva');
    });

    test('comprar o plano da comunidade usa o id de loja da comunidade; sem ele (não é o dono), não', () async {
      final opcao = ((await useCase.vitrine(kPlanoTipoComunidade)) as Ok<Vitrine>).value.opcoes.single;
      expect(await useCase.comprar(opcao, para: planoComunidade()), isA<Ok<void>>());
      expect(loja.compradas, ['revelata_comunidade:mensal:$contaComunidade']);

      expect(erro(await useCase.comprar(opcao, para: planoComunidade(dono: false))), 'planoNaoCarregado');
    });

    test('compra avisada pela loja: vai para a API, é concluída e o plano muda', () async {
      final eventos = <EventoCompra>[];
      useCase.eventos.listen(eventos.add);
      useCase.iniciar();
      loja.avisar(compra(SituacaoCompra.comprada));
      await pumpEventQueue();

      expect(repository.registros, ['google:revelata_premium:tok-1']);
      expect(loja.concluidas, ['tok-1']);
      expect(useCase.vigente?.codigo, kPlanoPremium);
      expect(eventos.single, isA<CompraConfirmada>().having((e) => e.restaurada, 'restaurada', false));
    });

    test('compra do plano da comunidade: concluída, não troca o plano do usuário e avisa com a comunidade', () async {
      await useCase.carregarVigente();
      final eventos = <EventoCompra>[];
      useCase.eventos.listen(eventos.add);
      repository.registroDaComunidade = true;

      await useCase.processar(compra(SituacaoCompra.comprada, produto: 'revelata_comunidade'));
      await pumpEventQueue();

      expect(loja.concluidas, ['tok-1']);
      expect(useCase.vigente?.codigo, kPlanoGratis);
      expect(eventos.single, isA<CompraConfirmada>().having((e) => e.vigente.comuId, 'comuId', 7));
    });

    test('erro da API: não conclui (a loja avisa de novo); de outra conta, conclui e avisa', () async {
      final eventos = <EventoCompra>[];
      useCase.eventos.listen(eventos.add);

      repository.erroRegistro = HttpServiceException(message: 'lojaIndisponivel', code: 503);
      await useCase.processar(compra(SituacaoCompra.restaurada));
      expect(loja.concluidas, isEmpty);

      repository.erroRegistro = HttpServiceException(message: kPlanoAssinaturaOutraConta, code: 409);
      await useCase.processar(compra(SituacaoCompra.comprada, token: 'tok-2'));
      await pumpEventQueue();
      expect(loja.concluidas, ['tok-2']);
      expect(eventos.map((e) => (e as CompraRecusada).chave), ['lojaIndisponivel', kPlanoAssinaturaOutraConta]);
    });

    test('pendente avisa; cancelada e erro só concluem; sem login espera', () async {
      final eventos = <EventoCompra>[];
      useCase.eventos.listen(eventos.add);
      await useCase.processar(compra(SituacaoCompra.pendente));
      await useCase.processar(compra(SituacaoCompra.cancelada, token: 'c'));
      await useCase.processar(compra(SituacaoCompra.erro, token: 'e'));
      logado = false;
      await useCase.processar(compra(SituacaoCompra.comprada, token: 'x'));
      await pumpEventQueue();

      expect(eventos.map((e) => e.runtimeType), [CompraPendente, CompraRecusada]);
      expect(loja.concluidas, ['c', 'e']);
      expect(repository.registros, isEmpty);
    });

    test('restaurar pede as compras à loja com o id de loja; sem loja, erro', () async {
      await useCase.carregarVigente();
      await useCase.restaurar();
      expect(loja.restauradas, [conta]);

      loja.lojaDisponivel = false;
      expect(erro(await useCase.restaurar()), 'lojaIndisponivel');
    });

    test('limiteEsgotado: pelo uso da API mais o registrado no aparelho, ou pelo uso local; limpar esquece', () async {
      // antes de carregar: a API confere ao gravar
      expect(useCase.limiteEsgotado('anotacoes'), isNull);

      await useCase.carregarVigente();
      expect(useCase.limiteEsgotado('anotacoes'), isNull);
      useCase.registrarUso('anotacoes');
      expect(useCase.limiteEsgotado('anotacoes')?.limite, 100);

      // o uso contado no aparelho manda
      expect(useCase.limiteEsgotado('tags', 4), isNull);
      expect(useCase.limiteEsgotado('tags')?.limite, 5);
      expect(useCase.limiteEsgotado('versoesOffline', 1)?.limite, 1);
      // recurso sem limite
      expect(useCase.limiteEsgotado('gruposLeitura', 1000), isNull);

      // carregar de novo zera o que foi registrado no aparelho
      await useCase.carregarVigente();
      expect(useCase.limiteEsgotado('anotacoes'), isNull);

      useCase.limpar();
      expect([useCase.vigente, useCase.limiteEsgotado('tags')], [null, null]);
    });
  });

  group('tela', () {
    void tela(WidgetTester tester) {
      tester.view.physicalSize = const Size(1200, 3200);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.reset);
    }

    Future<List<String>> abrir(WidgetTester tester, {int? comuId}) async {
      tela(tester);
      final links = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: _delegates,
          home: PlanoView(
            viewModel: PlanoViewmodel(planoUseCase: useCase, abrirLink: (url) async => links.add(url), comuId: comuId),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return links;
    }

    testWidgets('grátis: o uso de cada recurso e os preços do Premium; comprar abre a loja', (tester) async {
      await abrir(tester);
      expect(find.text('meuPlano'), findsOneWidget);
      expect(find.text('planoGratis'), findsOneWidget);
      expect(find.text('planoRecursoAnotacoes'), findsOneWidget);
      expect(find.text('planoRecursoMembros'), findsNothing);
      expect(find.text('planoPremiumDescricao'), findsOneWidget);
      expect(find.text('planoRecursoAnotacoes: planoSemLimite'), findsOneWidget);

      await tester.tap(find.text('planoPrecoAno'));
      await tester.pumpAndSettle();
      expect(loja.compradas, ['revelata_premium:anual:$conta']);

      // a loja confirma: o plano muda e a tela avisa
      useCase.iniciar();
      loja.avisar(compra(SituacaoCompra.comprada));
      await tester.pumpAndSettle();
      expect(find.text('assinaturaAtivada'), findsOneWidget);
      expect(find.text('gerenciarAssinatura'), findsOneWidget);
      expect(find.text('planoPrecoMes'), findsNothing);
    });

    testWidgets('assinante na Apple: renova em, gerenciar abre a página da App Store', (tester) async {
      repository.atual = planoVigente(
        codigo: kPlanoPremium,
        loja: kPlanoLojaApple,
        fim: DateTime(2027, 1, 12, 12),
        renovacao: true,
      );
      final links = await abrir(tester);
      expect(find.text('planoRenovaEm'), findsOneWidget);
      expect(find.text('planoSeu'), findsOneWidget);
      await tester.tap(find.text('gerenciarAssinatura'));
      expect(links, [kPlanoGerenciarApple]);
    });

    testWidgets('Beta: concedido, sem botões de compra', (tester) async {
      repository.atual = planoVigente(codigo: kPlanoBeta, loja: kPlanoLojaManual);
      await abrir(tester);
      expect(find.text('planoBeta'), findsOneWidget);
      expect(find.text('planoConcedido'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text('gerenciarAssinatura'), findsNothing);
    });

    testWidgets('sem loja no aparelho: os planos sem botões e o aviso', (tester) async {
      loja.lojaDisponivel = false;
      await abrir(tester);
      expect(find.text('planoPremiumDescricao'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text('lojaIndisponivelAqui'), findsOneWidget);
    });

    testWidgets('plano da comunidade (dono): uso de membros e liderança e a compra com o id da comunidade', (
      tester,
    ) async {
      await abrir(tester, comuId: 7);
      expect(find.text('planoDaComunidade'), findsOneWidget);
      expect(find.text('Igreja Central'), findsOneWidget);
      expect(find.text('planoComunidadeGratis'), findsOneWidget);
      expect(find.text('planoRecursoMembros'), findsOneWidget);
      expect(find.text('planoRecursoAnotacoes'), findsNothing);
      expect(find.text('planoComunidadeAviso'), findsOneWidget);

      await tester.tap(find.text('planoPrecoMes'));
      await tester.pumpAndSettle();
      expect(loja.compradas, ['revelata_comunidade:mensal:$contaComunidade']);

      // a loja confirma: o plano da comunidade muda na tela e o do usuário fica
      repository.registroDaComunidade = true;
      useCase.iniciar();
      loja.avisar(compra(SituacaoCompra.comprada, produto: 'revelata_comunidade'));
      await tester.pumpAndSettle();
      expect(find.text('assinaturaAtivada'), findsOneWidget);
      expect(find.text('planoComunidadePremium'), findsWidgets);
      expect(find.text('planoPrecoMes'), findsNothing);
      expect(useCase.vigente, isNull);
    });

    testWidgets('plano da comunidade (não é o dono): sem compra, restaurar nem gerenciar', (tester) async {
      repository.comunidade = planoComunidade(dono: false);
      await abrir(tester, comuId: 7);
      expect(find.text('planoComunidadeSoDono'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text('restaurarCompras'), findsNothing);
    });
  });

  group('aviso de limite', () {
    test('lê o 403 planoLimite da API com o recurso e o limite; outro erro, nulo', () {
      final limite = AvisoPlano.doResultado(
        Result.error(
          HttpServiceException(message: kPlanoLimite, code: 403, debugMessage: {'recurso': 'membros', 'limite': 50}),
        ),
      );
      expect(limite, (recurso: 'membros', limite: 50));
      expect(AvisoPlano.daComunidade(limite!.recurso), isTrue);
      expect(AvisoPlano.daComunidade('anotacoes'), isFalse);
      expect(AvisoPlano.doErro(HandledException(message: kPlanoLimite)), (recurso: '', limite: null));
      expect(AvisoPlano.doErro(HttpServiceException(message: 'outro', code: 400)), isNull);
      expect(AvisoPlano.doResultado(const Result.ok(null)), isNull);
    });

    Future<List<String>> avisar(WidgetTester tester, LimitePlano limite, {int? comuId}) async {
      final abertas = <String>[];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => AvisoPlano.mostrar(context, limite, comuId: comuId),
                child: const Text('incluir'),
              ),
            ),
          ),
          GoRoute(
            path: Routes.planos,
            builder: (_, _) {
              abertas.add(Routes.planos);
              return const SizedBox();
            },
          ),
          GoRoute(
            path: '${Routes.planoComunidade}/:comuId',
            builder: (_, state) {
              abertas.add('${Routes.planoComunidade}/${state.pathParameters['comuId']}');
              return const SizedBox();
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      // tela de celular: o aviso (DialogBottomSheetWarning) tem largura de botões de celular
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router, localizationsDelegates: _delegates));
      await tester.tap(find.text('incluir'));
      await tester.pumpAndSettle();
      // os botões do aviso mostram o texto em maiúsculas
      return abertas;
    }

    testWidgets('limite do usuário: "Ver planos" abre Meu plano', (tester) async {
      final abertas = await avisar(tester, (recurso: 'anotacoes', limite: 100));
      expect(find.text('planoLimiteDescricao\n\nplanoRecursoAnotacoes: 100'), findsOneWidget);
      await tester.tap(find.text('VERPLANOS'));
      await tester.pumpAndSettle();
      expect(abertas, [Routes.planos]);
    });

    testWidgets('limite da comunidade: "Ver planos" abre o plano da comunidade', (tester) async {
      final abertas = await avisar(tester, (recurso: 'membros', limite: 50), comuId: 7);
      expect(find.text('planoLimiteComunidadeDescricao\n\nplanoRecursoMembros: 50'), findsOneWidget);
      await tester.tap(find.text('VERPLANOS'));
      await tester.pumpAndSettle();
      expect(abertas, ['${Routes.planoComunidade}/7']);
    });

    testWidgets('limite da comunidade sem a comunidade: só o aviso, com "ok"', (tester) async {
      await avisar(tester, (recurso: 'lideranca', limite: 10));
      expect(find.text('VERPLANOS'), findsNothing);
      expect(find.text('AGORANAO'), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('planoLimite'), findsNothing);
    });
  });
}
