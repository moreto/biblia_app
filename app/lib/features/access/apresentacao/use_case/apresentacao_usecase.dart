import 'package:app/config/leitura_preferencia.dart';
import 'package:app/config/tema_preferencia.dart';
import 'package:commons/commons.dart';

import '../repository/apresentacao_repository.dart';

/// Uma tela da apresentação: ícone (chave de `IconsMap.mdiIcons`) e as chaves de tradução do título e do texto.
class ApresentacaoSlide {
  const ApresentacaoSlide({required this.icone, required this.titulo, required this.texto});

  final String icone;
  final String titulo;
  final String texto;
}

/// Regras da apresentação do app, exibida no primeiro acesso ao dispositivo:
/// - [carregar] (antes do `runApp`) lê se ela já foi vista; o roteador consulta [pendente] de forma síncrona;
/// - [concluir] (ao terminar ou pular) grava a marcação. Se a gravação falhar, a apresentação não volta nesta
///   execução do app, só na próxima abertura;
/// - a tela e o botão "Criar conta" só aparecem para quem não está logado ([mostrarCriarConta]);
/// - a primeira tela traz a escolha do tema ([tema]/[escolherTema]), que vale na hora.
class ApresentacaoUseCase {
  ApresentacaoUseCase({required this.apresentacaoRepository, this.temaPreferencia, bool Function()? usuarioLogado})
    : _usuarioLogado = usuarioLogado ?? (() => AuthSession.instance.isLogged) {
    Log.print(super.runtimeType);
  }

  final ApresentacaoRepository apresentacaoRepository;

  /// Onde o tema escolhido é guardado; nulo (nos testes) não mostra a escolha.
  final TemaPreferencia? temaPreferencia;

  /// Sessão do usuário; injetável para testes.
  final bool Function() _usuarioLogado;

  /// Telas na ordem de exibição: os recursos de maior interesse para quem está chegando. Ficam de fora os de apoio
  /// (mensagens, fale conosco, meus dados, privacidade e preferências).
  static const recursos = [
    ApresentacaoSlide(
      icone: 'book-heart-outline',
      titulo: 'apresentacaoBoasVindas',
      texto: 'apresentacaoBoasVindasTexto',
    ),
    // Leitura bíblica e histórico de leitura.
    ApresentacaoSlide(icone: 'book-open-variant', titulo: 'apresentacaoLeitura', texto: 'apresentacaoLeituraTexto'),
    // Marca-texto, anotações e tags (tela "Minhas anotações"), salvos na conta.
    ApresentacaoSlide(icone: 'note-text-outline', titulo: 'apresentacaoAnotacoes', texto: 'apresentacaoAnotacoesTexto'),
    // Busca de texto na Bíblia.
    ApresentacaoSlide(icone: 'text-search', titulo: 'apresentacaoBusca', texto: 'apresentacaoBuscaTexto'),
    // Oração e versículo do dia.
    ApresentacaoSlide(icone: 'hands-pray', titulo: 'apresentacaoDoDia', texto: 'apresentacaoDoDiaTexto'),
    ApresentacaoSlide(icone: 'music-note', titulo: 'apresentacaoMusica', texto: 'apresentacaoMusicaTexto'),
    // Indicações de versículos, renomados e compartilhamento de versículos.
    ApresentacaoSlide(
      icone: 'comment-quote-outline',
      titulo: 'apresentacaoCompartilhe',
      texto: 'apresentacaoCompartilheTexto',
    ),
    ApresentacaoSlide(
      icone: 'book-account-outline',
      titulo: 'apresentacaoGrupoLeitura',
      texto: 'apresentacaoGrupoLeituraTexto',
    ),
    // Minhas comunidades e encontrar comunidades.
    ApresentacaoSlide(
      icone: 'account-group-outline',
      titulo: 'apresentacaoComunidade',
      texto: 'apresentacaoComunidadeTexto',
    ),
    ApresentacaoSlide(icone: 'book-alphabet', titulo: 'apresentacaoDicionario', texto: 'apresentacaoDicionarioTexto'),
    // Lembrete diário de leitura (Meus dados → Configurações).
    ApresentacaoSlide(icone: 'bell-outline', titulo: 'apresentacaoLembrete', texto: 'apresentacaoLembreteTexto'),
  ];

  /// Última tela para quem não está logado: convida a criar a conta.
  static const conta = ApresentacaoSlide(
    icone: 'account-plus-outline',
    titulo: 'apresentacaoConta',
    texto: 'apresentacaoContaTexto',
  );

  /// [recursos] e, para quem não está logado, a tela [conta].
  List<ApresentacaoSlide> get slides => [...recursos, if (mostrarCriarConta) conta];

  bool _pendente = false;

  /// A apresentação ainda não foi vista neste dispositivo (falso até [carregar] terminar).
  bool get pendente => _pendente;

  bool get mostrarCriarConta => !_usuarioLogado();

  /// Mostra a escolha do tema na primeira tela.
  bool get mostrarTema => temaPreferencia != null;

  /// Tema atual do app.
  TemaApp get tema => temaPreferencia?.tema ?? TemaApp.sistema;

  /// Aplica e grava o tema escolhido.
  void escolherTema(TemaApp tema) => temaPreferencia?.setTema(tema);

  /// Lê a marcação gravada. Erro de leitura não mostra a apresentação, para não exibi-la a cada abertura.
  Future<void> carregar() async {
    try {
      _pendente = !await apresentacaoRepository.vista();
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
      _pendente = false;
    }
  }

  /// Marca a apresentação como vista. Sempre devolve sucesso: falha ao gravar só vai para o log.
  Future<Result<void>> concluir() async {
    _pendente = false;
    try {
      await apresentacaoRepository.marcarVista();
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    return const Result.ok(null);
  }
}
