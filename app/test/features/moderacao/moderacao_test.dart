import 'package:app/data/model/moderacao/moderacao_model.dart';
import 'package:app/features/moderacao/denuncia/repository/denuncia_repository.dart';
import 'package:app/features/moderacao/denuncia/ui/denuncia_sheet.dart';
import 'package:app/features/moderacao/denuncia/ui/denuncia_viewmodel.dart';
import 'package:app/features/moderacao/denuncia/use_case/denuncia_usecase.dart';
import 'package:app/features/moderacao/moderacao_fila/repository/moderacao_fila_repository.dart';
import 'package:app/features/moderacao/moderacao_fila/ui/moderacao_fila_view.dart';
import 'package:app/features/moderacao/moderacao_fila/ui/moderacao_fila_viewmodel.dart';
import 'package:app/features/moderacao/moderacao_fila/use_case/moderacao_fila_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

class _FakeDenunciaRepository implements DenunciaRepository {
  final enviadas = <DenunciaBodyModel>[];
  Exception? erro;

  @override
  Future<Result<int>> denunciar(DenunciaBodyModel body) async {
    if (erro case final e?) return Result.error(e);
    enviadas.add(body);
    return Result.ok(enviadas.length);
  }
}

ModeracaoItemModel _item(
  int id, {
  ModeracaoTipo tipo = ModeracaoTipo.mensagem,
  ModeracaoStatus status = ModeracaoStatus.pendente,
  String texto = 'Texto ofensivo',
  String origem = 'denuncia',
  int denuncias = 2,
  String? motivo,
}) => ModeracaoItemModel(
  modeId: id,
  modeTipo: tipo,
  modeRefId: id * 10,
  usuaId: 5,
  autorNome: 'João',
  autorUsuario: 'joao',
  modeOrigem: origem,
  modeStatus: status,
  modeTexto: texto,
  modeMotivo: motivo,
  modeDenuncias: denuncias,
  denunciaMotivos: const [DenunciaMotivo.ofensivo, DenunciaMotivo.spam],
  createdAt: DateTime(2026, 12, 14, 9, 30),
);

/// Fila em memória: decidir tira o item dos pendentes e o põe na situação decidida.
class _FakeFilaRepository implements ModeracaoFilaRepository {
  final itens = <ModeracaoItemModel>[
    _item(1, texto: 'Mensagem com xingamento'),
    _item(2, tipo: ModeracaoTipo.comunidade, texto: 'Igreja X', origem: 'filtro', denuncias: 0, motivo: 'idiota'),
  ];
  final decisoes = <ModeracaoDecisaoBodyModel>[];
  final pedidos = <ModeracaoStatus>[];
  Exception? erroFila;
  Exception? erroDecisao;

  @override
  Future<Result<List<ModeracaoItemModel>>> fila(ModeracaoStatus status, {int limite = 100}) async {
    pedidos.add(status);
    if (erroFila case final e?) return Result.error(e);
    return Result.ok(itens.where((i) => i.modeStatus == status).toList());
  }

