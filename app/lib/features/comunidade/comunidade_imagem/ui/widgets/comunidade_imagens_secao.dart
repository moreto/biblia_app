import 'dart:typed_data';

import 'package:app/config/aviso_plano.dart';
import 'package:app/config/dialog_sheet.dart';
import 'package:app/data/model/plano/plano_model.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_imagem_model.dart';
import '../../../comunidade/ui/comunidade_view.dart';
import '../../../comunidade_evento/ui/widgets/evento_imagem_texto_sheet.dart';
import '../comunidade_imagem_viewmodel.dart';

/// Imagens de uma comunidade: miniaturas (a capa marcada) com o começo do texto embaixo; tocar abre em tela cheia.
/// Quem criou a comunidade e a liderança ([ComunidadeImagensModel.gerencia]) adicionam (galeria ou câmera, até
/// o limite do plano da comunidade, [ComunidadeImagensModel.limite], com texto opcional), trocam a capa, editam o
/// texto e excluem (com confirmação). O erro de uma alteração aparece na própria seção: um SnackBar ficaria atrás do
/// sheet. No limite do plano (no aparelho ou o 403 `planoLimite` da API), abre o aviso do plano ([AvisoPlano]).
///
/// Está no detalhe da comunidade, onde só aparece se houver imagens ou se o usuário puder adicionar, e no sheet
/// próprio do menu de "Minhas comunidades" ([show]), onde aparece sempre ([sempre]).
class ComunidadeImagensSecao extends StatefulWidget {
  const ComunidadeImagensSecao({
    super.key,
    required this.comuId,
    required this.criar,
    this.sempre = false,
    this.onAlterada,
  });

  final int comuId;
  final CriarComunidadeImagens criar;
  final bool sempre;

  /// Uma imagem foi adicionada, alterada ou excluída (a capa do card pode ter mudado).
  final VoidCallback? onAlterada;

  static const icone = 'image-outline';
  static const iconeAdicionar = 'image-plus';
  static const iconeCamera = 'camera-outline';
  static const iconeCapa = 'star';

  static Future<void> show(
    BuildContext context, {
    required int comuId,
    required String comuNome,
    required CriarComunidadeImagens criar,
  }) => DialogSheet.show<void>(
    context,
    titulo: comuNome,
    conteudo: ComunidadeImagensSecao(comuId: comuId, criar: criar, sempre: true),
  );

  @override
  State<ComunidadeImagensSecao> createState() => _ComunidadeImagensSecaoState();
}

class _ComunidadeImagensSecaoState extends State<ComunidadeImagensSecao> {
  late final ComunidadeImagemViewmodel _vm = widget.criar(widget.comuId);

  /// Chave de tradução do erro da última alteração.
  String? _erro;

  static const _lado = 96.0;

  @override
  void initState() {
    super.initState();
    for (final command in _vm.alteracoes) {
      command.addListener(_onAlteracao);
    }
    _vm.carregarCommand.execute();
  }

  @override
  void dispose() {
    for (final command in _vm.alteracoes) {
      command.removeListener(_onAlteracao);
    }
    _vm.dispose();
    super.dispose();
  }

  void _onAlteracao() {
    if (!mounted) return;
    for (final command in _vm.alteracoes) {
      if (command.running && _erro != null) setState(() => _erro = null);
      if (command.error) {
        final limite = AvisoPlano.doResultado(command.result);
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        if (limite != null) {
          AvisoPlano.mostrar(context, limite, comuId: widget.comuId);
        } else {
          setState(() => _erro = mensagem);
        }
      } else if (command.completed) {
        // adicionar devolve nulo quando a pessoa desiste: nada mudou
        final alterou = command != _vm.adicionarCommand || (command.result as Ok).value != null;
        command.clearResult();
        if (alterou) widget.onAlterada?.call();
      }
    }
  }

  Future<String?> _pedirTexto(Uint8List bytes) async =>
      mounted ? await EventoImagemTextoSheet.enviar(context, bytes) : null;

  Future<void> _editarTexto(ComunidadeImagemModel imagem) async {
    final texto = await EventoImagemTextoSheet.editar(context, url: imagem.url, texto: imagem.texto);
    if (texto == null || !mounted || texto.trim() == (imagem.texto ?? '')) return;
    _vm.textoCommand.execute((imagem: imagem, texto: texto));
  }

