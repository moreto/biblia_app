import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../../../admin/configuracao/ui/widgets/configuracao_dialog_layout.dart';
import '../../use_case/comunidade_evento_usecase.dart';
import '../comunidade_evento_viewmodel.dart';
import 'evento_card.dart';

/// Formulário de inclusão/alteração do evento:
/// - título e descrição;
/// - início (data e hora, obrigatórios) e fim (opcional; depois do início e até 31 dias);
/// - local: um endereço da comunidade ou um texto livre; link (reunião on-line ou inscrição);
/// - público (qualquer usuário vê e responde) e vagas (com lista de espera);
/// - repetição (diária, semanal, quinzenal, mensal), os dias da semana (na diária; todos marcados no início) e o último dia;
/// - na inclusão, "Avisar os membros" (mensagem do sistema para cada membro).
///
/// Ao salvar, [ComunidadeEventoUseCase.validar] devolve a chave do problema, mostrada no formulário; sem problema,
/// retorna o evento e o aviso ([EventoGravacao]). `null` quando cancelado. O fuso é o do evento em alteração ou,
/// na inclusão, o [fuso] do aparelho.
class EventoFormDialog extends StatefulWidget {
  const EventoFormDialog({super.key, required this.comuId, required this.fuso, required this.opcoes, this.evento});

  final int comuId;
  final String fuso;
  final EventoFormOpcoes opcoes;

  /// Evento em alteração; nulo na inclusão.
  final ComunidadeEventoModel? evento;

  static const iconeTitulo = 'calendar-star';
  static const iconeDescricao = 'text-long';
  static const iconeData = 'calendar-month-outline';
  static const iconeHora = 'clock-outline';
  static const iconeLocal = 'map-marker-outline';
  static const iconeLink = 'link-variant';
  static const iconeVagas = 'account-group-outline';
  static const iconeRepeticao = 'repeat';

  static Future<EventoGravacao?> show(
    BuildContext context, {
    required int comuId,
    required String fuso,
    required EventoFormOpcoes opcoes,
    ComunidadeEventoModel? evento,
  }) => ConfiguracaoDialogLayout.show<EventoGravacao>(
    context,
    titulo: AppLocalizations.of(context).translate(evento?.ceveId == null ? 'novoEvento' : 'editarEvento'),
    form: EventoFormDialog(comuId: comuId, fuso: fuso, opcoes: opcoes, evento: evento),
  );

  @override
  State<EventoFormDialog> createState() => _EventoFormDialogState();
}

class _EventoFormDialogState extends State<EventoFormDialog> {
  ComunidadeEventoModel? get _original => widget.evento;

  late final _titulo = TextEditingController(text: _original?.titulo);
  late final _descricao = TextEditingController(text: _original?.descricao);
  late final _local = TextEditingController(text: _original?.local);
  late final _link = TextEditingController(text: _original?.link);
  late final _vagas = TextEditingController(text: _original?.vagas?.toString());

  late DateTime _inicio = _original?.inicio ?? _proximaHoraCheia();
  late DateTime? _fim = _original?.fim;
  late bool _publico = _original?.publico ?? false;
  late String? _recorrencia = _original?.recorrencia;
  late DateTime? _recorrenciaFim = _original?.recorrenciaFim;
  late final Set<int> _dias = {...(_original?.diasSemana ?? kEventoDiasSemana)};
  late int? _cendId = widget.opcoes.enderecos.any((e) => e.cendId == _original?.cendId) ? _original?.cendId : null;
  bool _avisar = true;
  String? _erro;

  static DateTime _proximaHoraCheia() {
    final agora = DateTime.now();
    return DateTime(agora.year, agora.month, agora.day, agora.hour + 1);
  }

  @override
  void dispose() {
    for (final c in [_titulo, _descricao, _local, _link, _vagas]) {
      c.dispose();
    }
    super.dispose();
  }

  static int? _inteiro(TextEditingController c) => int.tryParse(c.text.trim());

