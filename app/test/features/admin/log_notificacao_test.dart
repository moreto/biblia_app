import 'package:app/data/model/log_model.dart';
import 'package:app/data/model/notificacao_model.dart';
import 'package:app/features/admin/log/repository/log_repository.dart';
import 'package:app/features/admin/log/ui/log_view.dart';
import 'package:app/features/admin/log/ui/log_viewmodel.dart';
import 'package:app/features/admin/log/use_case/log_usecase.dart';
import 'package:app/features/admin/notificacao/repository/notificacao_repository.dart';
import 'package:app/features/admin/notificacao/ui/notificacao_view.dart';
import 'package:app/features/admin/notificacao/ui/notificacao_viewmodel.dart';
import 'package:app/features/admin/notificacao/use_case/notificacao_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

final _erro = LogModel(
  logId: 1,
  logTipo: 'ERROR',
  logData: DateTime.utc(2026, 12, 8, 10),
  logInfo: 'stack trace',
  usuaId: 7,
  logTexto: 'Falha ao salvar',
);

final _info = LogModel(
  logId: 2,
  logTipo: 'INFO',
  logData: DateTime.utc(2026, 12, 8, 11),
  logInfo: null,
  usuaId: null,
  logTexto: null,
);

final _notificacaoComLog = NotificacaoModel(
  notiId: 10,
  notiData: DateTime.utc(2026, 12, 8, 9),
  notiTipo: 'ERROR',
  notiTexto: 'Erro na API',
  usuaId: 7,
  logId: 1,
  logTipo: 'ERROR',
  logInfo: 'detalhes do log',
  logTexto: 'Falha ao salvar',
);

final _notificacaoSemLog = NotificacaoModel(
  notiId: 11,
  notiData: DateTime.utc(2026, 12, 8, 8),
  notiTipo: 'INFO',
  notiTexto: null,
  usuaId: null,
  logId: null,
  logTipo: null,
  logInfo: null,
  logTexto: null,
);

class _FakeLogRepository implements LogRepository {
  Result<List<LogModel>> resposta = Result.ok([_erro, _info]);
  int chamadas = 0;

  @override
  Future<Result<List<LogModel>>> getLogs() async {
    chamadas++;
    return resposta;
  }
}

class _FakeNotificacaoRepository implements NotificacaoRepository {
  Result<List<NotificacaoModel>> resposta = Result.ok([_notificacaoComLog, _notificacaoSemLog]);

  @override
  Future<Result<List<NotificacaoModel>>> getNotificacoes() async => resposta;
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

Future<void> _montar(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
      home: tela,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('models', () {
    test('LogModel.fromJson aceita camelCase e snake_case', () {
      final camel = LogModel.fromJson({'logId': 1, 'logData': '2026-12-08T10:00:00Z', 'logTipo': 'ERROR'});
      final snake = LogModel.fromJson({'log_id': 2, 'log_data': '2026-12-08T10:00:00Z', 'usua_id': 7});
      expect((camel.logId, camel.logTipo), (1, 'ERROR'));
      expect((snake.logId, snake.usuaId), (2, 7));
    });

    test('NotificacaoModel.fromJson aceita camelCase e snake_case, com e sem log', () {
      final camel = NotificacaoModel.fromJson({
        'notiId': 1,
        'notiData': '2026-12-08T10:00:00Z',
        'notiTipo': 'INFO',
        'logId': 3,
      });
      final snake = NotificacaoModel.fromJson({'noti_id': 2, 'noti_data': '2026-12-08T10:00:00Z', 'noti_tipo': 'X'});
      expect((camel.notiId, camel.logId), (1, 3));
      expect((snake.notiTipo, snake.logId), ('X', null));
    });
  });

  group('LogView', () {
    testWidgets('lista os logs; o de erro expande os detalhes', (tester) async {
      final repository = _FakeLogRepository();
      await _montar(
        tester,
        LogView(
          viewModel: LogViewmodel(logUseCase: LogUseCase(logRepository: repository)),
        ),
      );

      expect(find.text('Falha ao salvar'), findsOneWidget);
      expect(find.text('log 2'), findsOneWidget, reason: 'sem texto, mostra "log" e o id');
      expect(find.byIcon(Icons.error_outline), findsOneWidget);

      await tester.tap(find.text('Falha ao salvar'));
      await tester.pumpAndSettle();
      expect(find.text('stack trace'), findsOneWidget);

      await tester.tap(find.byTooltip('atualizarLogs'));
      await tester.pumpAndSettle();
      expect(repository.chamadas, 2);
    });

    testWidgets('lista vazia mostra a mensagem', (tester) async {
      final repository = _FakeLogRepository()..resposta = const Result.ok([]);
      await _montar(
        tester,
        LogView(
          viewModel: LogViewmodel(logUseCase: LogUseCase(logRepository: repository)),
        ),
      );
      expect(find.text('nenhumLogEncontrado'), findsOneWidget);
    });

    testWidgets('erro avisa e permite tentar novamente', (tester) async {
      final repository = _FakeLogRepository()
        ..resposta = Result.error(HttpServiceException(message: 'erroGeralApi', code: 500));
      await _montar(
        tester,
        LogView(
          viewModel: LogViewmodel(logUseCase: LogUseCase(logRepository: repository)),
        ),
      );

      expect(find.text('falhaCarregarLogs'), findsOneWidget);
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('erroGeralApi'), findsOneWidget, reason: 'o erro aparece no aviso');
      expect(repository.chamadas, 2);
    });
  });

  group('NotificacaoView', () {
    NotificacaoView criar(_FakeNotificacaoRepository repository) => NotificacaoView(
      viewModel: NotificacaoViewmodel(notificacaoUseCase: NotificacaoUseCase(notificacaoRepository: repository)),
    );

    testWidgets('mostra a notificação com o log associado e a sem log', (tester) async {
      await _montar(tester, criar(_FakeNotificacaoRepository()));

      expect(find.text('Erro na API'), findsOneWidget);
      expect(find.text('notificacao 11'), findsOneWidget);

      await tester.tap(find.text('Erro na API'));
      await tester.pumpAndSettle();
      expect(find.text('logAssociado #1'), findsOneWidget);
      expect(find.text('detalhes do log'), findsOneWidget);

      await tester.tap(find.text('notificacao 11'));
      await tester.pumpAndSettle();
      expect(find.text('semLogAssociado'), findsOneWidget);
    });

    testWidgets('erro avisa e permite tentar novamente', (tester) async {
      final repository = _FakeNotificacaoRepository()
        ..resposta = Result.error(HttpServiceException(message: 'erroGeralApi', code: 500));
      await _montar(tester, criar(repository));
      expect(find.text('tentarNovamente'), findsOneWidget);
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('erroGeralApi'), findsOneWidget, reason: 'o erro aparece no aviso');
    });
  });
}
