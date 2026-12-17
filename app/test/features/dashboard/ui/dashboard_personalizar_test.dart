import 'package:app/data/model/dashboard/dashboard_card_model.dart';
import 'package:app/data/model/menu/menu_model.dart';
import 'package:app/features/dashboard/repository/dashboard_repository.dart';
import 'package:app/features/dashboard/ui/dashboard_cards.dart';
import 'package:app/features/dashboard/ui/dashboard_personalizar_viewmodel.dart';
import 'package:app/features/dashboard/ui/dashboard_viewmodel.dart';
import 'package:app/features/dashboard/ui/widgets/dashboard_personalizar_form.dart';
import 'package:app/features/dashboard/use_case/dashboard_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _oracao = DashboardCardModel(codigo: DashboardCards.oracao);
const _historico = DashboardCardModel(codigo: DashboardCards.historicoLeitura);
const _versiculo = DashboardCardModel(codigo: DashboardCards.versiculo);
const _musica = DashboardCardModel(codigo: DashboardCards.musica);
const _anotacoes = DashboardCardModel(codigo: DashboardCards.anotacoes);
const _marcacoes = DashboardCardModel(codigo: DashboardCards.marcacoes);
const _eventos = DashboardCardModel(codigo: DashboardCards.eventos);

/// Devolve [resposta] no GET e grava o que recebe no PUT (devolvendo a lista); [erroSalvar] faz o PUT falhar.
class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository({this.resposta = const Result.ok([])});

  Result<List<DashboardCardModel>> resposta;
  Exception? erroSalvar;
  final salvos = <List<DashboardCardModel>>[];

  @override
  Future<Result<MenuModel>> menu() async => Result.ok(MenuModel(menu: const []));

  @override
  Future<Result<int>> mensagensNaoLidas() async => const Result.ok(0);

  @override
  Future<Result<List<DashboardCardModel>>> cards() async => resposta;

  @override
  Future<Result<List<DashboardCardModel>>> salvarCards(List<DashboardCardModel> cards) async {
    salvos.add(cards);
    final erro = erroSalvar;
    return erro != null ? Result.error(erro) : Result.ok(cards);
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
  group('DashboardCardModel', () {
    test('lê o GET (camelCase ou snake_case; sem escolha, visível) e monta o corpo do PUT', () {
      expect(
        DashboardCardModel.fromJson({'dcarCodigo': 'musica', 'ucdbVisivel': false, 'ucdbOrdem': 1}),
        _musica.comVisivel(false),
      );
      expect(DashboardCardModel.fromJson({'dcar_codigo': 'oracao'}), _oracao);
      expect(DashboardCardModel.corpo([_versiculo, _musica.comVisivel(false)]), {
        'cards': [
          {'dcarCodigo': 'versiculo', 'ucdbVisivel': true},
          {'dcarCodigo': 'musica', 'ucdbVisivel': false},
        ],
      });
    });
  });

  group('DashboardUseCase', () {
    test('padrão: todos os cards visíveis, na ordem padrão', () {
      expect(DashboardUseCase.padrao, [_oracao, _historico, _versiculo, _musica, _anotacoes, _marcacoes, _eventos]);
    });

    test('normalizar tira código desconhecido e repetido e põe no fim, visível, o card que faltar', () {
      final lista = DashboardUseCase.normalizar([
        _musica.comVisivel(false),
        const DashboardCardModel(codigo: 'cardNovoDaApi'),
        _versiculo,
        _musica,
      ]);
      expect(lista, [_musica.comVisivel(false), _versiculo, _oracao, _historico, _anotacoes, _marcacoes, _eventos]);
    });

    test('cards normaliza a resposta; erro passa adiante', () async {
      final repository = _FakeDashboardRepository(resposta: const Result.ok([_versiculo]));
      final useCase = DashboardUseCase(dashboardRepository: repository);
      expect((await useCase.cards() as Ok<List<DashboardCardModel>>).value, [
        _versiculo,
        _oracao,
        _historico,
        _musica,
        _anotacoes,
        _marcacoes,
        _eventos,
      ]);

      repository.resposta = Result.error(HandledException(message: 'erroApi'));
      expect(await useCase.cards(), isA<Error<List<DashboardCardModel>>>());
    });

    test('salvarCards exige ao menos um card visível, sem chamar a API', () async {
      final repository = _FakeDashboardRepository();
      final result = await DashboardUseCase(dashboardRepository: repository)
          .salvarCards([for (final c in DashboardUseCase.padrao) c.comVisivel(false)]);
      expect(
        (result as Error).error,
        isA<HandledException>().having((e) => e.message, 'message', 'dashboardNenhumCard'),
      );
      expect(repository.salvos, isEmpty);
    });
  });

  group('DashboardViewmodel', () {
    test('carrega a escolha no construtor; visiveis segue a ordem e esconde os ocultos', () async {
      final repository = _FakeDashboardRepository(
        resposta: const Result.ok([_musica, DashboardCardModel(codigo: DashboardCards.oracao, visivel: false)]),
      );
      final viewModel = DashboardViewmodel(dashboardUseCase: DashboardUseCase(dashboardRepository: repository));
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.visiveis, [
        DashboardCards.musica,
        DashboardCards.historicoLeitura,
        DashboardCards.versiculo,
        DashboardCards.anotacoes,
        DashboardCards.marcacoes,
        DashboardCards.eventos,
      ]);
    });

    test('erro ao carregar mantém todos os cards, na ordem padrão', () async {
      final repository = _FakeDashboardRepository(resposta: Result.error(HandledException(message: 'erroApi')));
      final viewModel = DashboardViewmodel(dashboardUseCase: DashboardUseCase(dashboardRepository: repository));
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.cardsCommand.error, isTrue);
      expect(viewModel.visiveis, DashboardCards.codigos);
    });

    test('usarCards aplica a escolha gravada sem nova consulta', () async {
      final viewModel = DashboardViewmodel(
        dashboardUseCase: DashboardUseCase(dashboardRepository: _FakeDashboardRepository()),
      );
      await Future<void>.delayed(Duration.zero);

      viewModel.usarCards([_versiculo, _oracao.comVisivel(false), _historico, _musica.comVisivel(false)]);
      expect(viewModel.visiveis, [DashboardCards.versiculo, DashboardCards.historicoLeitura]);
    });
  });

  group('DashboardPersonalizarViewmodel', () {
    DashboardPersonalizarViewmodel criar(_FakeDashboardRepository repository) => DashboardPersonalizarViewmodel(
      dashboardUseCase: DashboardUseCase(dashboardRepository: repository),
      cards: DashboardUseCase.padrao,
    );

    test('mover, alternar e restaurar só mudam o rascunho', () {
      final viewModel = criar(_FakeDashboardRepository());
      viewModel.mover(3, 0);
      viewModel.alternar(1, false);
      expect(viewModel.rascunho, [
        _musica,
        _oracao.comVisivel(false),
        _historico,
        _versiculo,
        _anotacoes,
        _marcacoes,
        _eventos,
      ]);
      expect(viewModel.cards, DashboardUseCase.padrao);

      viewModel.restaurarPadrao();
      expect(viewModel.rascunho, DashboardUseCase.padrao);
    });

    test('salvar grava o rascunho na ordem dele e passa a ser a escolha', () async {
      final repository = _FakeDashboardRepository();
      final viewModel = criar(repository)..mover(0, 3);
      await viewModel.salvarCommand.execute();

      expect(viewModel.salvarCommand.completed, isTrue);
      expect(repository.salvos.single, [_historico, _versiculo, _musica, _oracao, _anotacoes, _marcacoes, _eventos]);
      expect(viewModel.cards, [_historico, _versiculo, _musica, _oracao, _anotacoes, _marcacoes, _eventos]);
    });

    test('erro ao salvar mantém o rascunho e a escolha anterior', () async {
      final repository = _FakeDashboardRepository()..erroSalvar = HandledException(message: 'erroApi');
      final viewModel = criar(repository)..alternar(0, false);
      await viewModel.salvarCommand.execute();

      expect(viewModel.salvarCommand.error, isTrue);
      expect(viewModel.rascunho.first, _oracao.comVisivel(false));
      expect(viewModel.cards, DashboardUseCase.padrao);
    });

    test('editar recomeça da escolha gravada', () {
      final viewModel = criar(_FakeDashboardRepository())..alternar(0, false);
      viewModel.editar();
      expect(viewModel.rascunho, DashboardUseCase.padrao);
    });
  });

  group('DashboardPersonalizarForm', () {
    /// Abre o formulário por um botão e guarda o retorno em [salvou].
    Future<({bool? Function() salvou})> abrir(WidgetTester tester, DashboardPersonalizarViewmodel viewModel) async {
      bool? salvou;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => salvou = await DashboardPersonalizarForm.show(context, viewModel),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      return (salvou: () => salvou);
    }

    testWidgets('lista os cards com o título e salva o que foi desmarcado', (tester) async {
      final repository = _FakeDashboardRepository();
      final viewModel = DashboardPersonalizarViewmodel(
        dashboardUseCase: DashboardUseCase(dashboardRepository: repository),
        cards: DashboardUseCase.padrao,
      );
      final resultado = await abrir(tester, viewModel);

      expect(find.text('dashboardPersonalizar'), findsOneWidget);
      for (final titulo in ['oracao', 'historicoLeitura', 'versiculo', 'musica', 'minhasAnotacoes', 'marcacoesTexto']) {
        expect(find.text(titulo), findsOneWidget);
      }

      await tester.tap(find.text('musica'));
      await tester.pump();
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(repository.salvos.single[3], _musica.comVisivel(false));
      expect(resultado.salvou(), isTrue);
      expect(find.text('dashboardSalvo'), findsOneWidget);
    });

    testWidgets('sem card visível mostra o erro e não fecha', (tester) async {
      final viewModel = DashboardPersonalizarViewmodel(
        dashboardUseCase: DashboardUseCase(dashboardRepository: _FakeDashboardRepository()),
        cards: [for (final c in DashboardUseCase.padrao) c.comVisivel(c.codigo == DashboardCards.oracao)],
      );
      final resultado = await abrir(tester, viewModel);

      await tester.tap(find.text('oracao'));
      await tester.pump();
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();

      expect(find.text('dashboardNenhumCard'), findsOneWidget);
      expect(resultado.salvou(), isNull);
    });
  });
}
