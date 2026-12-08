import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../routing/routes.dart';
import '../use_case/apresentacao_usecase.dart';
import 'apresentacao_viewmodel.dart';

/// Apresentação do app no primeiro acesso (rota [Routes.apresentacao]; também aberta pela home para rever).
///
/// - Uma página por [ApresentacaoSlide], com ícone, título e texto; troca deslizando ou pelo botão "Próximo".
/// - A primeira traz a escolha do tema (sistema, claro ou escuro), que vale na hora para o resto da apresentação.
/// - "Pular" (fora da última página) e os botões da última encerram a apresentação e vão para a home (que
///   redireciona para a dashboard quem está logado). "Criar conta" abre o cadastro por cima da home e só aparece
///   para quem não está logado.
/// - O conteúdo fica limitado a [larguraMaxima] e rola quando não cabe (paisagem ou fonte grande).
class ApresentacaoView extends StatefulWidget {
  const ApresentacaoView({super.key, required this.viewModel});

  final ApresentacaoViewmodel viewModel;

  /// Largura máxima do conteúdo em telas largas (tablet, paisagem, web).
  static const larguraMaxima = 480.0;

  static const _duracao = Duration(milliseconds: 300);

  @override
  State<ApresentacaoView> createState() => _ApresentacaoViewState();
}

class _ApresentacaoViewState extends State<ApresentacaoView> {
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _proxima() => _pageController.nextPage(duration: ApresentacaoView._duracao, curve: Curves.easeInOut);

  /// Encerra a apresentação e vai para a home; com [criarConta], abre o cadastro por cima dela.
  Future<void> _concluir({bool criarConta = false}) async {
    await widget.viewModel.concluirCommand.execute();
    if (!mounted) return;
    context.go(Routes.home);
    if (criarConta) context.push(Routes.registro);
  }

  Widget _slide(ApresentacaoSlide slide, AppLocalizations strings, {Widget? extra}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primaryContainer),
                child: Icon(
                  IconsMap.mdiIcons[slide.icone] ?? Icons.auto_awesome_outlined,
                  size: 56,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 32),
              Text(strings.translate(slide.titulo), style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(
                strings.translate(slide.texto),
                style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              if (extra != null) ...[const SizedBox(height: 32), extra],
            ],
          ),
        ),
      ),
    );
  }

  /// Escolha do tema, na primeira página.
  Widget _tema(AppLocalizations strings) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          strings.translate('tema'),
          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: [
            for (final (modo, chave, icone) in [
              (ThemeMode.system, 'sistema', Icons.brightness_auto_outlined),
              (ThemeMode.light, 'claro', Icons.light_mode_outlined),
              (ThemeMode.dark, 'escuro', Icons.dark_mode_outlined),
            ])
              ButtonSegment(value: modo, icon: Icon(icone), label: Text(strings.translate(chave))),
          ],
          selected: {widget.viewModel.tema},
          onSelectionChanged: (selecao) => widget.viewModel.escolherTema(selecao.first),
        ),
      ],
    );
  }

  /// Indicador da página atual: a bolinha ativa vira um traço na cor primária.
  Widget _indicador() {
    final viewModel = widget.viewModel;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < viewModel.slides.length; i++)
          AnimatedContainer(
            duration: ApresentacaoView._duracao,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == viewModel.pagina ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == viewModel.pagina ? scheme.primary : scheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }

  Widget _acoes(AppLocalizations strings) {
    final viewModel = widget.viewModel;
    final concluindo = viewModel.concluirCommand.running;

    if (!viewModel.ultima) {
      return FilledButton.icon(
        onPressed: _proxima,
        icon: const Icon(Icons.chevron_right),
        iconAlignment: IconAlignment.end,
        label: Text(strings.translate('proximo')),
      );
    }

    if (!viewModel.mostrarCriarConta) {
      return FilledButton(onPressed: concluindo ? null : _concluir, child: Text(strings.translate('comecar')));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: concluindo ? null : () => _concluir(criarConta: true),
          child: Text(strings.translate('criarConta')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: concluindo ? null : _concluir, child: Text(strings.translate('explorarApp'))),
      ],
    );
  }

  Widget _tela() {
    final strings = AppLocalizations.of(context);
    final viewModel = widget.viewModel;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ApresentacaoView.larguraMaxima),
            child: Column(
              children: [
                // "Pular" some na última página, que já tem os botões de encerrar; o espaço é mantido.
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Visibility.maintain(
                      visible: !viewModel.ultima,
                      child: TextButton(
                        onPressed: viewModel.ultima || viewModel.concluirCommand.running ? null : _concluir,
                        child: Text(strings.translate('pular')),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: viewModel.slides.length,
                    onPageChanged: viewModel.paginaAlterada,
                    itemBuilder: (context, index) => _slide(
                      viewModel.slides[index],
                      strings,
                      extra: index == 0 && viewModel.mostrarTema ? _tema(strings) : null,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _indicador(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                  child: SizedBox(width: double.infinity, child: _acoes(strings)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.viewModel, widget.viewModel.concluirCommand]),
      builder: (context, child) => _tela(),
    );
  }
}
