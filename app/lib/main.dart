import 'dart:async';

import 'package:app/app.dart';
import 'package:app/config/app_config.dart';
import 'package:app/config/dependencies.dart';
import 'package:app/features/access/apresentacao/use_case/apresentacao_usecase.dart';
import 'package:app/features/access/configuracao_app/repository/configuracao_app_repository.dart';
import 'package:app/features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import 'package:app/features/biblia/biblia_leitura/offline/leitura_sincronizacao.dart';
import 'package:app/features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // await DeviceInfo.instance.initialize();
  configDependencies();
  // Aplica o tema e o idioma escolhidos pelo usuário já na abertura do app.
  await locator<AppConfig>().load();
  // Antes do runApp: o roteador abre a apresentação no primeiro acesso ao dispositivo.
  await locator<ApresentacaoUseCase>().carregar();
  // Chaves do app (criptografia e access token). Precisa terminar antes do runApp: as traduções e as demais
  // rotas fora da área logada usam o x-access-token que vem daqui. Se falhar (ex.: sem rede), login/registro
  // tentam de novo antes de criptografar a senha.
  await ConfiguracaoAppUseCase(configuracaoAppRepository: locator<ConfiguracaoAppRepository>()).carregar();
  // Leitura offline: envia as marcações pendentes quando a conexão volta e quando o app volta ao primeiro plano.
  final sincronizacao = locator<LeituraSincronizacao>();
  unawaited(sincronizacao.iniciar());
  // Marca-texto, anotações e tags: sincroniza com a conta ao abrir, quando a conexão volta e ao voltar ao app.
  final marcacoes = locator<MarcacaoSincronizacao>()..iniciar();
  AppLifecycleListener(
    onResume: () {
      sincronizacao.agendar();
      marcacoes.agendar();
    },
  );
  runApp(const MyApp());
}
