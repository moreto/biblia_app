import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// O que a agenda da comunidade usa do aparelho: o fuso horário, a exportação do evento para o calendário (arquivo
/// `.ics` pelo compartilhamento do sistema) e os lembretes locais (notificação agendada, sem push).
///
/// Abstração sobre os plugins para poder ser substituída nos testes.
abstract interface class AgendaDispositivo {
  /// Fuso IANA do aparelho (ex.: `America/Sao_Paulo`); nulo se não for possível saber.
  Future<String?> fusoLocal();

  /// Abre o compartilhamento do sistema com o arquivo `.ics` ([conteudo]); o calendário do aparelho o importa.
  Future<void> exportarIcs(String conteudo, {required String nomeArquivo, String? assunto});

  /// Pede a permissão de notificações (se preciso) e agenda o lembrete [id] para [quando]. Devolve falso se a
  /// permissão foi negada (nada é agendado).
  Future<bool> lembrar({required int id, required DateTime quando, required String titulo, required String texto});

  /// Cancela o lembrete [id].
  Future<void> esquecer(int id);

  /// Ids dos lembretes agendados.
  Future<Set<int>> lembretes();
}

/// [AgendaDispositivo] com `flutter_timezone`, `share_plus` e `flutter_local_notifications`.
class AgendaDispositivoSistema implements AgendaDispositivo {
  AgendaDispositivoSistema({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _canal = 'lembrete_evento';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _iniciado = false;

  @override
  Future<String?> fusoLocal() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (e) {
      debugPrint('fuso horário não identificado: $e');
      return null;
    }
  }

  @override
  Future<void> exportarIcs(String conteudo, {required String nomeArquivo, String? assunto}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(utf8.encode(conteudo), mimeType: 'text/calendar', name: nomeArquivo)],
        fileNameOverrides: [nomeArquivo],
        subject: assunto,
      ),
    );
  }

  Future<void> _iniciar() async {
    if (_iniciado) return;
    tz_data.initializeTimeZones();
    final local = await fusoLocal();
    if (local != null) {
      try {
        tz.setLocalLocation(tz.getLocation(local));
      } catch (e) {
        debugPrint('fuso horário desconhecido: $e');
      }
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
  Future<bool> lembrar({
    required int id,
    required DateTime quando,
    required String titulo,
    required String texto,
  }) async {
    await _iniciar();
    if (!await _permitir()) return false;
    await _plugin.cancel(id: id);
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: texto,
      scheduledDate: tz.TZDateTime.from(quando, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(_canal, titulo, importance: Importance.defaultImportance),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  @override
  Future<void> esquecer(int id) async {
    await _iniciar();
    await _plugin.cancel(id: id);
  }

  @override
  Future<Set<int>> lembretes() async {
    await _iniciar();
    return {for (final pendente in await _plugin.pendingNotificationRequests()) pendente.id};
  }
}
