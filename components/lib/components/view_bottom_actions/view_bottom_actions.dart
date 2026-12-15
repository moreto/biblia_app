import 'package:material_ui/material_ui.dart';

class ViewBottomAction {
  const ViewBottomAction({required this.text, this.onPressed, this.icon, this.isVisible = true, this.isEnabled = true});

  /// Nome da ação: o tooltip do botão (ou o rótulo, se não houver [icon]).
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isVisible;
  final bool isEnabled;
}

/// Ações inferiores das telas, suspensas como a navegação da leitura da Bíblia: uma pílula flutuante, centralizada,
/// com botões de ícone (o nome no tooltip). Da esquerda para a direita: "Voltar", [optionButton1],
/// [optionButton2] (a ação principal, em destaque) e o botão que recolhe a pílula. Recolhida, fica só o botão que a
/// exibe de novo.
///
/// Vai no `bottomNavigationBar` do `Scaffold`, com `extendBody: true`: como na leitura, o conteúdo passa por trás da
/// pílula, sem uma faixa de fundo no rodapé. Por isso a lista da tela termina com [margemInferior], para o último item
/// não ficar coberto.
class ViewBottomActions extends StatefulWidget {
  const ViewBottomActions({
    super.key,
    this.optionButton1,
    this.optionButton2,
    this.isVisible = true,
    this.initiallyExpanded = true,
    this.backLabel = 'Voltar',
    this.hideActionsTooltip = 'Ocultar ações inferiores',
    this.showActionsTooltip = 'Exibir ações inferiores',
  });

  final ViewBottomAction? optionButton1;

  /// Ação principal: fica em destaque, como o botão central da leitura.
  final ViewBottomAction? optionButton2;
  final bool isVisible;
  final bool initiallyExpanded;
  final String backLabel;
  final String hideActionsTooltip;
  final String showActionsTooltip;

  /// Altura da área da pílula: margens (8 acima, 16 abaixo) e a pílula (botões de 48 com 4 de borda), sem a área
  /// segura do aparelho.
  static const double altura = 80;

  /// Margem inferior da lista de uma tela com a pílula flutuante: [base] mais a altura da pílula e a área segura do
  /// aparelho. Serve em qualquer `context` (acima ou abaixo do `Scaffold`).
  static double margemInferior(BuildContext context, [double base = 0]) =>
      base + altura + MediaQuery.viewPaddingOf(context).bottom;

  @override
  State<ViewBottomActions> createState() => _ViewBottomActionsState();
}

class _ViewBottomActionsState extends State<ViewBottomActions> {
  late bool _isExpanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final alternar = IconButton(
      tooltip: _isExpanded ? widget.hideActionsTooltip : widget.showActionsTooltip,
      onPressed: () => setState(() => _isExpanded = !_isExpanded),
      icon: Icon(_isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up),
    );

    final botoes = [
      if (_isExpanded) ...[
        IconButton(
          tooltip: widget.backLabel,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        if (widget.optionButton1 case final action? when action.isVisible) _ActionButton(action: action),
        if (widget.optionButton2 case final action? when action.isVisible)
          _ActionButton(action: action, principal: true),
      ],
      alternar,
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Center(
          heightFactor: 1,
          child: Material(
            elevation: 3,
            color: scheme.surfaceContainerHigh,
            shape: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < botoes.length; i++) ...[if (i > 0) const SizedBox(width: 8), botoes[i]],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão de uma ação na pílula: só o ícone (nome no tooltip) ou, sem ícone, o nome. A [principal] fica em destaque,
/// com o fundo `secondaryContainer`, como o botão central da leitura.
class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, this.principal = false});

  final ViewBottomAction action;
  final bool principal;

  @override
  Widget build(BuildContext context) {
    final onPressed = action.isEnabled ? action.onPressed : null;
    final icon = action.icon;
    final scheme = Theme.of(context).colorScheme;

    if (icon == null) {
      final label = Text(action.text, textAlign: TextAlign.center);
      return principal
          ? FilledButton.tonal(onPressed: onPressed, child: label)
          : TextButton(onPressed: onPressed, child: label);
    }

    if (!principal) return IconButton(tooltip: action.text, onPressed: onPressed, icon: Icon(icon));
    return IconButton.filled(
      tooltip: action.text,
      style: IconButton.styleFrom(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}
