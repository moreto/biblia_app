import 'routes.dart';

/// Rotas acessíveis sem login. Todas as demais exigem sessão
/// (as APIs `loggedArea` falham com `headerInvalido` sem token).
/// `/` (splash) não tem tela própria: fica fora daqui para ir à home (ou à dashboard, se logado).
const Set<String> kPublicRoutes = {Routes.home, Routes.login, Routes.registro, Routes.apresentacao};

/// Rotas de acesso que não fazem sentido para quem já está logado.
const Set<String> _accessRoutes = {Routes.splash, Routes.home, Routes.login};

/// Rotas de entrada do app: no primeiro acesso ([authRedirect] com `apresentacaoPendente`) vão para a apresentação.
const Set<String> _entryRoutes = {Routes.splash, Routes.home, Routes.dashboard};

/// Decide o redirecionamento do GoRouter a partir da rota pedida, da sessão e de a apresentação do app ainda não ter
/// sido vista no dispositivo ([apresentacaoPendente]).
/// Retorna `null` quando a navegação pode seguir.
String? authRedirect({required String path, required bool isLogged, bool apresentacaoPendente = false}) {
  if (apresentacaoPendente && _entryRoutes.contains(path)) {
    return Routes.apresentacao;
  }
  if (!isLogged) {
    return kPublicRoutes.contains(path) ? null : Routes.home;
  }
  if (_accessRoutes.contains(path)) {
    return Routes.dashboard;
  }
  return null;
}
