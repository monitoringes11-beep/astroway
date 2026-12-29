// Отправка JSON на сервер: на телефоне через dart:io, в веб-версии через fetch браузера.
export 'post_json_io.dart' if (dart.library.js_interop) 'post_json_web.dart';
