import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Horário do lembrete diário de leitura (horário local).
typedef HorarioLembrete = ({int hora, int minuto});

/// Horário gravado como `HH:mm`; nulo se ausente ou inválido.
HorarioLembrete? parseHorarioLembrete(String? valor) {
  final partes = (valor ?? '').split(':').map(int.tryParse).toList();
  if (partes.length != 2) return null;
  final [hora, minuto] = partes;
  if (hora == null || minuto == null || hora < 0 || hora > 23 || minuto < 0 || minuto > 59) return null;
  return (hora: hora, minuto: minuto);
}

/// Valor gravado do horário: `HH:mm`.
String gravarHorarioLembrete(HorarioLembrete h) =>
    '${h.hora.toString().padLeft(2, '0')}:${h.minuto.toString().padLeft(2, '0')}';

/// Horário do lembrete diário de leitura, guardado no aparelho (implementada por `AppConfig`).
abstract interface class LembretePreferencia {
  /// Horário escolhido; nulo com o lembrete desligado.
  HorarioLembrete? get lembrete;

  /// Grava o horário (nulo desliga).
  void setLembrete(HorarioLembrete? horario);
}

/// Notificação local diária que lembra de ler a Bíblia.
abstract interface class LembreteLeitura {
  /// Pede a permissão de notificações (se preciso) e agenda o lembrete todo dia no [horario], substituindo o
  /// anterior. Devolve falso se a permissão foi negada (nada é agendado).
  Future<bool> agendar(HorarioLembrete horario, {required String titulo, required String texto});

  /// Cancela o lembrete agendado.
  Future<void> cancelar();
}

/// [LembreteLeitura] com o `flutter_local_notifications` (repete pelo horário local, sem alarme exato).
class LembreteLeituraNotificacao implements LembreteLeitura {
  LembreteLeituraNotificacao({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Id da notificação do lembrete (o app só agenda esta).
  static const id = 1;
  static const _canal = 'lembrete_leitura';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _iniciado = false;

  Future<void> _iniciar() async {
    if (_iniciado) return;
    tz_data.initializeTimeZones();
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (e) {
      debugPrint('fuso horário não identificado: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _iniciado = true;
  }

  Future<bool> _permitir() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return true;
  }

  @override
  Future<bool> agendar(HorarioLembrete horario, {required String titulo, required String texto}) async {
    await _iniciar();
    if (!await _permitir()) return false;

    final agora = tz.TZDateTime.now(tz.local);
    var quando = tz.TZDateTime(tz.local, agora.year, agora.month, agora.day, horario.hora, horario.minuto);
    if (!quando.isAfter(agora)) quando = quando.add(const Duration(days: 1));

    await _plugin.cancel(id: id);
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: texto,
      scheduledDate: quando,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(_canal, titulo, importance: Importance.defaultImportance),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return true;
  }

  @override
  Future<void> cancelar() async {
    await _iniciar();
    await _plugin.cancel(id: id);
  }
}
