import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Веб-версия. Тело уходит как text/plain: такой запрос браузер шлёт без
/// предварительной проверки CORS. Если сервер отдаёт заголовок CORS, читаем код ответа;
/// если нет, считаем отправленным, когда сеть не дала ошибки.
Future<bool> postJson(String url, Map<String, Object?> body) async {
  final init = web.RequestInit(
    method: 'POST',
    headers: {'Content-Type': 'text/plain;charset=UTF-8'}.jsify()! as web.HeadersInit,
    body: jsonEncode(body).toJS,
  );
  try {
    final res = await web.window.fetch(url.toJS, init).toDart.timeout(const Duration(seconds: 20));
    return res.ok;
  } catch (_) {
    // сервер без заголовка CORS: повторяем в режиме no-cors, ответ прочитать нельзя
    try {
      init.mode = 'no-cors';
      await web.window.fetch(url.toJS, init).toDart.timeout(const Duration(seconds: 20));
      return true;
    } catch (_) {
      return false;
    }
  }
}