  void _excluir(ComunidadeImagemModel imagem) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('confirmarExclusao'),
        description: imagem.texto ?? strings.translate('comunidadeExcluirImagem'),
        titleButtonPrimary: strings.translate('excluir'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _vm.excluirCommand.execute(imagem);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_vm, _vm.carregarCommand, ..._vm.alteracoes]),
    builder: (context, _) {
      final dados = _vm.dados;
      final mostrar = widget.sempre || (dados != null && (dados.gerencia || dados.imagens.isNotEmpty));
      return mostrar ? _conteudo(context, dados) : const SizedBox.shrink();
    },
  );

  Widget _conteudo(BuildContext context, ComunidadeImagensModel? dados) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final discreto = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final erro = theme.textTheme.bodySmall?.copyWith(color: scheme.error);
    final gerencia = dados?.gerencia ?? false;
    final total = dados?.imagens.length ?? 0;
    final limite = _vm.limite;
    final cheia = _vm.noLimite;
    final titulo = strings.translate('comunidadeImagens');

    return Column(
      key: const Key('comunidadeImagens'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Row(
            children: [
              ComunidadeView.icone(ComunidadeImagensSecao.icone, Icons.image_outlined, size: 20, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  gerencia && dados != null ? '$titulo ($total${limite == null ? '' : '/$limite'})' : titulo,
                  style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary),
                ),
              ),
            ],
          ),
        ),
        if (dados == null)
          _vm.carregarCommand.error
              ? Text(strings.translate('comunidadeImagensErro'), style: erro)
              : const LinearProgressIndicator()
        else if (dados.imagens.isEmpty)
          Text(strings.translate('comunidadeImagensNenhuma'), style: discreto)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final imagem in dados.imagens) _imagem(context, strings, imagem, gerencia)],
          ),
        if (gerencia && _vm.podeAdicionar) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _adicionar(
                strings,
                'eventoAdicionarImagem',
                ComunidadeImagensSecao.iconeAdicionar,
                Icons.add_photo_alternate_outlined,
                cheia: cheia,
                camera: false,
              ),
              _adicionar(
                strings,
                'tirarFoto',
                ComunidadeImagensSecao.iconeCamera,
                Icons.photo_camera_outlined,
                cheia: cheia,
                camera: true,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(strings.translate(cheia ? 'comunidadeImagensLimitePlano' : 'comunidadeImagensDica'), style: discreto),
        ],
        if (_erro case final mensagem?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(strings.translate(mensagem), style: erro),
          ),
        if (_vm.gravando) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
      ],
    );
  }

  Widget _adicionar(
    AppLocalizations strings,
    String rotulo,
    String icone,
    IconData fallback, {
    required bool cheia,
    required bool camera,
  }) => ActionChip(
    key: Key(camera ? 'comunidadeTirarFoto' : 'comunidadeAdicionarImagem'),
    avatar: ComunidadeView.icone(icone, fallback, size: 18),
    label: Text(strings.translate(rotulo)),
    onPressed: _vm.gravando
        ? null
        : cheia
        ? _avisoLimite
        : () => _vm.adicionarCommand.execute((camera: camera, pedirTexto: _pedirTexto)),
  );

  /// No limite de imagens do plano: o aviso, com "Ver planos" (o plano da comunidade).
  void _avisoLimite() =>
      AvisoPlano.mostrar(context, (recurso: kPlanoRecursoImagensComunidade, limite: _vm.limite), comuId: widget.comuId);

  Widget _imagem(BuildContext context, AppLocalizations strings, ComunidadeImagemModel imagem, bool gerencia) {
    final scheme = Theme.of(context).colorScheme;
    final quebrada = Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant);
    final url = imagem.url;
    return SizedBox(
      width: _lado,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            key: ValueKey('comunidadeImagem${imagem.cimaId}'),
            dimension: _lado,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    child: InkWell(
                      onTap: url == null ? null : () => FotoView.abrir(context, url, texto: imagem.texto),
                      child: url == null
                          ? quebrada
                          : Semantics(
                              image: true,
                              label: imagem.texto ?? strings.translate('comunidadeImagens'),
                              child: FotoRemota(url: url, erro: quebrada),
                            ),
                    ),
                  ),
                ),
                if (imagem.capa)
                  Positioned(
                    left: 4,
                    top: 4,
                    child: Tooltip(
                      message: strings.translate('eventoCapa'),
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: scheme.primary,
                        child: ComunidadeView.icone(
                          ComunidadeImagensSecao.iconeCapa,
                          Icons.star,
                          size: 14,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                if (gerencia)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.8), shape: BoxShape.circle),
                      child: _menu(strings, imagem),
                    ),
                  ),
              ],
            ),
          ),
          if (imagem.texto case final texto?) ...[
            const SizedBox(height: 4),
            Text(texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
          ],
        ],
      ),
    );
  }

  Widget _menu(AppLocalizations strings, ComunidadeImagemModel imagem) => PopupMenuButton<VoidCallback>(
    key: ValueKey('comunidadeImagemMenu${imagem.cimaId}'),
    enabled: !_vm.gravando,
    padding: EdgeInsets.zero,
    iconSize: 20,
    icon: ComunidadeView.icone(ComunidadeView.iconeAcoes, Icons.more_vert, size: 20),
    onSelected: (acao) => acao(),
    itemBuilder: (context) => [
      PopupMenuItem(
        value: () => _editarTexto(imagem),
        child: Text(strings.translate(imagem.texto == null ? 'eventoAdicionarTexto' : 'eventoEditarTexto')),
      ),
      PopupMenuItem(
        value: () => _vm.capaCommand.execute((imagem: imagem, capa: !imagem.capa)),
        child: Text(strings.translate(imagem.capa ? 'eventoRemoverCapa' : 'eventoDefinirCapa')),
      ),
      PopupMenuItem(value: () => _excluir(imagem), child: Text(strings.translate('comunidadeExcluirImagem'))),
    ],
  );
}
