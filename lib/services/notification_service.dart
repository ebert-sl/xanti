import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/medicamento.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationChannel(
    'medication_reminders_v4',
    'Lembretes de medicamentos',
    description: 'Avisos no horário de tomar medicamentos.',
    importance: Importance.max,
  );

  static const int _diarioNotificationId = 999999;

  Future<void> initialize() async {
    tz.initializeTimeZones();
    final timezoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneName));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    await _notifications.initialize(
      const InitializationSettings(android: androidSettings),
    );

    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);
    await android?.requestNotificationsPermission();
  }

  Future<bool> verificarPermissoesConcedidas() async {
    final statusNotificacao = await Permission.notification.status;
    final statusAlarme = await Permission.scheduleExactAlarm.status;

    return statusNotificacao.isGranted && statusAlarme.isGranted;
  }

  Future<bool> solicitarPermissoes() async {
    final statusNotificacao = await Permission.notification.request();
    final statusAlarme = await Permission.scheduleExactAlarm.request();

    return statusNotificacao.isGranted && statusAlarme.isGranted;
  }

  Future<void> scheduleMedication(Medicamento medicamento) async {
    if (medicamento.id == null) return;

    await cancelMedication(medicamento.id!);

    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var canScheduleExactly =
        await android?.canScheduleExactNotifications() ?? true;
    if (!canScheduleExactly) {
      await android?.requestExactAlarmsPermission();
      canScheduleExactly =
          await android?.requestExactAlarmsPermission() ?? false;
    }

    final listaHorarios = medicamento.horario
        .split(',')
        .map((h) => h.trim())
        .where((h) => h.isNotEmpty)
        .toList();

    listaHorarios.sort((a, b) {
      final tA = _parseTime(a);
      final tB = _parseTime(b);
      return (tA.hour * 60 + tA.minute).compareTo(tB.hour * 60 + tB.minute);
    });

    final diasSemana = _weekdaysFor(medicamento.diasSemana);

    for (int hIndex = 0; hIndex < listaHorarios.length; hIndex++) {
      final horaStr = listaHorarios[hIndex];
      final time = _parseTime(horaStr);

      for (final weekday in diasSemana) {
        final notificationId =
            _generateUniqueId(medicamento.id!, hIndex, weekday);

        await _notifications.zonedSchedule(
          notificationId,
          'Hora do medicamento: ${medicamento.nome}',
          'Horário: $horaStr | Marque como Tomado no aplicativo',
          _nextOccurrence(weekday, time.hour, time.minute),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'medication_reminders_v4',
              'Lembretes de medicamentos',
              channelDescription: 'Avisos no horário de tomar medicamentos.',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: canScheduleExactly
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
  }

  Future<void> cancelMedication(int medicationId) async {
    for (int hIndex = 0; hIndex < 10; hIndex++) {
      for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++) {
        await _notifications.cancel(_generateUniqueId(medicationId, hIndex, weekday));
      }
    }
  }

  Future<void> agendarLembreteDiario(int hour, int minute) async {
    await cancelLembreteDiario();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('diario_lembrete_ativo', true);
    await prefs.setInt('diario_lembrete_hora', hour);
    await prefs.setInt('diario_lembrete_minuto', minute);

    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var canScheduleExactly =
        await android?.canScheduleExactNotifications() ?? true;
    if (!canScheduleExactly) {
      await android?.requestExactAlarmsPermission();
      canScheduleExactly =
          await android?.canScheduleExactNotifications() ?? false;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      _diarioNotificationId,
      'Hora de escrever no diário!',
      'Como foi seu dia hoje? Tire um momento para registrar seus pensamentos.',
      scheduledDate,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'diario_reminders',
          'Lembrete do Diário',
          channelDescription: 'Aviso diário para escrever no diário.',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: canScheduleExactly
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelLembreteDiario() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('diario_lembrete_ativo', false);
    await _notifications.cancel(_diarioNotificationId);
  }

  Future<Map<String, dynamic>> obterConfigLembreteDiario() async {
    final prefs = await SharedPreferences.getInstance();
    final ativo = prefs.getBool('diario_lembrete_ativo') ?? false;
    final hora = prefs.getInt('diario_lembrete_hora') ?? 20;
    final minuto = prefs.getInt('diario_lembrete_minuto') ?? 0;
    return {
      'ativo': ativo,
      'hora': hora,
      'minuto': minuto,
    };
  }

  int _generateUniqueId(int medicationId, int timeIndex, int weekday) {
    return (medicationId * 1000) + (timeIndex * 10) + weekday;
  }

  TimeOfDayData _parseTime(String value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value.trim());
    if (match == null) {
      throw FormatException('Horário inválido: $value');
    }
    return TimeOfDayData(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
    );
  }

  List<int> _weekdaysFor(String days) {
    if (days.trim().toLowerCase() == 'todos os dias') {
      return List.generate(7, (index) => index + 1);
    }

    const weekdaysMap = {
      'segunda': DateTime.monday,
      'terça': DateTime.tuesday,
      'terca': DateTime.tuesday,
      'quarta': DateTime.wednesday,
      'quinta': DateTime.thursday,
      'sexta': DateTime.friday,
      'sábado': DateTime.saturday,
      'sabado': DateTime.saturday,
      'domingo': DateTime.sunday,
    };

    final listaDias = days.split(',').map((d) => d.trim().toLowerCase());
    final resultado = <int>[];

    for (final dia in listaDias) {
      if (weekdaysMap.containsKey(dia)) {
        resultado.add(weekdaysMap[dia]!);
      }
    }

    return resultado.isNotEmpty ? resultado : List.generate(7, (i) => i + 1);
  }

  tz.TZDateTime _nextOccurrence(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

class TimeOfDayData {
  const TimeOfDayData(this.hour, this.minute);
  final int hour;
  final int minute;
}