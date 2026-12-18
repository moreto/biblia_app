import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart' show FotoRemota, FotoView, ViewBottomActions;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../use_case/usuario_usecase.dart';
import '../usuario_view.dart';
import '../usuario_viewmodel.dart';

/// Aba "Dados cadastrais" da tela "Meus dados": cabeçalho (foto ou iniciais, nome, `@usuario` e situação da conta), e-mail e
/// identificador só leitura, e o formulário de nome completo e nome de usuário. Os campos ficam na
/// [UsuarioView], que grava pelo botão inferior ou pelo "concluir" do teclado ([onSalvar]).
class UsuarioDadosTab extends StatelessWidget {
  const UsuarioDadosTab({
    super.key,
    required this.viewModel,
    required this.formKey,
    required this.nomeController,
    required this.usuarioController,
    required this.onSalvar,
  });

  final UsuarioViewmodel viewModel;
  final GlobalKey<FormState> formKey;
  final TextEditingController nomeController;
  final TextEditingController usuarioController;
  final VoidCallback onSalvar;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final detalhe = viewModel.detalhe;
    if (detalhe == null) return const SizedBox.shrink();

    String? traduzir(String? chave) => chave == null ? null : strings.translate(chave);
    final habilitado = !viewModel.ocupado;

    return RefreshIndicator(
      onRefresh: viewModel.carregarCommand.execute,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // A pílula de ações flutua sobre o conteúdo: a lista termina abaixo dela.
        padding: EdgeInsets.only(bottom: ViewBottomActions.margemInferior(context, 16)),
        children: [
          _cabecalho(context, strings),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(strings.translate('meusDadosIntro'), style: Theme.of(context).textTheme.bodyMedium),
          ),
          Card(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Column(
              children: [
                _somenteLeitura(
                  context,
                  icone: UsuarioView.iconeEmail,
                  fallback: Icons.email_outlined,
                  titulo: strings.translate('email'),
                  valor: detalhe.usuaEmail,
                  ajuda: strings.translate('emailNaoAlteravel'),
                ),
                if (detalhe.usuaUuid.isNotEmpty)
                  _somenteLeitura(
                    context,
                    icone: UsuarioView.iconeIdentificador,
                    fallback: Icons.fingerprint,
                    titulo: strings.translate('identificadorConta'),
                    valor: detalhe.usuaUuid,
                    // Id longo (UUID): fonte menor, para caber, e botão de copiar no lugar do cadeado.
                    valorPequeno: true,
                    copiado: strings.translate('identificadorCopiado'),
                  ),
              ],
            ),
          ),
          Card(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  children: [
                    TextFormField(
                      controller: nomeController,
                      enabled: habilitado,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      maxLength: UsuarioUseCase.nomeMaximo,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: strings.translate('nomeCompleto'),
                        hintText: strings.translate('informeNomeCompleto'),
                        prefixIcon: UsuarioView.icone(UsuarioView.iconeNome, Icons.person_outline),
                      ),
                      validator: (valor) => traduzir(viewModel.validateNome(valor)),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: usuarioController,
                      enabled: habilitado,
                      autofillHints: const [AutofillHints.username],
                      autocorrect: false,
                      enableSuggestions: false,
                      maxLength: UsuarioUseCase.usuarioMaximo,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => onSalvar(),
                      decoration: InputDecoration(
                        labelText: strings.translate('nomeUsuario'),
                        hintText: strings.translate('informeNomeUsuario'),
                        helperText: strings.translate('nomeUsuarioInvalido'),
                        helperMaxLines: 2,
                        prefixIcon: UsuarioView.icone(UsuarioView.iconeUsuario, Icons.alternate_email),
                      ),
                      validator: (valor) => traduzir(viewModel.validateUsuario(valor)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabecalho(BuildContext context, AppLocalizations strings) {
    final detalhe = viewModel.detalhe!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final nome = detalhe.udetNome.isNotEmpty ? detalhe.udetNome : detalhe.usuaEmail;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _avatar(context, strings),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (detalhe.udetUsuario.isNotEmpty)
                    Text(
                      '@${detalhe.udetUsuario}',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                  const SizedBox(height: 6),
                  _situacao(context, strings, detalhe.usuaAtivo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Foto do perfil (miniatura) ou as iniciais, com o selo de câmera que abre as opções da foto.
  Widget _avatar(BuildContext context, AppLocalizations strings) {
    final detalhe = viewModel.detalhe!;
    final scheme = Theme.of(context).colorScheme;
    final iniciais = Text(
      viewModel.iniciais,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.bold),
    );
    final url = detalhe.usuaMiniatura ?? detalhe.usuaImagem;
    final ocupado = viewModel.gravandoFoto;
    final habilitado = !viewModel.ocupado;

    return Tooltip(
      message: strings.translate('fotoPerfil'),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: habilitado ? () => _opcoesFoto(context, strings) : null,
        child: SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            children: [
              Positioned.fill(
                child: CircleAvatar(
                  backgroundColor: scheme.primary,
                  child: url == null
                      ? iniciais
                      : ClipOval(
                          child: FotoRemota(
                            url: url,
                            width: 64,
                            height: 64,
                            erro: Center(child: iniciais),
                          ),
                        ),
                ),
              ),
              if (ocupado)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: scheme.scrim.withValues(alpha: 0.4), shape: BoxShape.circle),
                    child: const Center(
                      child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.primaryContainer, width: 2),
                  ),
                  child: UsuarioView.icone(
                    UsuarioView.iconeFoto,
                    Icons.photo_camera_outlined,
                    size: 14,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opções da foto: ver em tela cheia (se houver), tirar com a câmera, escolher (ou trocar) na galeria e, se houver foto, remover.
  Future<void> _opcoesFoto(BuildContext context, AppLocalizations strings) async {
    final detalhe = viewModel.detalhe;
    final foto = detalhe?.usuaImagem ?? detalhe?.usuaMiniatura;
    final possuiFoto = foto != null;
    final opcao = await showModalBottomSheet<_OpcaoFoto>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (possuiFoto)
              ListTile(
                leading: const Icon(Icons.fullscreen),
                title: Text(strings.translate('verFoto')),
                onTap: () => Navigator.of(context).pop(_OpcaoFoto.ver),
              ),
            ListTile(
              leading: UsuarioView.icone(UsuarioView.iconeFoto, Icons.photo_camera_outlined),
              title: Text(strings.translate('tirarFoto')),
              onTap: () => Navigator.of(context).pop(_OpcaoFoto.camera),
            ),
            ListTile(
              leading: UsuarioView.icone(UsuarioView.iconeEscolherFoto, Icons.photo_library_outlined),
              title: Text(strings.translate(possuiFoto ? 'trocarFoto' : 'escolherFoto')),
              onTap: () => Navigator.of(context).pop(_OpcaoFoto.galeria),
            ),
            if (possuiFoto)
              ListTile(
                leading: UsuarioView.icone(
                  UsuarioView.iconeRemoverFoto,
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(strings.translate('removerFoto')),
                onTap: () => Navigator.of(context).pop(_OpcaoFoto.remover),
              ),
          ],
        ),
      ),
    );
    switch (opcao) {
      case null:
        return;
      case _OpcaoFoto.ver:
        if (foto != null && context.mounted) FotoView.abrir(context, foto, titulo: strings.translate('fotoPerfil'));
      case _OpcaoFoto.camera:
        viewModel.fotoCommand.execute(true);
      case _OpcaoFoto.galeria:
        viewModel.fotoCommand.execute(false);
      case _OpcaoFoto.remover:
        viewModel.removerFotoCommand.execute();
    }
  }

  /// Etiqueta "Ativo" / "Inativo" da conta.
  Widget _situacao(BuildContext context, AppLocalizations strings, bool ativo) {
    final scheme = Theme.of(context).colorScheme;
    final fundo = ativo ? scheme.surface : scheme.errorContainer;
    final cor = ativo ? scheme.primary : scheme.onErrorContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ativo
              ? UsuarioView.icone(UsuarioView.iconeAtivo, Icons.check_circle, size: 16, color: cor)
              : UsuarioView.icone(UsuarioView.iconeInativo, Icons.error_outline, size: 16, color: cor),
          const SizedBox(width: 4),
          Text(
            '${strings.translate('situacao')}: ${strings.translate(ativo ? 'ativo' : 'inativo')}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cor),
          ),
        ],
      ),
    );
  }

  Widget _somenteLeitura(
    BuildContext context, {
    required String icone,
    required IconData fallback,
    required String titulo,
    required String valor,
    String? ajuda,
    bool valorPequeno = false,
    String? copiado,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final secundario = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return ListTile(
      leading: UsuarioView.icone(icone, fallback),
      title: Text(titulo, style: secundario),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(valor, style: valorPequeno ? textTheme.bodySmall : textTheme.bodyLarge),
          if (ajuda != null) Text(ajuda, style: secundario),
        ],
      ),
      // Com [copiado], o botão copia o valor e mostra [copiado] num SnackBar; senão, o cadeado de só leitura.
      trailing: copiado == null
          ? UsuarioView.icone(
              UsuarioView.iconeSomenteLeitura,
              Icons.lock_outline,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )
          : IconButton(
              tooltip: AppLocalizations.of(context).translate('copiar'),
              icon: const Icon(Icons.copy_outlined, size: 20),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: valor));
                if (!context.mounted) return;
                ScaffoldMessenger.maybeOf(context)
                  ?..hideCurrentSnackBar()
                  // Flutuante, como as confirmações da leitura da Bíblia.
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                      content: Text(copiado),
                    ),
                  );
              },
            ),
    );
  }
}

/// Opções da folha da foto do perfil.
enum _OpcaoFoto { ver, camera, galeria, remover }
