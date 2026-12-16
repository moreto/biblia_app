/// Configuração do app vinda de `GET /v1/configuracao-app`, mantida em memória durante a execução.
///
/// Fica separada de [AuthSession] porque não depende do usuário: é lida antes do login e não é apagada no logoff.
class AppSession {
  AppSession._();

  static final AppSession instance = AppSession._();

  String? _cryptKey;
  String? _cryptKeyB64;
  String? _accessTokenId;
  String? _idioma;

  String? get cryptKey => _cryptKey;

  /// Chave AES-256 (base64, 32 bytes) compartilhada com a API para criptografar a senha.
  String? get cryptKeyB64 => _cryptKeyB64;

  /// Access token devolvido pela API. Antes da primeira leitura o header vai vazio.
  String? get accessTokenId => _accessTokenId;

  /// Idioma do app na forma da API (`pt_br`, `en_us` ou `es_es`), enviado no header `x-idioma` de toda requisição:
  /// a API usa nos e-mails e mensagens pedidos pela própria pessoa. Nulo até o app informar (o header não vai).
  String? get idioma => _idioma;

  /// Grava o idioma do app (ver [idioma]). Não é apagado em [clear]: não depende da configuração da API.
  void setIdioma(String? idioma) => _idioma = (idioma?.isEmpty ?? true) ? null : idioma;

  /// A configuração já foi lida da API.
  bool get isLoaded => _cryptKeyB64?.isNotEmpty ?? false;

  /// Lê a configuração da API (registrado pelo app). Usado por [garantirCarregada].
  Future<void> Function()? carregador;

  Future<void>? _carregando;

  /// Carrega a configuração pelo [carregador] se ainda não estiver em memória. Chamadas simultâneas esperam a
  /// mesma leitura. Assim, uma chamada que precisa do access token não sai com o header vazio só porque a leitura
  /// da abertura do app falhou ou não terminou (ex.: reload, API fora do ar).
  Future<void> garantirCarregada() {
    final carregar = carregador;
    if (isLoaded || carregar == null) return Future.value();
    return _carregando ??= carregar().whenComplete(() => _carregando = null);
  }

  void setConfiguracao({String? cryptKey, required String cryptKeyB64, String? accessTokenId}) {
    if (cryptKeyB64.isEmpty) {
      throw ArgumentError('configuracaoAppInvalida');
    }

    _cryptKey = cryptKey;
    _cryptKeyB64 = cryptKeyB64;
    _accessTokenId = (accessTokenId?.isEmpty ?? true) ? null : accessTokenId;
  }

  void clear() {
    _cryptKey = null;
    _cryptKeyB64 = null;
    _accessTokenId = null;
  }
}
