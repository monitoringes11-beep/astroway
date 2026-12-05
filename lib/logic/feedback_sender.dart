import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Отправка отзывов из приложения на сервер обратной связи владельца
/// (сервер уже пересылает их в Telegram: см. server/feedback_proxy.js).
///
/// Ключ Telegram-бота в приложение НЕ кладём: всё, что попадает в APK
/// (в том числе через --dart-define), можно достать из файла. В сборку
/// подставляется только адрес сервера FEEDBACK_URL, он не секретный.
/// Без интернета или пока адрес не задан отзыв ждёт в очереди и уходит сам позже.
class FeedbackSender {
  static const _endpoint = String.fromEnvironment('FEEDBACK_URL');
  static const _queueKey = 'astroway-feedback-queue';
  static const _maxQueue = 20;

  static bool get configured => _endpoint.startsWith('https://');

  /// Для тестов можно подменить отправку.
  static Future<bool> Function(Map<String, String>) transport = _post;

  /// Все операции с очередью идут строго по одной, чтобы отзывы
  /// не терялись и не уходили дважды.
  static Future<void> _lock = Future.value();

  static Future<T> _serial<T>(Future<T> Function() job) {
    final result = _lock.then((_) => job());
    _lock = result.then((_) {}, onError: (_) {});
    return result;
  }

  static String messageText(Map<String, String> fields) =>
      ['📝 AstroWay: новый отзыв', for (final e in fields.entries) '${e.key}: ${e.value}'].join('\n');

  static Future<bool> _post(Map<String, String> fields) async {
    if (!configured) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.postUrl(Uri.parse(_endpoint));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({'text': messageText(fields)})));
      final res = await req.close().timeout(const Duration(seconds: 20));
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Отправляет отзыв. Если не вышло, кладёт в очередь и возвращает false.
  static Future<bool> send(Map<String, String> fields) => _serial(() async {
    await _flush();
    if (await transport(fields)) return true;
    final p = await SharedPreferences.getInstance();
    final all = [...p.getStringList(_queueKey) ?? <String>[], jsonEncode(fields)];
    await p.setStringList(_queueKey, all.length > _maxQueue ? all.sublist(all.length - _maxQueue) : all);
    return false;
  });

  /// Пробует отправить всё, что ждёт в очереди.
  static Future<void> flushQueue() => _serial(_flush);

  static Future<void> _flush() async {
    final p = await SharedPreferences.getInstance();
    final q = p.getStringList(_queueKey) ?? [];
    if (q.isEmpty) return;
    final left = <String>[];
    for (final raw in q) {
      Map<String, String> fields;
      try {
        fields = (jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', '$v'));
      } catch (_) {
        continue; // повреждённую запись выбрасываем, остальные отправляем
      }
      if (!await transport(fields)) left.add(raw);
    }
    await p.setStringList(_queueKey, left);
  }

  static Future<int> queued() async => ((await SharedPreferences.getInstance()).getStringList(_queueKey) ?? []).length;
}
