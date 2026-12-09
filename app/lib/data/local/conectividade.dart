import 'dart:async';

import 'package:commons/commons.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:service/service.dart';

/// Estado da conexão do aparelho.
///
/// Serve para não esperar o timeout quando o aparelho está sem conexão, para sincronizar quando ela volta e para
/// avisar o usuário de que está offline.
abstract interface class Conectividade {
  /// Último estado conhecido; começa como conectado até a primeira verificação.
  bool get online;

  /// Emite a cada mudança de estado (true = conectado).
  Stream<bool> get mudancas;

  /// Consulta o estado atual e atualiza [online].
  Future<bool> verificar();
}

/// Testa se a API responde de fato (true = respondeu).
typedef TesteConexao = Future<bool> Function();

/// [TesteConexao] pela raiz da API (`ApiCore.healt`): qualquer resposta HTTP, mesmo de erro, conta como conectado;
/// só a falta de resposta (sem rede, DNS, timeout) conta como offline.
Future<bool> testarConexaoApi() async {
  final result = await DioProvider.of(ApiCore.healt).request(verb: Verb.get, timeout: 5);
  return switch (result) {
    Ok() => true,
    Error(error: HttpServiceException(code: final code)) => code != null,
    Error() => false,
  };
}

/// [Conectividade] pelo `connectivity_plus`, com o [TesteConexao] opcional.
///
/// - Com [TesteConexao], quem decide é a API: online só se ela responder (Wi-Fi sem internet ou API fora do ar contam
///   como offline). O estado da rede do plugin é só uma dica, porque ele pode dizer "sem rede" por engano (ex.:
///   simulador do iOS depois de um restart); sem rede de verdade, o teste falha na hora.
/// - Sem [TesteConexao], vale o estado da rede do plugin.
/// - Offline: testa de novo a cada [intervaloNovoTeste], porque a volta da API não gera evento de rede.
class ConectividadePlus implements Conectividade {
  ConectividadePlus({
    Connectivity? connectivity,
    TesteConexao? testeConexao,
    this.intervaloNovoTeste = const Duration(seconds: 30),
  }) : _connectivity = connectivity ?? Connectivity(),
       _teste = testeConexao;

  final Connectivity _connectivity;
  final TesteConexao? _teste;
  final Duration intervaloNovoTeste;

  final _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _plugin;
  Timer? _novoTeste;
  bool _online = true;

  /// Cada avaliação recebe um número; só a mais recente muda o estado (uma antiga pode terminar depois).
  int _avaliacao = 0;

  @override
  bool get online => _online;

  @override
  Stream<bool> get mudancas {
    _ouvirRede();
    return _controller.stream;
  }

  static bool _conectado(List<ConnectivityResult> resultados) => resultados.any((r) => r != ConnectivityResult.none);

  @override
  Future<bool> verificar() async {
    _ouvirRede();
    final List<ConnectivityResult> resultados;
    try {
      resultados = await _connectivity.checkConnectivity();
    } catch (_) {
      // Sem o plugin (ex.: testes), assume conectado e deixa a API decidir.
      _definir(true);
      return true;
    }
    return _avaliar(resultados);
  }

  void _ouvirRede() {
    try {
      _plugin ??= _connectivity.onConnectivityChanged.listen(
        (resultados) => unawaited(_avaliar(resultados)),
        onError: (Object _) {},
      );
    } catch (_) {
      // Sem o plugin: segue só com as verificações manuais.
    }
  }

  Future<bool> _avaliar(List<ConnectivityResult> resultados) async {
    final avaliacao = ++_avaliacao;
    var online = _conectado(resultados);
    final teste = _teste;
    if (teste != null) {
      try {
        online = await teste();
      } catch (error) {
        Log.print(error.toString(), name: kApp, title: 'Teste de conexão');
        online = false;
      }
    }
    if (avaliacao == _avaliacao) _definir(online);
    return online;
  }

  void _definir(bool online) {
    _novoTeste?.cancel();
    if (!online) _novoTeste = Timer(intervaloNovoTeste, () => unawaited(verificar()));
    if (online == _online) return;
    _online = online;
    _controller.add(online);
  }
}
