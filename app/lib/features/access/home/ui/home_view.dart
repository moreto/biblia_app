import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../config/nome_app.dart';
import '../../../../../config/app_config.dart';
import '../../../../../config/dialog_sheet.dart';
import '../../../../../config/idioma_preferencia.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../routing/routes.dart';
import '../../../dashboard/widgets/musica/ui/musica_view.dart';
import '../../../dashboard/widgets/musica/ui/musica_viewmodel.dart';
import '../../../dashboard/widgets/oracao/ui/oracao_view.dart';
import '../../../dashboard/widgets/oracao/ui/oracao_viewmodel.dart';
import '../../../dashboard/widgets/versiculo/ui/versiculo_view.dart';
import '../../../dashboard/widgets/versiculo/ui/versiculo_viewmodel.dart';
import '../widgets/funcionalidade/ui/funcionalidade_view.dart';
import '../widgets/funcionalidade/ui/funcionalidade_viewmodel.dart';
import 'home_viewmodel.dart';

import 'package:app/config/campo_lista.dart';
import 'package:app/config/leitura_offline_atalho.dart';
import 'package:app/config/tema_seletor.dart';
import 'package:app/config/theme_mode_button.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    super.key,
    required this.viewModel,
    required this.oracaoViewModel,
    required this.versiculoViewModel,
    required this.musicaViewModel,
    required this.funcionalidadeViewModel,
  });

  final HomeViewmodel viewModel;

  /// Viewmodel do card de oração (o mesmo da dashboard, pela rota pública da API).
  final OracaoViewmodel oracaoViewModel;

  /// Viewmodel do card de versículo, sem a reação de leitura (o botão "lido" exige login).
  final VersiculoViewmodel versiculoViewModel;

  /// Viewmodel do card de música (o mesmo da dashboard, pela rota pública da API).
  final MusicaViewmodel musicaViewModel;

  /// Viewmodel do card de funcionalidades exibido no corpo da home.
  final FuncionalidadeViewmodel funcionalidadeViewModel;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  /// Posição do item de login na [NavigationBar], à direita de tema e idioma.
  static const _loginIndex = 2;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(kNomeApp),
        elevation: 0,
        actions: [
          // Rever a apresentação do primeiro acesso.
          IconButton(
            tooltip: strings.translate('conhecerApp'),
            onPressed: () => context.push(Routes.apresentacao),
            icon: const Icon(Icons.info_outline),
          ),
          const ThemeModeButton(),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          // Leitura offline: o usuário já entrou e baixou uma versão, então lê sem login (e sem conexão).
          LeituraOfflineAtalho(
            acessoOffline: widget.viewModel.acessoOffline,
            padding: const EdgeInsets.only(bottom: 16),
            sempreVisivel: true,
          ),
          // Mesmos cards da dashboard, na mesma ordem, antes das funcionalidades.
          OracaoView(viewModel: widget.oracaoViewModel),
          const SizedBox(height: 16),
          VersiculoView(viewModel: widget.versiculoViewModel),
          const SizedBox(height: 16),
          MusicaView(viewModel: widget.musicaViewModel),
          const SizedBox(height: 16),
          FuncionalidadeView(viewModel: widget.funcionalidadeViewModel),
        ],
      ),
      // Tema, idioma e login são atalhos: nenhum item fica selecionado, então todos usam a mesma cor
      // (sem a pílula e sem a troca de cor do item selecionado).
      bottomNavigationBar: NavigationBarTheme(
        data: _atalhosTheme(context),
        child: NavigationBar(
          indicatorColor: Colors.transparent,
          onDestinationSelected: (index) {
            if (index == _loginIndex) {
              context.push(Routes.login);
              return;
            }
            _showSetting(index);
          },
          destinations: [
            NavigationDestination(icon: Icon(Icons.palette_outlined), label: strings.translate('tema')),
            NavigationDestination(icon: Icon(Icons.language), label: strings.translate('idioma')),
            // Login em destaque: borda e ícone na cor primária.
            NavigationDestination(icon: _loginIcon(context), label: strings.translate('login')),
          ],
        ),
      ),
    );
  }

  /// Mesma cor de ícone e texto em qualquer estado (a do item não selecionado do Material 3).
  NavigationBarThemeData _atalhosTheme(BuildContext context) {
    final theme = Theme.of(context);
    final cor = theme.colorScheme.onSurfaceVariant;
    return NavigationBarTheme.of(context).copyWith(
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: cor)),
      labelTextStyle: WidgetStatePropertyAll(theme.textTheme.labelMedium?.copyWith(color: cor)),
    );
  }

  Widget _loginIcon(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      // Mais largo que o ícone, para o login se destacar dos outros atalhos.
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: primary, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(Icons.login, color: primary),
    );
  }

  void _showSetting(int index) {
    final strings = AppLocalizations.of(context);
    final title = switch (index) {
      0 => strings.translate('tema'),
      _ => strings.translate('idioma'),
    };

    DialogSheet.show<void>(
      context,
      titulo: title,
      conteudo: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: index == 0 ? _themeControl(context) : _localeControl(context),
        ),
      ),
    );
  }

  Widget _themeControl(BuildContext context) {
    return TemaSeletor(selecionado: context.watch<AppConfig>().tema, onEscolher: context.read<AppConfig>().setTema);
  }

  Widget _localeControl(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListaOpcoes<Locale?>(
      selecionado: context.watch<AppConfig>().locale,
      opcoes: [
        // "Sistema" com o ícone do aparelho, para alinhar com as bandeiras dos idiomas.
        OpcaoLista(null, strings.translate('sistema'), icone: const Icon(Icons.smartphone_outlined)),
        for (final idioma in kIdiomas)
          OpcaoLista(
            idioma.locale,
            idioma.nome,
            icone: Text(bandeiraIdioma(idioma.locale), style: const TextStyle(fontSize: 22)),
          ),
      ],
      onEscolher: context.read<AppConfig>().setLocale,
    );
  }
}
