import 'package:commons/commons.dart';

enum HeaderType { minimal, basicInfo, loggedUser, loggedArea }

/// A API publicada (Vercel, banco no Supabase).
const String kVercelHost = 'https://revelata-api.vercel.app/api';

/// Builds de release (os da loja): sempre a API publicada. O `app/build.sh` passa
/// `--dart-define=API_HOST=<kVercelHost>`, confere esta linha antes do build e a URL dentro do APK/AAB depois.
/// Não troque por um servidor local: para testar outro servidor use o [kDesHost] (debug).
const String kPrdHost = String.fromEnvironment('API_HOST', defaultValue: kVercelHost);

/// Builds de debug (`flutter run`): escolha uma das linhas abaixo. Não afeta o release.
const String kDesHost = kVercelHost;

// internet roteada do celular
// const String kDesHost = 'http://10.0.2.2:3000/api';
// const String kDesHost = 'http://172.20.10.14:3000/api';

// acesso externo (servidor de casa)
// const String kDesHost = 'http://mmoreto.duckdns.org:3000/api';

// interno / localhost
// const String kDesHost = 'http://192.168.1.100:3000/api';

enum ApiCore {
  // Pública (fora da área logada)
  configuracaoApp('/v1/configuracao-app', kDesHost, kPrdHost, HeaderType.minimal),
  funcionalidade('/v1/funcionalidade', kDesHost, kPrdHost, HeaderType.minimal),
  healt('', kDesHost, kPrdHost, HeaderType.minimal),

  // Pública (fora da área logada): a API valida só o x-access-token.
  login('/v1/acesso/login', kDesHost, kPrdHost, HeaderType.basicInfo),
  // Esqueci a senha: pede o código por e-mail e depois confirma o código junto com a nova senha.
  esqueciSenha('/v1/acesso/esqueci-senha', kDesHost, kPrdHost, HeaderType.basicInfo),
  esqueciSenhaConfirmar('/v1/acesso/esqueci-senha/confirmar', kDesHost, kPrdHost, HeaderType.basicInfo),
  // Cards da home (antes do login): o mesmo sorteio de oracaoAleatoria, musicaAleatoria e versiculoAleatorio.
  musicaAleatoriaPublica('/v1/musica-publica/aleatoria', kDesHost, kPrdHost, HeaderType.basicInfo),
  oracaoAleatoriaPublica('/v1/oracao-publica/aleatoria', kDesHost, kPrdHost, HeaderType.basicInfo),
  versiculoAleatorioPublico('/v1/versiculo-publico/aleatorio', kDesHost, kPrdHost, HeaderType.basicInfo),
  // Imagem de fundo da tela de login (antes do login), sorteada pela API entre as da pasta `fundos/` do Storage.
  fundoAleatorio('/v1/fundo/aleatorio', kDesHost, kPrdHost, HeaderType.basicInfo),
  // O arquivo da imagem de fundo (`/<arquivo>`), baixado sem headers pelo cache de imagens.
  fundoImagem('/v1/fundo/imagem', kDesHost, kPrdHost, HeaderType.minimal),
  otpSend('/v1/otp/send', kDesHost, kPrdHost, HeaderType.basicInfo),
  otpVerify('/v1/otp/verify', kDesHost, kPrdHost, HeaderType.basicInfo),
  registro('/v1/acesso/registro', kDesHost, kPrdHost, HeaderType.basicInfo),
  traducao('/v1/traducao', kDesHost, kPrdHost, HeaderType.basicInfo),
  usuarioAtivacaoConfirmar('/v1/usuario-ativacao/confirmar', kDesHost, kPrdHost, HeaderType.basicInfo),

