import 'dart:typed_data';

import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart' show FotoRemota;
import 'package:material_ui/material_ui.dart';

import '../../../../../config/aviso_plano.dart';
import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../../../../data/model/plano/plano_model.dart';
import '../../use_case/comunidade_evento_usecase.dart';
import '../comunidade_evento_viewmodel.dart';
import 'evento_card.dart';
import 'evento_imagem_texto_sheet.dart';

/// Ações de um arquivo que a tela executa (abrir: imagem em tela cheia, PDF fora do app; ou confirmar a exclusão).
enum EventoArquivoAcao { abrir, excluir }

/// Seção "Arquivos" do detalhe do evento (folhetos de leitura, imagem de divulgação etc.):
/// - imagens em miniatura (a capa marcada) e PDFs em lista; tocar abre a imagem em tela cheia ou o PDF fora do app ([onAcao]);
/// - liderança ([ComunidadeEventoViewmodel.gerencia]): adicionar imagem ou PDF (até o limite de arquivos por evento
///   do plano da comunidade, [ComunidadeEventoViewmodel.arquivosLimite]; de até 10 MB; no limite, os botões abrem o
///   aviso do plano, [AvisoPlano]), pôr um texto opcional na imagem ([EventoImagemTextoSheet], ao enviar ou depois), tornar uma imagem a capa (ou deixar de ser) e excluir ([onAcao], que confirma).
///
/// Carrega os arquivos ao abrir, se o evento tiver algum ou se o usuário gerencia; sem arquivos e sem gerência, a
/// seção não aparece.
class EventoArquivosSecao extends StatefulWidget {
  const EventoArquivosSecao({super.key, required this.viewModel, required this.data, required this.onAcao});

  final ComunidadeEventoViewmodel viewModel;
  final EventoOcorrenciaModel data;
  final void Function(EventoArquivoAcao acao, EventoArquivoModel arquivo) onAcao;

  static const iconeImagem = 'image-plus';
  static const iconePdf = 'file-pdf-box';
  static const iconeCapa = 'star';
  static const iconeMenu = 'dots-vertical';

  @override
  State<EventoArquivosSecao> createState() => _EventoArquivosSecaoState();
}

class _EventoArquivosSecaoState extends State<EventoArquivosSecao> {
  ComunidadeEventoViewmodel get _vm => widget.viewModel;

  bool get _mostrar => _vm.gerencia || widget.data.arquivos > 0;

