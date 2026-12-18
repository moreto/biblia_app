import 'package:app/config/seletor_arquivo.dart';
import 'package:app/config/usuario_session.dart';
import 'package:app/data/model/usuario/usuario_configuracao_model.dart';
import 'package:app/data/model/usuario/usuario_detalhe_model.dart';
import 'package:app/features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import 'package:app/features/usuario/ui/usuario_view.dart';
import 'package:app/features/usuario/ui/usuario_viewmodel.dart';
import 'package:app/features/usuario/use_case/usuario_usecase.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show FotoView;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

import '../usuario_fakes.dart';

/// Galeria em memória: devolve [escolhido] (null = a pessoa desistiu).
class _FakeSeletor implements SeletorArquivo {
  ArquivoEscolhido? escolhido;
  int pedidos = 0;

  /// Câmeras pedidas por [tirarFoto] (true = frontal), em ordem; [erroCamera] simula a falta de permissão.
  final cameras = <bool>[];
  Exception? erroCamera;

  @override
  Future<ArquivoEscolhido?> escolher({required bool imagem}) async {
    pedidos++;
    return escolhido;
  }

  @override
  Future<ArquivoEscolhido?> tirarFoto({bool frontal = false}) async {
    cameras.add(frontal);
    final e = erroCamera;
    if (e != null) throw e;
    return escolhido;
  }
}

final _foto = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 0x10]);
final _comprimida = ImagemComprimida(imagem: Uint8List.fromList([1, 2]), miniatura: Uint8List.fromList([3]));

