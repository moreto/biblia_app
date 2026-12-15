import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/biblia/biblia_leitura/ui/widgets/login_necessario_sheet.dart';
import '../l10n/app_localizations.dart';
import '../routing/routes.dart';
import 'acesso_offline.dart';

/// Atalho para a leitura offline sem login, nas telas de antes do login (home e login).
///
/// - Disponível ([AcessoOffline.disponivel]: já entrou e baixou uma versão): abre a leitura.
/// - Indisponível: com [sempreVisivel] (home), explica como liberar (entrar e baixar uma versão) e oferece o login;
///   sem ele (login), não aparece.
/// - [acessoOffline] nulo não mostra nada.
class LeituraOfflineAtalho extends StatelessWidget {
  const LeituraOfflineAtalho({
    super.key,
    required this.acessoOffline,
    this.padding = EdgeInsets.zero,
    this.sempreVisivel = false,
  });

  final AcessoOffline? acessoOffline;

  /// Mostra o atalho mesmo antes de liberar a leitura offline, explicando como liberar.
  final bool sempreVisivel;

  /// Espaço em volta do atalho, quando ele aparece.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final acesso = acessoOffline;
    if (acesso == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: acesso,
      builder: (context, _) {
        final disponivel = acesso.disponivel;
        if (!disponivel && !sempreVisivel) return const SizedBox.shrink();
        final strings = AppLocalizations.of(context);
        final colors = Theme.of(context).colorScheme;
        return Padding(
          padding: padding,
          child: Card(
            key: const ValueKey('leituraOffline'),
            margin: EdgeInsets.zero,
            color: colors.primaryContainer,
            child: ListTile(
              leading: Icon(Icons.menu_book_outlined, color: colors.onPrimaryContainer),
              title: Text(strings.translate('lerBibliaOffline'), style: TextStyle(color: colors.onPrimaryContainer)),
              subtitle: Text(
                strings.translate(disponivel ? 'lerBibliaOfflineDescricao' : 'lerBibliaOfflineComoLiberar'),
                style: TextStyle(color: colors.onPrimaryContainer),
              ),
              trailing: Icon(Icons.chevron_right, color: colors.onPrimaryContainer),
              onTap: () => disponivel ? context.push(Routes.bibliaLeitura) : _comoLiberar(context),
            ),
          ),
        );
      },
    );
  }

  /// Ainda não liberada: explica que é preciso entrar e baixar uma versão, e oferece o login.
  Future<void> _comoLiberar(BuildContext context) async {
    final entrar = await LoginNecessarioSheet.perguntar(
      context,
      titulo: AppLocalizations.of(context).translate('lerBibliaOffline'),
      mensagem: 'lerBibliaOfflineComoLiberarMensagem',
    );
    if (entrar && context.mounted) await context.push(Routes.login);
  }
}