  static String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<DateTime?> _escolherDia(DateTime inicial) {
    final hoje = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(hoje.year - 1),
      lastDate: DateTime(hoje.year + 5),
    );
  }

  Future<DateTime?> _escolherDataHora(DateTime inicial) async {
    final dia = await _escolherDia(inicial);
    if (dia == null || !mounted) return null;
    final hora = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(inicial));
    if (hora == null) return null;
    return DateTime(dia.year, dia.month, dia.day, hora.hour, hora.minute);
  }

  void _confirmar() {
    final evento = ComunidadeEventoModel(
      ceveId: _original?.ceveId,
      comuId: widget.comuId,
      titulo: _titulo.text.trim(),
      descricao: _texto(_descricao),
      inicio: _inicio,
      fim: _fim,
      fuso: _original?.fuso ?? widget.fuso,
      cendId: _cendId,
      local: _cendId == null ? _texto(_local) : null,
      link: _texto(_link),
      publico: _publico,
      cancelado: _original?.cancelado ?? false,
      vagas: _inteiro(_vagas),
      recorrencia: _recorrencia,
      recorrenciaFim: _recorrencia == null ? null : _recorrenciaFim,
      diasSemana: _recorrencia != EventoRecorrencia.diaria || _dias.length == kEventoDiasSemana.length
          ? null
          : (_dias.toList()..sort()),
      // Trecho bíblico e grupo de leitura: fora do formulário por enquanto; a alteração mantém o que já havia.
      livrId: _original?.livrId,
      capitulo: _original?.capitulo,
      versiculoInicio: _original?.versiculoInicio,
      versiculoFim: _original?.versiculoFim,
      leitId: _original?.leitId,
    );
    final vagasTexto = _vagas.text.trim();
    final erro = vagasTexto.isNotEmpty && evento.vagas == null
        ? 'eventoVagasInvalidas'
        : ComunidadeEventoUseCase.validar(evento);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.of(context).pop((evento: evento, avisar: _original?.ceveId == null && _avisar));
  }

  /// Campo só leitura que abre um seletor; com [onLimpar], o X limpa o valor.
  Widget _seletor({
    required String rotulo,
    required String? valor,
    required String icone,
    required IconData fallback,
    required VoidCallback? onTap,
    VoidCallback? onLimpar,
  }) {
    final strings = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        isEmpty: valor == null,
        decoration: InputDecoration(
          labelText: strings.translate(rotulo),
          prefixIcon: EventoCard.icone(icone, fallback),
          enabled: onTap != null,
          suffixIcon: valor == null || onLimpar == null
              ? null
              : IconButton(tooltip: strings.translate('limpar'), onPressed: onLimpar, icon: const Icon(Icons.close)),
        ),
        child: Text(valor ?? ''),
      ),
    );
  }

  Widget _numero(TextEditingController controller, String rotulo, {String? icone, IconData? fallback}) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
    decoration: InputDecoration(
      labelText: AppLocalizations.of(context).translate(rotulo),
      prefixIcon: icone == null ? null : EventoCard.icone(icone, fallback ?? Icons.numbers),
    ),
  );

  /// Dias da semana do evento diário, na ordem de segunda a domingo.
  Widget _diasSemana(AppLocalizations strings) => InputDecorator(
    decoration: InputDecoration(
      labelText: strings.translate('eventoDiasSemana'),
      prefixIcon: EventoCard.icone(EventoFormDialog.iconeData, Icons.event_outlined),
    ),
    child: Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final dia in kEventoDiasSemana)
          FilterChip(
            key: ValueKey('eventoDia$dia'),
            showCheckmark: false,
            label: Text(strings.translate(EventoCard.rotuloDiaSemana(dia))),
            selected: _dias.contains(dia),
            onSelected: (marcado) => setState(() => marcado ? _dias.add(dia) : _dias.remove(dia)),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final opcoes = widget.opcoes;
    final erro = _erro;
    final inclusao = _original?.ceveId == null;

    return ConfiguracaoDialogLayout(
      onSave: _confirmar,
      fields: [
        TextField(
          key: const Key('eventoTitulo'),
          controller: _titulo,
          autofocus: inclusao,
          maxLength: kEventoTituloMax,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: strings.translate('titulo'),
            prefixIcon: EventoCard.icone(EventoFormDialog.iconeTitulo, Icons.event_outlined),
          ),
        ),
        TextField(
          controller: _descricao,
          maxLength: kEventoDescricaoMax,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: strings.translate('descricao'),
            prefixIcon: EventoCard.icone(EventoFormDialog.iconeDescricao, Icons.notes_outlined),
          ),
        ),
        _seletor(
          rotulo: 'eventoInicio',
          valor: ComunidadeEventoUseCase.dataHora(_inicio),
          icone: EventoFormDialog.iconeData,
          fallback: Icons.event_outlined,
          onTap: () async {
            final escolhido = await _escolherDataHora(_inicio);
            if (escolhido == null) return;
            setState(() {
              // Mantém a duração ao mudar o início.
              final duracao = _fim?.difference(_inicio);
              _inicio = escolhido;
              if (duracao != null && !duracao.isNegative) _fim = escolhido.add(duracao);
            });
          },
        ),
        _seletor(
          rotulo: 'eventoFim',
          valor: _fim == null ? null : ComunidadeEventoUseCase.dataHora(_fim!),
          icone: EventoFormDialog.iconeHora,
          fallback: Icons.schedule,
          onTap: () async {
            final escolhido = await _escolherDataHora(_fim ?? _inicio.add(const Duration(hours: 1)));
            if (escolhido != null) setState(() => _fim = escolhido);
          },
          onLimpar: () => setState(() => _fim = null),
        ),
        if (opcoes.enderecos.isNotEmpty)
          CampoLista<int?>(
            rotulo: strings.translate('eventoLocal'),
            valor: _cendId,
            decoration: InputDecoration(
              prefixIcon: EventoCard.icone(EventoFormDialog.iconeLocal, Icons.place_outlined),
            ),
            opcoes: [
              OpcaoLista(null, strings.translate('eventoOutroLocal')),
              for (final e in opcoes.enderecos)
                if (e.cendId != null)
                  OpcaoLista(
                    e.cendId,
                    [
                      '${e.cendLogradouro}${e.cendNumero == null ? '' : ', ${e.cendNumero}'}',
                      e.muniNome ?? e.cendCidade,
                    ].whereType<String>().join(' - '),
                  ),
            ],
            onChanged: (valor) => setState(() => _cendId = valor),
          ),
        if (_cendId == null)
          TextField(
            controller: _local,
            maxLength: kEventoLocalMax,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: strings.translate(opcoes.enderecos.isEmpty ? 'eventoLocal' : 'eventoOutroLocal'),
              prefixIcon: EventoCard.icone(EventoFormDialog.iconeLocal, Icons.place_outlined),
            ),
          ),
        TextField(
          controller: _link,
          maxLength: kEventoLinkMax,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: strings.translate('eventoLink'),
            hintText: 'https://',
            prefixIcon: EventoCard.icone(EventoFormDialog.iconeLink, Icons.link),
          ),
        ),
        _numero(_vagas, 'eventoVagas', icone: EventoFormDialog.iconeVagas, fallback: Icons.people_outline),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _publico,
          title: Text(strings.translate('eventoPublico')),
          subtitle: Text(strings.translate('eventoPublicoTexto')),
          onChanged: (valor) => setState(() => _publico = valor),
        ),
        CampoLista<String?>(
          rotulo: strings.translate('repeticao'),
          valor: _recorrencia,
          decoration: InputDecoration(prefixIcon: EventoCard.icone(EventoFormDialog.iconeRepeticao, Icons.repeat)),
          opcoes: [
            OpcaoLista(null, strings.translate('eventoNaoRepete')),
            for (final r in EventoRecorrencia.todas)
              OpcaoLista(r, strings.translate('eventoRecorrencia${r[0].toUpperCase()}${r.substring(1)}')),
          ],
          onChanged: (valor) => setState(() => _recorrencia = valor),
        ),
        if (_recorrencia == EventoRecorrencia.diaria) _diasSemana(strings),
        if (_recorrencia != null)
          _seletor(
            rotulo: 'fimRepeticao',
            valor: _recorrenciaFim == null ? null : ComunidadeEventoUseCase.dia(_recorrenciaFim!),
            icone: EventoFormDialog.iconeData,
            fallback: Icons.event_busy_outlined,
            onTap: () async {
              final dia = await _escolherDia(_recorrenciaFim ?? _inicio.add(const Duration(days: 90)));
              if (dia != null) setState(() => _recorrenciaFim = dia);
            },
            onLimpar: () => setState(() => _recorrenciaFim = null),
          ),
        if (inclusao)
          SwitchListTile(
            key: const Key('eventoAvisar'),
            contentPadding: EdgeInsets.zero,
            value: _avisar,
            title: Text(strings.translate('eventoAvisarMembros')),
            subtitle: Text(strings.translate('eventoAvisarMembrosTexto')),
            onChanged: (valor) => setState(() => _avisar = valor),
          ),
        if (erro != null) Text(strings.translate(erro), style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    );
  }
}
