import 'routes.dart';

/// Rotas acessíveis sem login. Todas as demais exigem sessão
/// (as APIs `loggedArea` falham com `headerInvalido` sem token).
/// `/` (splash) não tem tela própria: fica fora daqui para ir à home (ou à dashboard, se logado).
const Set<String> kPublicRoutes = {Routes.home, Routes.login, Routes.registro, Routes.apresentacao};

/// Rotas que abrem sem login quando a leitura offline está disponível (o usuário já entrou e baixou uma versão,
/// veja `AcessoOffline`): a leitura e as telas dela que funcionam só com o que está no aparelho.
const Set<String> kOfflineRoutes = {
  Routes.bibliaLeitura,
  Routes.configuracoesLeitura,
  Routes.versaoBiblia,
  Routes.vozNarracao,
  Routes.historicoLeitura,
  Routes.minhasAnotacoes,
};

/// Rotas de acesso que não fazem sentido para quem já está logado.
const Set<String> _accessRoutes = {Routes.splash, Routes.home, Routes.login};

/// Rotas de entrada do app: no primeiro acesso ([authRedirect] com `apresentacaoPendente`) vão para a apresentação.
const Set<String> _entryRoutes = {Routes.splash, Routes.home, Routes.dashboard};

/// Decide o redirecionamento do GoRouter a partir da rota pedida, da sessão, de a apresentação do app ainda não ter
/// sido vista no dispositivo ([apresentacaoPendente]) e de a leitura offline sem login estar disponível
/// ([leituraOffline]).
/// Retorna `null` quando a navegação pode seguir.
String? authRedirect({
  required String path,
  required bool isLogged,
  bool apresentacaoPendente = false,
  bool leituraOffline = false,
}) {
  if (apresentacaoPendente && _entryRoutes.contains(path)) {
    return Routes.apresentacao;
  }
  if (!isLogged) {
    if (leituraOffline && kOfflineRoutes.contains(path)) return null;
    return kPublicRoutes.contains(path) ? null : Routes.home;
  }
  if (_accessRoutes.contains(path)) {
    return Routes.dashboard;
  }
  return null;
}
