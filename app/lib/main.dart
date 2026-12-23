import 'dart:async';

import 'package:app/app.dart';
import 'package:app/config/acesso_offline.dart';
import 'package:app/config/app_config.dart';
import 'package:app/config/bloqueio.dart';
import 'package:app/config/dependencies.dart';
import 'package:app/config/splash.dart';
import 'package:app/data/local/conectividade.dart';
import 'package:app/features/access/apresentacao/use_case/apresentacao_usecase.dart';
import 'package:app/features/access/configuracao_app/repository/configuracao_app_repository.dart';
import 'package:app/features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import 'package:app/features/access/login/use_case/fundo_login.dart';
import 'package:app/features/biblia/biblia_leitura/offline/leitura_sincronizacao.dart';
import 'package:app/features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import 'features/plano/use_case/plano_usecase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // O splash aparece já, enquanto o app carrega; o MyApp entra no lugar dele no fim do main.
  final splash = Stopwatch()..start();
  runApp(const SplashApp());
  // await DeviceInfo.instance.initialize();
  configDependencies();
  // Aplica o tema e o idioma escolhidos pelo usuário já na abertura do app.
  await locator<AppConfig>().load();
  // Antes do runApp: o roteador abre a apresentação no primeiro acesso ao dispositivo e, sem login, a leitura
  // offline (se o usuário já entrou e baixou uma versão). O teste de conexão roda junto.
  final conectividade = locator<Conectividade>();
  // A biometria guardada no aparelho: a tela de login oferece "Entrar com biometria".
  await (
    locator<ApresentacaoUseCase>().carregar(),
    locator<AcessoOffline>().carregar(),
    conectividade.verificar(),
    locator<Bloqueio>().carregar(),
  ).wait;
  // Chaves do app (criptografia e access token). Precisa terminar antes do runApp: as traduções e as demais
  // rotas fora da área logada usam o x-access-token que vem daqui. Se falhar (ex.: sem rede), login/registro
  // tentam de novo antes de criptografar a senha. Offline nem tenta, para o app abrir na hora.
  final configuracaoApp = ConfiguracaoAppUseCase(configuracaoAppRepository: locator<ConfiguracaoAppRepository>());
  Future<void> carregarConfiguracao() async {
    if (await configuracaoApp.carregar() case Error(:final error)) {
      Log.print(error.toString(), name: kApp, title: 'Configuração do app não carregada');
    }
  }

  // Se não carregar agora (offline, API fora do ar), a próxima chamada que precisar do access token carrega antes.
  AppSession.instance.carregador = carregarConfiguracao;
  if (conectividade.online) {
    await carregarConfiguracao();
    // O fundo do login: sorteia e baixa enquanto o splash aparece, sem segurar o splash (se não terminar a tempo, o
    // login usa a imagem quando ela chegar).
    unawaited(locator<FundoLogin>().preparar());
  }
  // Abriu offline (ou a configuração falhou): carrega quando a conexão voltar (já carregada, não chama a API).
  conectividade.mudancas.where((online) => online).listen((_) => unawaited(carregarConfiguracao()));
  // Leitura offline: envia as marcações pendentes quando a conexão volta e quando o app volta ao primeiro plano.
  final sincronizacao = locator<LeituraSincronizacao>();
  unawaited(sincronizacao.iniciar());
  // Marca-texto, anotações e tags: sincroniza com a conta ao abrir, quando a conexão volta e ao voltar ao app.
  final marcacoes = locator<MarcacaoSincronizacao>()..iniciar();
  AppLifecycleListener(
    onResume: () {
      // Testa a conexão de novo (o aviso de offline e a sincronização acompanham a mudança).
      unawaited(conectividade.verificar());
      sincronizacao.agendar();
      marcacoes.agendar();
    },
  );
  // Assinaturas: passa a ouvir as compras avisadas pela loja (também as pendentes de antes, ao abrir).
  locator<PlanoUseCase>().iniciar();
  if (kSplashMinimo - splash.elapsed case final resto when resto > Duration.zero) await Future.delayed(resto);
  runApp(const MyApp());
}
