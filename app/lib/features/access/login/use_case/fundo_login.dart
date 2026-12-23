import 'package:commons/commons.dart';
import 'package:components/components.dart';

import '../repository/login_repository.dart';

/// Imagem de fundo da tela de login, preparada durante o splash: sorteia uma imagem na API e já a baixa para o cache
/// em disco, para o login abrir com ela pronta. Vale para toda a abertura do app (o login mostra sempre a mesma
/// imagem até o app ser aberto de novo).
///
/// Nunca lança: sem rede, sem imagens na API ou com erro, [url] fica null e o login tenta de novo ao abrir.
class FundoLogin {
  FundoLogin({required this.loginRepository, Future<void> Function(String url)? baixar})
    : _baixar = baixar ?? FotoCache.baixar;

  final LoginRepository loginRepository;
  final Future<void> Function(String url) _baixar;

  /// A imagem sorteada (já baixada ou ainda baixando); null antes do sorteio ou se ele falhou.
  String? _url;
  String? get url => _url;

  Future<String?>? _preparo;

  /// Sorteia e baixa a imagem uma vez; chamadas seguintes devolvem o mesmo resultado. Se o sorteio falhar, a próxima
  /// chamada tenta de novo.
  Future<String?> preparar() => _preparo ??= _sortearEBaixar();

  Future<String?> _sortearEBaixar() async {
    try {
      if (await loginRepository.fundoAleatorio() case Ok(value: final url)) {
        _url = url;
        // Se o download falhar, o login baixa de novo ao mostrar a imagem.
        await _baixar(url).catchError((Object erro) => Log.print('$erro', name: kApp, title: 'Fundo do login'));
        return url;
      }
    } catch (erro) {
      Log.print('$erro', name: kApp, title: 'Fundo do login');
    }
    _preparo = null;
    return null;
  }
}