void main() {
  late FakeUsuarioRepository repository;
  late _FakeSeletor seletor;
  late List<Uint8List> comprimidas;
  Object? erroCompressao;

  setUp(() {
    repository = FakeUsuarioRepository();
    seletor = _FakeSeletor();
    comprimidas = [];
    erroCompressao = null;
    AppSession.instance.clear();
    UsuarioSession.instance.clear();
  });

  UsuarioUseCase criarUseCase() => UsuarioUseCase(
    usuarioRepository: repository,
    configuracaoAppUseCase: ConfiguracaoAppUseCase(configuracaoAppRepository: FakeConfiguracaoAppRepository()),
    seletorArquivo: seletor,
    comprimirImagem: (bytes) async {
      comprimidas.add(bytes);
      final e = erroCompressao;
      if (e != null) throw e;
      return _comprimida;
    },
  );

  UsuarioViewmodel criar() => UsuarioViewmodel(usuarioUseCase: criarUseCase());

  Future<void> montar(WidgetTester tester, UsuarioViewmodel viewModel) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: UsuarioView(viewModel: viewModel),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> abrirAba(WidgetTester tester, String rotulo) async {
    await tester.tap(find.text(rotulo));
    await tester.pumpAndSettle();
  }

  group('models', () {
    test('UsuarioDetalheModel.fromJson aceita camelCase e snake_case, sem empresa e sem detalhe', () {
      final camel = UsuarioDetalheModel.fromJson({
        'usuaId': 7,
        'usuaUuid': 'u',
        'usuaEmail': 'a@b.com',
        'usuaAtivo': true,
        'udetNome': 'Ana',
        'udetUsuario': 'ana',
      });
      expect(
        (camel.usuaId, camel.udetNome, camel.udetUsuario, camel.usuaAtivo, camel.emprId),
        (7, 'Ana', 'ana', true, null),
      );

      final snake = UsuarioDetalheModel.fromJson({'usua_id': '8', 'usua_email': 'b@c.com', 'usua_ativo': false});
      expect(
        (snake.usuaId, snake.usuaEmail, snake.udetNome, snake.udetUsuario, snake.usuaAtivo),
        (8, 'b@c.com', '', '', false),
      );
      expect(() => UsuarioDetalheModel.fromJson({'usuaEmail': 'x'}), throwsFormatException);
    });

    test('UsuarioDetalheModel lê as URLs da foto (vazias viram null) e possuiFoto', () {
      final com = UsuarioDetalheModel.fromJson({
        'usuaId': 7,
        'usuaEmail': 'a@b.com',
        'usuaImagem': 'https://s/f.jpg',
        'usua_miniatura': 'https://s/m.jpg',
      });
      expect((com.usuaImagem, com.usuaMiniatura, com.possuiFoto), ('https://s/f.jpg', 'https://s/m.jpg', true));
      expect(com.toJson()['usuaMiniatura'], 'https://s/m.jpg');

      final sem = UsuarioDetalheModel.fromJson({'usuaId': 7, 'usuaEmail': 'a@b.com', 'usuaImagem': ''});
      expect((sem.usuaImagem, sem.usuaMiniatura, sem.possuiFoto), (null, null, false));
    });

    test('UsuarioConfiguracaoModel lê e grava o campo com o nome real da API (Notificacacao)', () {
      final json = {
        'uconId': 3,
        'usuaId': 7,
        'uconEmailVersiculo': true,
        'uconEmailComunidade': false,
        'uconEmailLeitura': true,
        'uconLeituraAberto': false,
        'uconQuantidadeLogsAcesso': 50,
        'uconQuantidadeLogsNotificacacao': 20,
        'uconEmailFaleConosco': true,
        'createdAt': '2026-11-17T10:00:00.000Z',
        'updateAt': null,
      };
      final model = UsuarioConfiguracaoModel.fromJson(json);
      expect((model.uconId, model.emailComunidade, model.quantidadeLogsNotificacao), (3, false, 20));
      expect(model.createdAt, DateTime.utc(2026, 11, 17, 10).toLocal());
      expect(model.toJson(), {
        'uconId': 3,
        'uconEmailVersiculo': true,
        'uconEmailComunidade': false,
        'uconEmailLeitura': true,
        'uconLeituraAberto': false,
        'uconQuantidadeLogsAcesso': 50,
        'uconQuantidadeLogsNotificacacao': 20,
        'uconEmailFaleConosco': true,
      });
      expect(UsuarioUseCase.configuracaoPadrao.toJson().containsKey('uconId'), isFalse);
      expect(() => UsuarioConfiguracaoModel.fromJson({...json, 'uconEmailLeitura': 'sim'}), throwsFormatException);
    });
  });

  group('UsuarioUseCase', () {
    test('validações de nome, usuário e senha', () {
      final useCase = criarUseCase();
      expect(useCase.validateNome('  '), 'informeNomeCompleto');
      expect(useCase.validateNome('x' * 71), 'nomeCompletoMaximo70');
      expect(useCase.validateNome('Maria'), isNull);
      expect(useCase.validateUsuario(''), 'informeNomeUsuario');
      expect(useCase.validateUsuario('ma'), 'nomeUsuarioInvalido');
      expect(useCase.validateUsuario('má.ria'), 'nomeUsuarioInvalido');
      expect(useCase.validateUsuario('ma ria'), 'nomeUsuarioInvalido');
      expect(useCase.validateUsuario('maria_2.0-x'), isNull);
      expect(useCase.validateSenhaAtual(''), 'informeSenhaAtual');
      expect(useCase.validateNovaSenha('a', ''), 'informeNovaSenha');
      expect(useCase.validateNovaSenha('a', '12345'), 'senhaMinimo6');
      expect(useCase.validateNovaSenha('segredo', 'segredo'), 'novaSenhaIgualAtual');
      expect(useCase.validateConfirmacao('123456', ''), 'informeConfirmacaoSenha');
      expect(useCase.validateConfirmacao('123456', '123457'), 'senhasDiferentes');
      expect(useCase.validateQuantidade(-1), 'quantidadeInvalida');
      expect(useCase.validateQuantidade(0), isNull);
    });

    test('carregar usa a configuração padrão sem configuração gravada e atualiza a sessão', () async {
      final result = await criarUseCase().carregar();
      final dados = (result as Ok<UsuarioDados>).value;
      expect(dados.detalhe.udetUsuario, 'maria');
      expect(dados.configuracao.uconId, isNull);
      expect(dados.configuracao.mesmosValores(UsuarioUseCase.configuracaoPadrao), isTrue);
      expect(UsuarioSession.instance.usuarioDetalhe?.usuaEmail, 'maria@biblia.com');
    });

    test('trocarFoto: desistência não grava; escolhida é reduzida, gravada e atualiza a sessão', () async {
      final useCase = criarUseCase();
      expect(await useCase.trocarFoto(), isA<Ok<UsuarioDetalheModel?>>());
      expect(repository.imagens, isEmpty);
      expect(comprimidas, isEmpty);

      seletor.escolhido = (nome: 'foto.jpg', tamanho: _foto.length, ler: () async => _foto);
      final result = await useCase.trocarFoto();
      expect((result as Ok<UsuarioDetalheModel?>).value?.usuaMiniatura, 'https://storage/miniatura.jpg');
      expect(comprimidas.single, _foto);
      expect(repository.imagens.single, same(_comprimida));
      expect(UsuarioSession.instance.usuarioDetalhe?.possuiFoto, isTrue);
    });

    test('trocarFoto com câmera usa a frontal e repassa a falta de permissão', () async {
      final useCase = criarUseCase();
      seletor.escolhido = (nome: 'camera.jpg', tamanho: _foto.length, ler: () async => _foto);
      expect(await useCase.trocarFoto(camera: true), isA<Ok<UsuarioDetalheModel?>>());
      expect(seletor.cameras, [true]);
      expect(seletor.pedidos, 0);
      expect(repository.imagens.single, same(_comprimida));

      seletor.erroCamera = HandledException(message: 'cameraSemPermissao');
      final result = await useCase.trocarFoto(camera: true);
      expect(UsuarioUseCase.mensagemErro((result as Error).error), 'cameraSemPermissao');
      expect(repository.imagens, hasLength(1));
    });

    test('trocarFoto: imagem grande demais ou não reconhecida não chega à API', () async {
      final useCase = criarUseCase();
      seletor.escolhido = (nome: 'f.jpg', tamanho: UsuarioUseCase.fotoOriginalMaxBytes + 1, ler: () async => _foto);
      expect(UsuarioUseCase.mensagemErro((await useCase.trocarFoto() as Error).error), 'fotoMuitoGrande');
      expect(comprimidas, isEmpty);

      seletor.escolhido = (nome: 'f.heic', tamanho: _foto.length, ler: () async => _foto);
      erroCompressao = const FormatException('imagemInvalida');
      expect(UsuarioUseCase.mensagemErro((await useCase.trocarFoto() as Error).error), 'imagemInvalida');
      expect(repository.imagens, isEmpty);
    });

    test('removerFoto envia a remoção e devolve o detalhe sem foto', () async {
      repository.usuario = UsuarioDetalheModel(
        usuaId: 7,
        usuaUuid: 'u',
        usuaEmail: 'maria@biblia.com',
        usuaAtivo: true,
        udetNome: 'Maria',
        udetUsuario: 'maria',
        usuaMiniatura: 'https://storage/m.jpg',
      );
      final result = await criarUseCase().removerFoto();
      expect((result as Ok<UsuarioDetalheModel>).value.possuiFoto, isFalse);
      expect(repository.imagens, [null]);
    });

    test('carregar devolve o erro do detalhe', () async {
      repository.erroDetalhe = HttpServiceException(message: 'erroGeralApi', code: 500);
      final result = await criarUseCase().carregar();
      expect(UsuarioUseCase.mensagemErro((result as Error).error), 'erroGeralApi');
    });

    test('salvarDados grava sem espaços nas pontas e não chama a API sem alteração', () async {
      final useCase = criarUseCase();
      final atual = repository.usuario;
      final igual = await useCase.salvarDados(atual: atual, nome: ' Maria da Silva ', usuario: 'maria ');
      expect(igual, isA<Ok<UsuarioDetalheModel>>());
      expect(repository.detalhesGravados, isEmpty);

      final result = await useCase.salvarDados(atual: atual, nome: '  Maria Souza ', usuario: ' maria.souza ');
      expect((result as Ok<UsuarioDetalheModel>).value.udetNome, 'Maria Souza');
      expect(repository.detalhesGravados.single.toJson(), {'udetNome': 'Maria Souza', 'udetUsuario': 'maria.souza'});
      expect(UsuarioSession.instance.usuarioDetalhe?.udetUsuario, 'maria.souza');
    });

    test('salvarDados valida antes de chamar a API e repassa o 409', () async {
      final useCase = criarUseCase();
      final invalido = await useCase.salvarDados(atual: repository.usuario, nome: 'Maria', usuario: 'm');
      expect(UsuarioUseCase.mensagemErro((invalido as Error).error), 'nomeUsuarioInvalido');
      expect(repository.detalhesGravados, isEmpty);

      final duplicado = await useCase.salvarDados(atual: repository.usuario, nome: 'Maria', usuario: 'Joao');
      expect(UsuarioUseCase.mensagemErro((duplicado as Error).error), 'nomeUsuarioDuplicado');
    });

    test('alterarSenha valida, criptografa as duas senhas e repassa senha atual inválida', () async {
      final useCase = criarUseCase();
      final igual = await useCase.alterarSenha(senhaAtual: 'segredo', novaSenha: 'segredo', confirmacao: 'segredo');
      expect(UsuarioUseCase.mensagemErro((igual as Error).error), 'novaSenhaIgualAtual');
      expect(repository.senhas, isEmpty);

      final errada = await useCase.alterarSenha(senhaAtual: 'errada', novaSenha: 'nova123', confirmacao: 'nova123');
      expect(UsuarioUseCase.mensagemErro((errada as Error).error), 'senhaAtualInvalida');

      final ok = await useCase.alterarSenha(senhaAtual: 'segredo', novaSenha: 'nova123', confirmacao: 'nova123');
      expect(ok, isA<Ok<void>>());
      expect(repository.senhas.last, (atual: 'segredo', nova: 'nova123'));
      expect(repository.senha, 'nova123');
    });

    test('salvarConfiguracao inclui a primeira e altera a existente', () async {
      final useCase = criarUseCase();
      final incluida = await useCase.salvarConfiguracao(
        UsuarioUseCase.configuracaoPadrao.copyWith(emailLeitura: false),
      );
      expect((incluida as Ok<UsuarioConfiguracaoModel>).value.uconId, 1);
      expect(repository.inclusoes.single.emailLeitura, isFalse);

      await useCase.salvarConfiguracao(incluida.value.copyWith(quantidadeLogsAcesso: 100));
      expect(repository.alteracoes.single.uconId, 1);
      expect(repository.alteracoes.single.quantidadeLogsAcesso, 100);
    });

    test('salvarConfiguracao com 409 (gravada em outro aparelho) lê a existente e altera', () async {
      repository.gravadaEmOutroAparelho = UsuarioUseCase.configuracaoPadrao.copyWith(uconId: 9);
      final result = await criarUseCase().salvarConfiguracao(
        UsuarioUseCase.configuracaoPadrao.copyWith(emailVersiculo: false),
      );
      expect((result as Ok<UsuarioConfiguracaoModel>).value.uconId, 9);
      expect(repository.alteracoes.single.emailVersiculo, isFalse);
    });

    test('textos: iniciais, opções de quantidade e alteração', () {
      expect(UsuarioUseCase.iniciais(repository.usuario), 'MS');
      expect(
        UsuarioUseCase.iniciais(
          const UsuarioDetalheModel(
            usuaId: 1,
            usuaUuid: '',
            usuaEmail: 'ze@x.com',
            usuaAtivo: true,
            udetNome: '',
            udetUsuario: '',
          ),
        ),
        'Z',
      );
      expect(UsuarioUseCase.opcoesQuantidade(30), [0, 10, 25, 30, 50, 100, 200, 500]);
      expect(UsuarioUseCase.opcoesQuantidade(50), UsuarioUseCase.quantidadesSugeridas);
      expect(UsuarioUseCase.dadosAlterados(repository.usuario, 'Maria da Silva ', 'maria'), isFalse);
      expect(UsuarioUseCase.dadosAlterados(repository.usuario, 'Maria', 'maria'), isTrue);
    });
  });

  group('UsuarioViewmodel', () {
    test('carrega ao ser criado e edita a configuração sem gravar', () async {
      final vm = criar();
      await pumpEventQueue();
      expect(vm.detalhe?.usuaEmail, 'maria@biblia.com');
      expect(vm.configuracaoPadrao, isTrue);
      expect(vm.configuracaoAlterada, isTrue, reason: 'configuração padrão ainda não gravada');

      vm.alterarOpcao(UsuarioConfiguracaoOpcao.emailComunidade, false);
      vm.alterarQuantidade(UsuarioConfiguracaoQuantidade.logsNotificacao, 10);
      expect(vm.opcao(UsuarioConfiguracaoOpcao.emailComunidade), isFalse);
      expect(vm.quantidade(UsuarioConfiguracaoQuantidade.logsNotificacao), 10);
      expect(repository.inclusoes, isEmpty);

      await vm.salvarConfiguracaoCommand.execute();
      expect(vm.configuracaoPadrao, isFalse);
      expect(vm.configuracaoAlterada, isFalse);
      expect(repository.gravada?.emailComunidade, isFalse);

      vm.alterarOpcao(UsuarioConfiguracaoOpcao.leituraAberto, true);
      expect(vm.configuracaoAlterada, isTrue);
      vm.descartarConfiguracao();
      expect(vm.configuracaoAlterada, isFalse);
    });
  });

  group('UsuarioView', () {
    testWidgets('mostra as abas e os dados cadastrais, com e-mail só leitura', (tester) async {
      await montar(tester, criar());

      expect(find.text('meusDados'), findsOneWidget);
      expect(find.text('dadosCadastrais'), findsOneWidget);
      expect(find.text('senha'), findsNothing);
      expect(find.text('configuracoes'), findsOneWidget);
      expect(find.text('MS'), findsOneWidget);
      expect(find.text('@maria'), findsOneWidget);
      expect(find.text('maria@biblia.com'), findsOneWidget);
      expect(find.text('emailNaoAlteravel'), findsOneWidget);
      expect(find.text('0b6f-uuid'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Maria da Silva'), findsOneWidget);
    });

    testWidgets('copia o identificador da conta e avisa identificadorCopiado', (tester) async {
      String? copiado;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (chamada) async {
        if (chamada.method == 'Clipboard.setData') copiado = (chamada.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await montar(tester, criar());

      await tester.tap(find.byTooltip('copiar'));
      await tester.pump();

      expect(copiado, '0b6f-uuid');
      expect(find.text('identificadorCopiado'), findsOneWidget);
    });

    testWidgets('salva nome e usuário alterados e avisa dadosSalvos', (tester) async {
      await montar(tester, criar());

      await tester.enterText(find.widgetWithText(TextFormField, 'Maria da Silva'), 'Maria Souza');
      await tester.enterText(find.widgetWithText(TextFormField, 'maria'), 'maria.souza');
      await tester.pump();
      await tester.tap(find.byTooltip('salvar'));
      await tester.pumpAndSettle();

      expect(repository.detalhesGravados.single.udetUsuario, 'maria.souza');
      expect(find.text('dadosSalvos'), findsOneWidget);
      expect(find.text('@maria.souza'), findsOneWidget);
    });

    testWidgets('foto: escolhe pelo avatar, avisa fotoAtualizada e depois remove (fotoRemovida)', (tester) async {
      seletor.escolhido = (nome: 'foto.jpg', tamanho: _foto.length, ler: () async => _foto);
      await montar(tester, criar());

      await tester.tap(find.byTooltip('fotoPerfil'));
      await tester.pumpAndSettle();
      expect(find.text('removerFoto'), findsNothing);
      await tester.tap(find.text('escolherFoto'));
      await tester.pumpAndSettle();
      expect(repository.imagens.single, same(_comprimida));
      expect(find.text('fotoAtualizada'), findsOneWidget);

      await tester.tap(find.byTooltip('fotoPerfil'));
      await tester.pumpAndSettle();
      expect(find.text('trocarFoto'), findsOneWidget);
      await tester.tap(find.text('removerFoto'));
      await tester.pumpAndSettle();
      expect(repository.imagens.last, isNull);
      expect(find.text('fotoRemovida'), findsOneWidget);
    });

    testWidgets('foto: "Ver foto" só com foto e abre a imagem grande em tela cheia', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.byTooltip('fotoPerfil'));
      await tester.pumpAndSettle();
      expect(find.text('verFoto'), findsNothing);
      Navigator.of(tester.element(find.text('tirarFoto'))).pop();
      await tester.pumpAndSettle();

      await repository.alterarImagem(_comprimida);
      await montar(tester, criar());
      await tester.tap(find.byTooltip('fotoPerfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('verFoto'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.widget<FotoView>(find.byType(FotoView)).url, 'https://storage/foto.jpg');
    });

    testWidgets('foto: tira com a câmera e avisa fotoAtualizada', (tester) async {
      seletor.escolhido = (nome: 'camera.jpg', tamanho: _foto.length, ler: () async => _foto);
      await montar(tester, criar());

      await tester.tap(find.byTooltip('fotoPerfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('tirarFoto'));
      await tester.pumpAndSettle();
      expect(seletor.cameras, [true]);
      expect(find.text('fotoAtualizada'), findsOneWidget);
    });

    testWidgets('foto: desistir da escolha não grava nem avisa', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.byTooltip('fotoPerfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('escolherFoto'));
      await tester.pumpAndSettle();
      expect(seletor.pedidos, 1);
      expect(repository.imagens, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('nome de usuário inválido mostra o erro no campo e não grava', (tester) async {
      await montar(tester, criar());

      await tester.enterText(find.widgetWithText(TextFormField, 'maria'), 'ma ria');
      await tester.pump();
      await tester.tap(find.byTooltip('salvar'));
      await tester.pumpAndSettle();

      expect(repository.detalhesGravados, isEmpty);
      expect(find.text('nomeUsuarioInvalido'), findsWidgets);
    });

    testWidgets('nome de usuário de outro usuário vira SnackBar', (tester) async {
      await montar(tester, criar());

      await tester.enterText(find.widgetWithText(TextFormField, 'maria'), 'joao');
      await tester.pump();
      await tester.tap(find.byTooltip('salvar'));
      await tester.pumpAndSettle();

      expect(find.text('nomeUsuarioDuplicado'), findsOneWidget);
    });

    testWidgets('configurações: aviso de padrão, troca uma opção e salva', (tester) async {
      await montar(tester, criar());
      await abrirAba(tester, 'configuracoes');

      expect(find.text('configuracaoPadraoAviso'), findsOneWidget);
      expect(find.text('avisosPorEmail'), findsOneWidget);
      await tester.tap(find.text('configEmailVersiculo'));
      await tester.pump();
      await tester.tap(find.byTooltip('salvar'));
      await tester.pumpAndSettle();

      expect(repository.inclusoes.single.emailVersiculo, isFalse);
      expect(find.text('configuracoesSalvas'), findsOneWidget);
      expect(find.text('configuracaoPadraoAviso'), findsNothing);
    });

    testWidgets('erro no primeiro carregamento mostra tentar novamente', (tester) async {
      repository.erroDetalhe = HttpServiceException(message: 'erroGeralApi', code: 500);
      await montar(tester, criar());

      expect(find.text('erroGeralApi'), findsOneWidget);
      repository.erroDetalhe = null;
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('@maria'), findsOneWidget);
    });
  });
}
