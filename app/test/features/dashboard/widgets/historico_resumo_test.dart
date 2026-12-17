import 'package:app/config/versao_preferencia.dart';
import 'package:app/data/model/biblia/capitulo_lido_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/features/biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import 'package:app/features/dashboard/widgets/historico_leitura/ui/historico_resumo_view.dart';
import 'package:app/features/dashboard/widgets/historico_leitura/ui/historico_resumo_viewmodel.dart';
import 'package:app/features/historico_leitura/repository/historico_leitura_repository.dart';
import 'package:app/features/historico_leitura/use_case/historico_leitura_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:service/service.dart';

const _arc = VersaoModel(versaId: 1, versaCodigo: 'ARC', versaNome: 'Almeida Revista e Corrigida');
const _nvi = VersaoModel(versaId: 2, versaCodigo: 'NVI', versaNome: 'Nova Versão Internacional');

CapituloLidoModel _lido(
  int livrId,
  int capiNumero, {
  String livrNome = 'João',
  int versTotal = 10,
  int versLidos = 10,
  DateTime? lidoEm,
}) => CapituloLidoModel(
  livrId: livrId,
  livrNome: livrNome,
  livrAbrev: '',
  capiNumero: capiNumero,
  versTotal: versTotal,
  versLidos: versLidos,
  lidoEm: lidoEm,
);

/// Histórico por versão; registra as versões consultadas. [erros] substitui a resposta de uma versão.
class _FakeHistoricoLeituraRepository implements HistoricoLeituraRepository {
  _FakeHistoricoLeituraRepository(this.porVersao);

  final Map<int, List<CapituloLidoModel>> porVersao;
  final erros = <int, Exception>{};
  final chamadas = <int>[];

  @override
  Future<Result<List<CapituloLidoModel>>> lidos(int versaId) async {
    chamadas.add(versaId);
    final erro = erros[versaId];
    return erro != null ? Result.error(erro) : Result.ok(porVersao[versaId] ?? const []);
  }
}

/// Só as versões são usadas pelo card; os demais métodos da leitura não são chamados.
class _FakeBibliaLeituraRepository implements BibliaLeituraRepository {
  int chamadasVersoes = 0;

  @override
  Future<Result<List<VersaoModel>>> versoes() async {
    chamadasVersoes++;
    return const Result.ok([_arc, _nvi]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVersaoPreferencia implements VersaoPreferencia {
  @override
  int? versaoId;

  @override
  void setVersaoId(int versaId) => versaoId = versaId;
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
  late _FakeHistoricoLeituraRepository repository;
  late _FakeBibliaLeituraRepository leitura;
  late _FakeVersaoPreferencia preferencia;

  setUp(() {
    repository = _FakeHistoricoLeituraRepository({
      _arc.versaId: [
        _lido(1, 1, livrNome: 'Gênesis', lidoEm: DateTime(2026, 11, 18, 9)),
        _lido(43, 3, versLidos: 4, lidoEm: DateTime(2026, 11, 20, 8)),
        _lido(19, 23, livrNome: 'Salmos', versTotal: 6, versLidos: 2),
      ],
      _nvi.versaId: [_lido(40, 5, livrNome: 'Mateus', lidoEm: DateTime(2026, 11, 20, 7))],
    });
    leitura = _FakeBibliaLeituraRepository();
    preferencia = _FakeVersaoPreferencia();
  });

  HistoricoResumoViewmodel criar() => HistoricoResumoViewmodel(
    historicoLeituraUseCase: HistoricoLeituraUseCase(
      historicoLeituraRepository: repository,
      bibliaLeituraUseCase: BibliaLeituraUseCase(bibliaLeituraRepository: leitura, versaoPreferencia: preferencia),
    ),
  );

  group('HistoricoResumoViewmodel', () {
    test('carrega o histórico da versão escolhida e resume', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.versao?.versaCodigo, 'ARC');
      expect(viewModel.resumo, (capitulos: 3, concluidos: 1, emAndamento: 2, versiculos: 16));
      expect(viewModel.continuar?.chave, '43:3');
      expect(viewModel.destino(viewModel.continuar!)?.toQuery(), {'versaId': '1', 'livrId': '43', 'capiNumero': '3'});
    });

    test('ao atualizar segue a versão salva e não busca as versões de novo', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      preferencia.versaoId = _nvi.versaId;
      viewModel.atualizar();
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.versao?.versaCodigo, 'NVI');
      expect(viewModel.continuar, isNull);
      expect(leitura.chamadasVersoes, 1);
      expect(repository.chamadas, [_arc.versaId, _nvi.versaId]);
    });

    test('erro ao atualizar mantém o resumo anterior', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      repository.erros[_arc.versaId] = HttpServiceException(message: 'erroGeralApi', code: 500);
      await viewModel.carregarCommand.execute();

      expect(viewModel.carregarCommand.error, isTrue);
      expect(viewModel.resumo.capitulos, 3);
    });
  });

  group('HistoricoResumoView', () {
    /// Monta o card num GoRouter com as rotas do histórico e da leitura, que mostram o caminho recebido.
    Future<void> montar(WidgetTester tester, HistoricoResumoViewmodel viewModel) async {
      final router = GoRouter(
        initialLocation: '/teste',
        routes: [
          GoRoute(
            path: '/teste',
            builder: (_, _) => Scaffold(body: HistoricoResumoView(viewModel: viewModel)),
          ),
          GoRoute(
            path: Routes.historicoLeitura,
            builder: (_, _) => const Scaffold(body: Text('tela do histórico')),
          ),
          GoRoute(
            path: Routes.bibliaLeitura,
            builder: (_, state) => Scaffold(body: Text('leitura ${state.uri.query}')),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('mostra título, versão, indicadores e continuar leitura', (tester) async {
      await montar(tester, criar());

      expect(find.text('historicoLeitura'), findsOneWidget);
      expect(find.text('ARC'), findsOneWidget);
      expect(find.text('capitulosConcluidos'), findsOneWidget);
      expect(find.text('capitulosEmAndamento'), findsOneWidget);
      expect(find.text('16'), findsOneWidget);
      expect(find.text('continuarLeitura'), findsOneWidget);
      expect(find.text('João 3'), findsOneWidget);
    });

    testWidgets('tocar no card abre o histórico de leitura', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.text('historicoLeitura'));
      await tester.pumpAndSettle();

      expect(find.text('tela do histórico'), findsOneWidget);
    });

    testWidgets('tocar em continuar abre a leitura no capítulo', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.text('João 3'));
      await tester.pumpAndSettle();

      expect(find.text('leitura versaId=1&livrId=43&capiNumero=3'), findsOneWidget);
    });

    testWidgets('sem leitura mostra a mensagem de histórico vazio', (tester) async {
      repository.porVersao[_arc.versaId] = const [];
      await montar(tester, criar());

      expect(find.text('nenhumaLeituraRegistrada'), findsOneWidget);
      expect(find.text('continuarLeitura'), findsNothing);
    });

    testWidgets('erro no primeiro carregamento mostra tentar novamente', (tester) async {
      repository.erros[_arc.versaId] = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montar(tester, criar());

      expect(find.text('erroGeralApi'), findsOneWidget);
      expect(find.text('tentarNovamente'), findsOneWidget);
    });
  });
}