  @override
  void initState() {
    super.initState();
    // depois do primeiro quadro: o comando avisa os ouvintes, e o detalhe ainda está sendo montado
    if (_mostrar) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _vm.arquivosCommand.execute(widget.data.ceveId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.arquivosCommand, ..._vm.alteracoesArquivos]),
      builder: (context, _) => _mostrar ? _conteudo(context) : const SizedBox.shrink(),
    );
  }

  Widget _conteudo(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ceveId = widget.data.ceveId;
    final arquivos = _vm.arquivosDe(ceveId);
    final carregando = _vm.arquivosCommand.running && arquivos == null;
    final imagens = [...?arquivos?.where((a) => a.imagem)];
    final pdfs = [...?arquivos?.where((a) => !a.imagem)];
    final gerencia = _vm.gerencia;
    final ocupado = _vm.gravandoArquivo;
    final limite = _vm.arquivosLimite;
    final cheio = _vm.arquivosNoLimite(arquivos?.length ?? 0);

    return Column(
      key: const Key('eventoArquivos'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 24),
        Text(
          gerencia && arquivos != null
              ? '${strings.translate('eventoArquivos')} (${arquivos.length}${limite == null ? '' : '/$limite'})'
              : strings.translate('eventoArquivos'),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        if (carregando)
          const LinearProgressIndicator()
        else if (arquivos == null && _vm.arquivosCommand.error)
          Text(strings.translate('eventoArquivosErro'), style: theme.textTheme.bodySmall?.copyWith(color: scheme.error))
        else if (arquivos != null && arquivos.isEmpty)
          Text(
            strings.translate('eventoArquivosNenhum'),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        if (imagens.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final a in imagens) _imagem(context, strings, a)]),
        ],
        for (final a in pdfs)
          ListTile(
            key: ValueKey('eventoArquivo${a.cearId}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: EventoCard.icone(EventoArquivosSecao.iconePdf, Icons.picture_as_pdf_outlined, color: scheme.error),
            title: Text(a.nome, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(ComunidadeEventoUseCase.tamanhoArquivo(a.tamanho)),
            trailing: gerencia ? _menu(strings, a) : null,
            onTap: a.url == null ? null : () => widget.onAcao(EventoArquivoAcao.abrir, a),
          ),
        if (gerencia && _vm.podeAdicionarArquivo && arquivos != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                key: const Key('eventoAdicionarImagem'),
                avatar: EventoCard.icone(EventoArquivosSecao.iconeImagem, Icons.add_photo_alternate_outlined, size: 18),
                label: Text(strings.translate('eventoAdicionarImagem')),
                onPressed: ocupado
                    ? null
                    : cheio
                    ? _avisoLimite
                    : () =>
                          _vm.adicionarArquivoCommand.execute((ceveId: ceveId, imagem: true, pedirTexto: _pedirTexto)),
              ),
              ActionChip(
                key: const Key('eventoAdicionarPdf'),
                avatar: EventoCard.icone(EventoArquivosSecao.iconePdf, Icons.picture_as_pdf_outlined, size: 18),
                label: Text(strings.translate('eventoAdicionarPdf')),
                onPressed: ocupado
                    ? null
                    : cheio
                    ? _avisoLimite
                    : () => _vm.adicionarArquivoCommand.execute((ceveId: ceveId, imagem: false, pedirTexto: null)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              strings.translate(cheio ? 'eventoArquivosLimitePlano' : 'eventoArquivosDica'),
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          if (ocupado) const Padding(padding: EdgeInsets.only(top: 6), child: LinearProgressIndicator()),
        ],
      ],
    );
  }

  /// No limite de arquivos do plano: o aviso, com "Ver planos" (o plano da comunidade).
  void _avisoLimite() => AvisoPlano.mostrar(context, (
    recurso: kPlanoRecursoArquivosEvento,
    limite: _vm.arquivosLimite,
  ), comuId: _vm.comuId);

  /// Pergunta o texto opcional da imagem escolhida; nulo cancela o envio.
  Future<String?> _pedirTexto(Uint8List bytes) async =>
      mounted ? await EventoImagemTextoSheet.enviar(context, bytes) : null;

  Future<void> _editarTexto(EventoArquivoModel arquivo) async {
    final texto = await EventoImagemTextoSheet.editar(context, url: arquivo.url, texto: arquivo.texto);
    if (texto == null || !mounted || texto.trim() == (arquivo.texto ?? '')) return;
    _vm.textoCommand.execute((arquivo: arquivo, texto: texto));
  }

  /// Miniatura e, embaixo, o começo do texto (inteiro na tela cheia).
  Widget _imagem(BuildContext context, AppLocalizations strings, EventoArquivoModel arquivo) {
    final miniatura = _miniatura(context, strings, arquivo);
    final texto = arquivo.texto;
    if (texto == null) return miniatura;
    return SizedBox(
      width: _lado,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          miniatura,
          const SizedBox(height: 4),
          Text(texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }

  static const _lado = 96.0;

  Widget _miniatura(BuildContext context, AppLocalizations strings, EventoArquivoModel arquivo) {
    final scheme = Theme.of(context).colorScheme;
    final url = arquivo.url;
    return SizedBox(
      key: ValueKey('eventoArquivo${arquivo.cearId}'),
      width: _lado,
      height: _lado,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Material(
              color: scheme.surfaceContainerHighest,
              child: InkWell(
                onTap: url == null ? null : () => widget.onAcao(EventoArquivoAcao.abrir, arquivo),
                child: url == null
                    ? Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant)
                    : Semantics(
                        image: true,
                        label: arquivo.nome,
                        child: FotoRemota(
                          url: url,
                          erro: Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
                        ),
                      ),
              ),
            ),
          ),
          if (arquivo.capa)
            Positioned(
              left: 4,
              top: 4,
              child: Tooltip(
                message: strings.translate('eventoCapa'),
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: scheme.primary,
                  child: EventoCard.icone(EventoArquivosSecao.iconeCapa, Icons.star, size: 14, color: scheme.onPrimary),
                ),
              ),
            ),
          if (_vm.gerencia)
            Positioned(
              right: 0,
              top: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.8), shape: BoxShape.circle),
                child: _menu(strings, arquivo),
              ),
            ),
        ],
      ),
    );
  }

  /// Menu do arquivo para a liderança: capa e texto (só imagens) e excluir.
  Widget _menu(AppLocalizations strings, EventoArquivoModel arquivo) => PopupMenuButton<String>(
    key: ValueKey('eventoArquivoMenu${arquivo.cearId}'),
    enabled: !_vm.gravandoArquivo,
    padding: EdgeInsets.zero,
    iconSize: 20,
    icon: EventoCard.icone(EventoArquivosSecao.iconeMenu, Icons.more_vert, size: 20),
    onSelected: (opcao) {
      switch (opcao) {
        case 'excluir':
          widget.onAcao(EventoArquivoAcao.excluir, arquivo);
        case 'texto':
          _editarTexto(arquivo);
        default:
          _vm.capaCommand.execute((arquivo: arquivo, capa: !arquivo.capa));
      }
    },
    itemBuilder: (context) => [
      if (arquivo.imagem) ...[
        PopupMenuItem(
          value: 'texto',
          child: Text(strings.translate(arquivo.texto == null ? 'eventoAdicionarTexto' : 'eventoEditarTexto')),
        ),
        PopupMenuItem(
          value: 'capa',
          child: Text(strings.translate(arquivo.capa ? 'eventoRemoverCapa' : 'eventoDefinirCapa')),
        ),
      ],
      PopupMenuItem(value: 'excluir', child: Text(strings.translate('eventoExcluirArquivo'))),
    ],
  );
}