  // Area Logada (requere autenticação)
  bibliaBusca('/v1/biblia/busca', kDesHost, kPrdHost, HeaderType.loggedArea),
  bibliaCapitulo('/v1/biblia/capitulo', kDesHost, kPrdHost, HeaderType.loggedArea),
  bibliaIndice('/v1/biblia/indice', kDesHost, kPrdHost, HeaderType.loggedArea),
  bibliaLivro('/v1/biblia/livro', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidade('/v1/comunidade', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeContato('/v1/comunidade-contato', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeDenominacao('/v1/comunidade-denominacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeHumanograma('/v1/comunidade-humanograma', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeHumanogramaCargo('/v1/comunidade-humanograma-cargo', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Mensagem do usuário a uma pessoa da liderança (e-mail e mensagem no app, enviados pela API).
  comunidadeHumanogramaMensagem('/v1/comunidade-humanograma/mensagem', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeHumanogramaDto('/v1/comunidade-humanograma-dto', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEndereco('/v1/comunidade-endereco', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Agenda da comunidade: listagem (`/:comuId`), resumo (`/:comuId/resumo`), inclusão, alteração e exclusão
  // (`/:ceveId`); próximas datas do usuário; cancelar o evento; cancelar/remarcar uma data; responder e ver as
  // presenças (`/presenca/:ceveId?ocorrencia=`); check-in.
  comunidadeEvento('/v1/comunidade-evento', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoProximos('/v1/comunidade-evento/proximos', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoCancelar('/v1/comunidade-evento/cancelar', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoData('/v1/comunidade-evento/data', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoPresenca('/v1/comunidade-evento/presenca', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoCheckin('/v1/comunidade-evento/checkin', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoArquivo('/v1/comunidade-evento-arquivo', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoArquivoEnvio('/v1/comunidade-evento-arquivo/envio', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoArquivoCapa('/v1/comunidade-evento-arquivo/capa', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeEventoArquivoTexto('/v1/comunidade-evento-arquivo/texto', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Imagens da comunidade: lista (`/:comuId`), confirmação e exclusão (`/:cimaId`); envio, capa e texto.
  comunidadeImagem('/v1/comunidade-imagem', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeImagemEnvio('/v1/comunidade-imagem/envio', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeImagemCapa('/v1/comunidade-imagem/capa', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeImagemTexto('/v1/comunidade-imagem/texto', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeTipo('/v1/comunidade-tipo', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeUsuario('/v1/comunidade/usuario', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeUsuarioVinculo('/v1/comunidade-usuario', kDesHost, kPrdHost, HeaderType.loggedArea),
  comunidadeSolicitacao('/v1/comunidade-solicitacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  pais('/v1/pais', kDesHost, kPrdHost, HeaderType.loggedArea),
  estado('/v1/estado', kDesHost, kPrdHost, HeaderType.loggedArea),
  municipio('/v1/municipio', kDesHost, kPrdHost, HeaderType.loggedArea),
  configuracao('/v1/configuracao', kDesHost, kPrdHost, HeaderType.loggedArea),
  configuracaoItem('/v1/configuracao-item', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Moderação: qualquer usuário denuncia; a fila (GET/PUT) é só do perfil Administrador (403 acessoNegado).
  denuncia('/v1/denuncia', kDesHost, kPrdHost, HeaderType.loggedArea),
  moderacao('/v1/moderacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Confere sem gravar a mensagem de um compartilhamento; login opcional na API (o card também aparece sem login).
  moderacaoTexto('/v1/moderacao/texto', kDesHost, kPrdHost, HeaderType.basicInfo),
  dicionarioBusca('/v1/dicionario/busca', kDesHost, kPrdHost, HeaderType.loggedArea),
  dicionarioPalavra('/v1/dicionario/palavra', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Fale Conosco: o POST é público, mas com o token a API grava o usuário (e o chamado aparece em "meus").
  faleConosco('/v1/fale-conosco', kDesHost, kPrdHost, HeaderType.loggedUser),
  faleConoscoMeus('/v1/fale-conosco/meus', kDesHost, kPrdHost, HeaderType.loggedUser),
  // Atendimento do Fale Conosco: a API pode recusar o acesso (403 acessoNegado).
  faleConoscoInteracao('/v1/fale-conosco-interacao', kDesHost, kPrdHost, HeaderType.loggedUser),
  faleConoscoInteracaoSolicitante('/v1/fale-conosco-interacao/solicitante', kDesHost, kPrdHost, HeaderType.loggedUser),
  // Grupos de leitura: GET sem id lista os grupos do usuário do token (dono ou participante).
  leitura('/v1/leitura', kDesHost, kPrdHost, HeaderType.loggedArea),
  leituraMarcacao('/v1/leitura-marcacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  leituraTag('/v1/leitura-tag', kDesHost, kPrdHost, HeaderType.loggedArea),
  leituraParticipante('/v1/leitura-participante', kDesHost, kPrdHost, HeaderType.loggedArea),
  leituraAgenda('/v1/leitura-agenda', kDesHost, kPrdHost, HeaderType.loggedArea),
  leituraAgendaAtividade('/v1/leitura-agenda-atividade', kDesHost, kPrdHost, HeaderType.loggedArea),
  livro('/v1/livro', kDesHost, kPrdHost, HeaderType.loggedArea),
  log('/v1/log', kDesHost, kPrdHost, HeaderType.loggedArea),
  menu('/v1/menu', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Dashboard personalizada: os cards que o usuário vê e a ordem (GET e PUT).
  dashboardCards('/v1/usuario-configuracao/dashboard', kDesHost, kPrdHost, HeaderType.loggedArea),
  mensagem('/v1/mensagem', kDesHost, kPrdHost, HeaderType.loggedArea),
  mensagemRecebidas('/v1/mensagem-usuario/recebidas', kDesHost, kPrdHost, HeaderType.loggedArea),
  mensagemNaoLidas('/v1/mensagem-usuario/nao-lidas', kDesHost, kPrdHost, HeaderType.loggedArea),
  mensagemUsuario('/v1/mensagem-usuario', kDesHost, kPrdHost, HeaderType.loggedArea),
  mensagemTipo('/v1/mensagem-tipo', kDesHost, kPrdHost, HeaderType.loggedArea),
  musicaAleatoria('/v1/musica/aleatoria', kDesHost, kPrdHost, HeaderType.loggedArea),
  notificacao('/v1/notificacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  oracaoAleatoria('/v1/oracao/aleatoria', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Planos e assinaturas: planos à venda (`?tipo=usuario|comunidade`), plano do usuário, plano de uma comunidade
  // (`/:comuId`) e o registro da compra feita na loja.
  plano('/v1/plano', kDesHost, kPrdHost, HeaderType.loggedArea),
  planoVigente('/v1/plano/vigente', kDesHost, kPrdHost, HeaderType.loggedArea),
  planoComunidade('/v1/plano/comunidade', kDesHost, kPrdHost, HeaderType.loggedArea),
  planoAssinatura('/v1/plano/assinatura', kDesHost, kPrdHost, HeaderType.loggedArea),
  renomado('/v1/renomado', kDesHost, kPrdHost, HeaderType.loggedArea),
  testamento('/v1/testamento', kDesHost, kPrdHost, HeaderType.loggedArea),
  usuarioBusca('/v1/usuario/busca', kDesHost, kPrdHost, HeaderType.loggedArea),
  // Dados (e-mail, nome) do usuário do token.
  usuarioDetalhe('/v1/usuario/usuario-detalhe-by-id', kDesHost, kPrdHost, HeaderType.loggedUser),
  // Meus dados: alteração do nome completo e do nome de usuário (PUT), da senha (PUT) e das configurações do
  // usuário do token (GET, POST e PUT).
  usuarioDetalheAlterar('/v1/usuario/usuario-detalhe', kDesHost, kPrdHost, HeaderType.loggedUser),
  // Foto do perfil (PUT, base64 da foto e da miniatura; vazios removem).
  usuarioImagem('/v1/usuario/imagem', kDesHost, kPrdHost, HeaderType.loggedUser),
  acessoSenha('/v1/acesso/senha', kDesHost, kPrdHost, HeaderType.loggedUser),
  usuarioConfiguracao('/v1/usuario-configuracao', kDesHost, kPrdHost, HeaderType.loggedUser),
  usuarioConsentimento('/v1/usuario-consentimento', kDesHost, kPrdHost, HeaderType.loggedUser),
  usuarioDispositivo('/v1/usuario-dispositivo', kDesHost, kPrdHost, HeaderType.loggedUser),
  versao('/v1/versao', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoAleatorio('/v1/versiculo/aleatorio', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoIndicacao('/v1/versiculo-indicacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoIndicacaoCapitulo('/v1/versiculo-indicacao/capitulo', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoIndicacaoUsuario('/v1/versiculo-indicacao-usuario', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoIndicacaoRecebidas('/v1/versiculo-indicacao-usuario/recebidas', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoRenomado('/v1/versiculo-renomado', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoReacao('/v1/versiculo-reacao', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoReacaoCapitulo('/v1/versiculo-reacao/capitulo', kDesHost, kPrdHost, HeaderType.loggedArea),
  versiculoReacaoLidos('/v1/versiculo-reacao/lidos', kDesHost, kPrdHost, HeaderType.loggedArea);

  const ApiCore(this.endpoint, this.des, this.prd, this.headerType);
  final String endpoint;
  final String des;
  final String prd;
  final HeaderType headerType;
}

class Header {
  static final Map<String, String> header = {
    'Access-Control-Allow-Origin': 'true',
    'Access-Control-Allow-Methods': '*',
    'Access-Control-Allow-Headers': '*',
    'Content-Type': 'application/json; charset=UTF-8',
    'Charset': 'utf-8',
  };

  static Map<String, String> getHeader(HeaderType headerType) {
    switch (headerType) {
      case HeaderType.minimal:
        return header;
      case HeaderType.basicInfo:
        return buildHeaders();
      case HeaderType.loggedUser:
        return buildHeadersLoggedUserOnly();
      case HeaderType.loggedArea:
        return buildHeadersLoggedUser();
    }
  }

  static Map<String, String> buildHeadersLoggedUser() {
    final session = AuthSession.instance;
    final token = session.token;
    final userId = session.userId;
    final emprId = session.emprId;
    if (token == null || userId == null) {
      throw StateError('headerInvalido');
    }

    return {...buildHeaders(), 'x-token': token, 'x-user': userId.toString(), 'x-empresa': emprId.toString()};
  }

  static Map<String, String> buildHeadersLoggedUserOnly() {
    final session = AuthSession.instance;
    final token = session.token;
    final userId = session.userId;
    if (token == null || userId == null) {
      throw StateError('headerInvalido');
    }

    return {...buildHeaders(), 'x-token': token, 'x-user': userId.toString()};
  }

  static Map<String, String> buildHeaders() {
    final idioma = AppSession.instance.idioma;
    return {
      ...header,
      'x-access-interface': 'App',
      'x-access-token': AppSession.instance.accessTokenId ?? kVazio,
      'x-idioma': ?idioma,
    };
  }
}
