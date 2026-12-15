import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

import '../../../../config/idioma_preferencia.dart';
import '../../../../config/lembrete_leitura.dart';
import '../../../../config/tema_seletor.dart';
import '../../../usuario/ui/preferencias_aparelho_viewmodel.dart';

/// Seção "Neste aparelho" das Configurações: tema, idioma e lembrete diário de leitura, que valem na hora e ficam só
/// no aparelho ([PreferenciasAparelhoViewmodel]).
class NesteAparelhoSecao extends StatefulWidget {
  const NesteAparelhoSecao({super.key, required this.viewModel});

  final PreferenciasAparelhoViewmodel viewModel;

  @override
  State<NesteAparelhoSecao> createState() => _NesteAparelhoSecaoState();
}

class _NesteAparelhoSecaoState extends State<NesteAparelhoSecao> {
  PreferenciasAparelhoViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.lembreteCommand.addListener(_onLembrete);
  }

  @override
  void dispose() {
    _vm.lembreteCommand.removeListener(_onLembrete);
    super.dispose();
  }

  void _onLembrete() {
    final command = _vm.lembreteCommand;
    if (!mounted || !command.error) return;
    var mensagem = kDefaultAppError;
    if (command.result case Error(error: final exception)) {
      if (exception is HandledException) mensagem = exception.message;
      if (exception is HttpServiceException) mensagem = exception.message ?? kDefaultAppError;
    }
    command.clearResult();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  void _lembrete({required bool ligado, HorarioLembrete? horario}) {
    final strings = AppLocalizations.of(context);
    _vm.lembreteCommand.execute((
      ligado: ligado,
      horario: horario,
      titulo: strings.translate('lembreteLeituraTitulo'),
      texto: strings.translate('lembreteLeituraTexto'),
    ));
  }

  Future<void> _escolherHorario(HorarioLembrete atual) async {
    final escolhido = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: atual.hora, minute: atual.minuto),
    );
    if (escolhido == null || !mounted) return;
    _lembrete(ligado: true, horario: (hora: escolhido.hour, minuto: escolhido.minute));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final lembrete = _vm.lembrete;
        final ocupado = _vm.lembreteCommand.running;
        return Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.phone_android, color: scheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      strings.translate('nesteAparelho'),
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(strings.translate('tema'), style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                TemaSeletor(selecionado: _vm.tema, onEscolher: _vm.setTema),
                const SizedBox(height: 16),
                CampoLista<Locale?>(
                  rotulo: strings.translate('idioma'),
                  valor: _vm.idioma,
                  opcoes: [
                    OpcaoLista<Locale?>(null, strings.translate('sistema')),
                    for (final idioma in kIdiomas) OpcaoLista<Locale?>(idioma.locale, idioma.nome),
                  ],
                  onChanged: _vm.setIdioma,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: Text(strings.translate('lembreteLeitura')),
                  subtitle: Text(strings.translate('lembreteLeituraDescricao')),
                  value: lembrete != null,
                  onChanged: ocupado ? null : (ligado) => _lembrete(ligado: ligado),
                ),
                if (lembrete != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: Text(strings.translate('horario')),
                    trailing: TextButton(
                      onPressed: ocupado ? null : () => _escolherHorario(lembrete),
                      child: Text(
                        MaterialLocalizations.of(context)
                            .formatTimeOfDay(TimeOfDay(hour: lembrete.hora, minute: lembrete.minuto)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
