import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

/// Символ сонника. Толкования пересказаны по-русски по соннику Миллера (1901,
/// общественное достояние); у части символов есть народные приметы.
/// Современные образы, которых у Миллера нет, помечены источником «AstroWay».
class DreamSymbol {
  final String name;
  final List<String> keys;
  final String classic;
  final String? folk;
  final String source;
  const DreamSymbol(this.name, this.keys, this.classic, this.folk, this.source);

  factory DreamSymbol.fromJson(Map<String, dynamic> j) => DreamSymbol(
    j['ru'] as String,
    (j['k'] as List).cast<String>(),
    j['t'] as String,
    j['f'] as String?,
    (j['src'] as String?) ?? 'Миллер, 1901',
  );

  /// Своё толкование AstroWay, а не пересказ старого сонника.
  bool get own => source == 'AstroWay';

  /// Подпись над толкованием в ответе волшебницы.
  String get label => own ? 'Толкование AstroWay' : 'Классический сонник · $source';
}

/// База символов, загружается из assets/dreams_ru.json.
class DreamBase {
  static List<DreamSymbol> symbols = [];
  static const asset = 'assets/dreams_ru.json';

  static Future<void> loadAsset() async => load(await rootBundle.loadString(asset));

  static void load(String json) {
    symbols = (jsonDecode(json) as List).map((e) => DreamSymbol.fromJson(e as Map<String, dynamic>)).toList();
    _index = null;
  }

  /// Запоминаем на устройстве сны, для которых не нашлось символа,
  /// чтобы пополнять базу в первую очередь этими словами.
  /// [key] свой у каждого профиля (Store.missedKeyFor), чтобы сны одного
  /// члена семьи не попадали в отзыв другого.
  static Future<void> logMissed(String text, {required String key}) async {
    final p = await SharedPreferences.getInstance();
    final list = p.getStringList(key) ?? [];
    list.add(text);
    await p.setStringList(key, list.length > 100 ? list.sublist(list.length - 100) : list);
  }

  static Future<List<String>> missed({required String key}) async =>
      (await SharedPreferences.getInstance()).getStringList(key) ?? [];
}

String _norm(String s) => s.toLowerCase().replaceAll('ё', 'е');

/// Ключ символа, разобранный один раз при первом поиске.
///
/// Формат ключей в assets/dreams_ru.json:
///  * `собак`   — основа: слово начинается с неё («собака», «собаку»);
///  * `пила=`   — точная форма слова;
///  * `рыб[аы]` — внутри можно писать простые регулярные выражения;
///  * `-брать`  — исключение: слова, которые начинаются так, этому символу не подходят;
///  * ключ с пробелом ищется как фраза во всём тексте («день рождения»).
class _Key {
  final RegExp re;
  final int weight;
  final bool exact;
  _Key(this.re, this.weight, this.exact);
}

class _Entry {
  final DreamSymbol symbol;
  final List<_Key> words = [];
  final List<RegExp> phrases = [];
  final List<RegExp> stops = [];
  _Entry(this.symbol);
}

/// Длина ключа без служебных символов: чем длиннее совпадение, тем оно надёжнее.
int _weight(String p) =>
    p.replaceAll(RegExp(r'.\?'), '').replaceAll(RegExp(r'\[[^\]]*\]'), 'x').length;

List<_Entry>? _index;

List<_Entry> _buildIndex() => [
  for (final s in DreamBase.symbols)
    () {
      final e = _Entry(s);
      for (final raw in s.keys) {
        final k = _norm(raw.trim());
        if (k.isEmpty) continue;
        if (k.startsWith('-')) {
          e.stops.add(RegExp('^${k.substring(1)}'));
          continue;
        }
        final exact = k.endsWith('=');
        final p = exact ? k.substring(0, k.length - 1) : k;
        if (p.contains(' ')) {
          e.phrases.add(RegExp('(?<![а-я])$p${exact ? '(?![а-я])' : ''}'));
        } else {
          e.words.add(_Key(RegExp('^$p${exact ? r'$' : ''}'), _weight(p), exact));
        }
      }
      return e;
    }(),
];

/// Приставки, которые снимаем, если слово целиком не нашлось:
/// «полетела» → «летела», «убежала» → «бежала».
const _prefixes = [
  'пере', 'раз', 'рас', 'при', 'про', 'под', 'над', //
  'вз', 'вы', 'за', 'на', 'от', 'по', 'до', 'об', 'у', 'с', 'о', 'в',
];

/// Самый длинный подходящий ключ для слова. После снятия приставки
/// точные формы и короткие основы не используем, чтобы не было ложных находок.
DreamSymbol? _bestFor(List<_Entry> index, String w, {String? original}) {
  final stripped = original != null;
  DreamSymbol? best;
  var bestLen = 0;
  for (final e in index) {
    if (e.stops.any((r) => r.hasMatch(w) || (stripped && r.hasMatch(original)))) continue;
    for (final k in e.words) {
      if (stripped && (k.exact || k.weight < 4)) continue;
      if (k.weight > bestLen && k.re.hasMatch(w)) {
        best = e.symbol;
        bestLen = k.weight;
      }
    }
  }
  return best;
}

/// Ищет символы в тексте сна и возвращает их в том порядке, в каком они
/// встретились. Для каждого слова берётся самое длинное совпадение, чтобы
/// «лестница» не путалась с «лесом». Один и тот же текст всегда даёт
/// один и тот же ответ.
List<DreamSymbol> findSymbols(String text, {int limit = 5}) {
  final index = _index ??= _buildIndex();
  final t = _norm(text);
  final hits = <(int, int, DreamSymbol)>[];
  for (final e in index) {
    for (final r in e.phrases) {
      final m = r.firstMatch(t);
      if (m != null) hits.add((m.start, hits.length, e.symbol));
    }
  }
  for (final m in RegExp(r'[а-яa-z]+').allMatches(t)) {
    final w = m[0]!;
    if (w.length < 3) continue;
    var best = _bestFor(index, w);
    if (best == null) {
      for (final p in _prefixes) {
        if (w.startsWith(p) && w.length - p.length >= 4) {
          best = _bestFor(index, w.substring(p.length), original: w);
          if (best != null) break;
        }
      }
    }
    if (best != null) hits.add((m.start, hits.length, best));
  }
  hits.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  final found = <DreamSymbol>[];
  for (final h in hits) {
    if (!found.contains(h.$3)) found.add(h.$3);
    if (found.length >= limit) break;
  }
  return found;
}