  @override
  Future<Result<void>> decidir(ModeracaoDecisaoBodyModel body) async {
    if (erroDecisao case final e?) return Result.error(e);
    decisoes.add(body);
    final i = itens.indexWhere((i) => i.modeId == body.modeId);
    final atual = itens[i];
    itens[i] = _item(
      atual.modeId,
      tipo: atual.modeTipo!,
      texto: atual.modeTexto,
      status: body.ocultar ? ModeracaoStatus.oculto : ModeracaoStatus.mantido,
    );
    return const Result.ok(null);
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

Future<void> _montar(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('modelos', () {
    test('fromJson lê o item da fila (ids como texto, motivos desconhecidos ignorados)', () {
      final item = ModeracaoItemModel.fromJson({
        'modeId': '12',
        'modeTipo': 'comentarioVersao',
        'modeRefId': '80',
        'usuaId': null,
        'modeOrigem': 'filtro',
        'modeStatus': 'pendente',
        'modeTexto': 'texto',
        'modeMotivo': 'idiota, dadoPessoalNaoPermitido',
        'modeDenuncias': 3,
        'denunciaMotivos': ['golpe', 'novoMotivo'],
        'createdAt': '2026-12-14T10:00:00.000Z',
      });
      expect(item.modeId, 12);
      expect(item.modeTipo, ModeracaoTipo.comentarioVersao);
      expect(item.modeRefId, 80);
      expect(item.usuaId, isNull);
      expect(item.doFiltro, isTrue);
      expect(item.pendente, isTrue);
      expect(item.denunciaMotivos, [DenunciaMotivo.golpe]);
      expect(item.createdAt, isNotNull);
    });

    test('fromJson aceita snake_case e tipo desconhecido; situação inválida lança FormatException', () {
      final item = ModeracaoItemModel.fromJson({
        'mode_id': 1,
        'mode_tipo': 'novoTipo',
        'mode_ref_id': 2,
        'mode_origem': 'denuncia',
        'mode_status': 'oculto',
        'mode_texto': 'x',
      });
      expect(item.modeTipo, isNull);
      expect(item.modeStatus, ModeracaoStatus.oculto);
      expect(
        () => ModeracaoItemModel.fromJson({
          'modeId': 1,
          'modeRefId': 2,
          'modeOrigem': 'filtro',
          'modeStatus': 'apagado',
          'modeTexto': 'x',
        }),
        throwsFormatException,
      );
    });

    test('corpos enviados à API e chaves de tradução', () {
      expect(
        const DenunciaBodyModel(tipo: ModeracaoTipo.indicacao, refId: 7, motivo: DenunciaMotivo.dadosPessoais).toJson(),
        {'modeTipo': 'indicacao', 'modeRefId': 7, 'denuMotivo': 'dadosPessoais'},
      );
      expect(const ModeracaoDecisaoBodyModel(modeId: 3, ocultar: true, observacao: 'x').toJson(), {
        'modeId': 3,
        'modeStatus': 'oculto',
        'modeObservacao': 'x',
      });
      expect(const ModeracaoDecisaoBodyModel(modeId: 3, ocultar: false).toJson(), {
        'modeId': 3,
        'modeStatus': 'mantido',
      });
      expect(ModeracaoTipo.leituraAgendaAtividade.chave, 'moderacaoTipoLeituraAgendaAtividade');
      expect(DenunciaMotivo.dadosPessoais.chave, 'denunciaMotivoDadosPessoais');
      expect(ModeracaoStatus.pendente.chave, 'moderacaoStatusPendente');
    });
  });

  group('DenunciaUseCase', () {
    late _FakeDenunciaRepository repository;
    late DenunciaUseCase useCase;

    setUp(() {
      repository = _FakeDenunciaRepository();
      useCase = DenunciaUseCase(denunciaRepository: repository);
    });

    test('exige o motivo', () async {
      final result = await useCase.denunciar(tipo: ModeracaoTipo.mensagem, refId: 1, motivo: null);
      expect(
        (result as Error).error,
        isA<HandledException>().having((e) => e.message, 'message', 'informeMotivoDenuncia'),
      );
      expect(repository.enviadas, isEmpty);
    });

    test('detalhe: sem espaços nas pontas, vazio não vai, acima de 256 é recusado', () async {
      await useCase.denunciar(tipo: ModeracaoTipo.mensagem, refId: 1, motivo: DenunciaMotivo.spam, detalhe: '  oi  ');
      await useCase.denunciar(tipo: ModeracaoTipo.mensagem, refId: 1, motivo: DenunciaMotivo.spam, detalhe: '   ');
      expect(repository.enviadas.map((e) => e.detalhe), ['oi', null]);

      final longo = await useCase.denunciar(
        tipo: ModeracaoTipo.mensagem,
        refId: 1,
        motivo: DenunciaMotivo.spam,
        detalhe: 'a' * 257,
      );
      expect(
        (longo as Error).error,
        isA<HandledException>().having((e) => e.message, 'm', 'detalheDenunciaMuitoLongo'),
      );
    });
  });

  group('ModeracaoFilaUseCase', () {
    test('autor combina nome e apelido; sem nenhum é nulo', () {
      expect(ModeracaoFilaUseCase.autor(_item(1)), 'João (@joao)');
      expect(
        ModeracaoFilaUseCase.autor(
          const ModeracaoItemModel(
            modeId: 1,
            modeTipo: ModeracaoTipo.usuario,
            modeRefId: 1,
            modeOrigem: 'filtro',
            modeStatus: ModeracaoStatus.pendente,
            modeTexto: 'x',
          ),
        ),
        isNull,
      );
    });

    test('observação acima de 256 é recusada sem chamar a API', () async {
      final repository = _FakeFilaRepository();
      final result = await ModeracaoFilaUseCase(moderacaoFilaRepository: repository)
          .decidir(_item(1), ocultar: true, observacao: 'a' * 257);
      expect((result as Error).error, isA<HandledException>().having((e) => e.message, 'm', 'observacaoMuitoLonga'));
      expect(repository.decisoes, isEmpty);
    });
  });

  group('DenunciaSheet', () {
    late _FakeDenunciaRepository repository;
    late DenunciaViewmodel viewModel;

    setUp(() {
      repository = _FakeDenunciaRepository();
      viewModel = DenunciaViewmodel(denunciaUseCase: DenunciaUseCase(denunciaRepository: repository));
    });

    Widget tela() => Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: DenunciaSheet.botao(context, viewModel: viewModel, tipo: ModeracaoTipo.indicacao, refId: 70),
        ),
      ),
    );

    testWidgets('sem motivo mostra o erro; com motivo e detalhe envia, fecha e avisa', (tester) async {
      await _montar(tester, tela());
      await tester.tap(find.byKey(const Key('denunciar_indicacao_70')));
      await tester.pumpAndSettle();
      expect(find.text('denunciaExplicacao'), findsOneWidget);

      await tester.tap(find.byKey(const Key('denunciaEnviar')));
      await tester.pumpAndSettle();
      expect(find.text('informeMotivoDenuncia'), findsOneWidget);

      await tester.tap(find.byKey(const Key('denunciaMotivo_golpe')));
      await tester.enterText(find.byKey(const Key('denunciaDetalhe')), '  pediu pix  ');
      await tester.pumpAndSettle();
      expect(find.text('informeMotivoDenuncia'), findsNothing, reason: 'trocar o motivo limpa o erro');
      await tester.tap(find.byKey(const Key('denunciaEnviar')));
      await tester.pumpAndSettle();

      expect(repository.enviadas.single.toJson(), {
        'modeTipo': 'indicacao',
        'modeRefId': 70,
        'denuMotivo': 'golpe',
        'denuDetalhe': 'pediu pix',
      });
      expect(find.text('denunciaExplicacao'), findsNothing);
      expect(find.text('denunciaEnviada'), findsOneWidget);
    });

    testWidgets('erro da API (denúncia repetida) fica na folha; reabrir começa sem motivo nem erro', (tester) async {
      repository.erro = HttpServiceException(message: 'denunciaDuplicada', code: 409);
      await _montar(tester, tela());
      await tester.tap(find.byKey(const Key('denunciar_indicacao_70')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('denunciaMotivo_spam')));
      await tester.tap(find.byKey(const Key('denunciaEnviar')));
      await tester.pumpAndSettle();
      expect(find.text('denunciaDuplicada'), findsOneWidget);

      await tester.tap(find.text('cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('denunciaEnviada'), findsNothing);

      await tester.tap(find.byKey(const Key('denunciar_indicacao_70')));
      await tester.pumpAndSettle();
      expect(find.text('denunciaDuplicada'), findsNothing);
      expect(viewModel.motivo, isNull);
    });
  });

  group('ModeracaoFilaView', () {
    late _FakeFilaRepository repository;

    setUp(() => repository = _FakeFilaRepository());

    ModeracaoFilaViewmodel criar() =>
        ModeracaoFilaViewmodel(moderacaoFilaUseCase: ModeracaoFilaUseCase(moderacaoFilaRepository: repository));

    testWidgets('lista os pendentes com tipo, autor, denúncias e termos do filtro', (tester) async {
      await _montar(tester, ModeracaoFilaView(viewModel: criar()));
      expect(repository.pedidos, [ModeracaoStatus.pendente]);
      expect(find.text('moderacaoTipoMensagem'), findsOneWidget);
      expect(find.text('moderacaoTipoComunidade'), findsOneWidget);
      expect(find.text('Mensagem com xingamento'), findsOneWidget);
      expect(find.text('João (@joao)'), findsNWidgets(2));
      expect(find.text('denuncias: 2 · denunciaMotivoOfensivo, denunciaMotivoSpam'), findsWidgets);
      expect(find.text('filtroTermos: idiota'), findsOneWidget);
    });

    testWidgets('ocultar com observação grava, tira o item dos pendentes e avisa', (tester) async {
      await _montar(tester, ModeracaoFilaView(viewModel: criar()));
      await tester.tap(find.text('Mensagem com xingamento'));
      await tester.pumpAndSettle();
      expect(find.text('moderacaoOcultarExplicacao'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('moderacaoObservacao')), ' xingamento ');
      await tester.ensureVisible(find.byKey(const Key('moderacaoOcultar')));
      await tester.tap(find.byKey(const Key('moderacaoOcultar')));
      await tester.pumpAndSettle();

      expect(repository.decisoes.single.toJson(), {
        'modeId': 1,
        'modeStatus': 'oculto',
        'modeObservacao': 'xingamento',
      });
      expect(find.text('moderacaoDecidida'), findsOneWidget);
      expect(find.text('Mensagem com xingamento'), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('situacao_oculto')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('situacao_oculto')));
      await tester.pumpAndSettle();
      expect(find.text('Mensagem com xingamento'), findsOneWidget);
    });

    testWidgets('manter sem observação; erro da API fica no detalhe', (tester) async {
      repository.erroDecisao = HttpServiceException(message: 'registroNaoEncontrado', code: 404);
      await _montar(tester, ModeracaoFilaView(viewModel: criar()));
      await tester.tap(find.text('Igreja X'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('moderacaoManter')));
      await tester.tap(find.byKey(const Key('moderacaoManter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('moderacaoErro')), findsOneWidget);
      expect(find.text('registroNaoEncontrado'), findsOneWidget);

      repository.erroDecisao = null;
      await tester.tap(find.byKey(const Key('moderacaoManter')));
      await tester.pumpAndSettle();
      expect(repository.decisoes.single.toJson(), {'modeId': 2, 'modeStatus': 'mantido'});
    });

    testWidgets('sem perfil de administrador: mostra acessoNegado e tentar novamente', (tester) async {
      repository.erroFila = HttpServiceException(message: 'acessoNegado', code: 403);
      await _montar(tester, ModeracaoFilaView(viewModel: criar()));
      expect(find.text('acessoNegado'), findsOneWidget);
      expect(find.text('tentarNovamente'), findsOneWidget);
    });

    testWidgets('situação sem itens mostra o vazio', (tester) async {
      await _montar(tester, ModeracaoFilaView(viewModel: criar()));
      await tester.ensureVisible(find.byKey(const Key('situacao_mantido')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('situacao_mantido')));
      await tester.pumpAndSettle();
      expect(find.text('nenhumItemModeracao'), findsOneWidget);
    });
  });
}
