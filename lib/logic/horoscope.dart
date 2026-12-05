import '../data/horoscope_bank.dart';
import 'daily.dart';
import 'moon.dart';
import 'zodiac.dart';

/// Гороскоп по знаку: на день, на неделю, восточный и совместимость.
/// Тексты из макета; один и тот же день даёт один и тот же прогноз.

const elementIcons = ['🌱', '🌬', '💧', '🔥'];
const energyTags = [
  '⚡ День для действий',
  '🌙 День для отдыха',
  '🤝 День для переговоров',
  '🎨 День для творчества',
  '📋 День для порядка',
];
const moods = [
  'Решительность',
  'Осторожность',
  'Вдохновение',
  'Терпение',
  'Ясность',
  'Нежность',
  'Смелость',
  'Спокойствие',
  'Любопытство',
  'Благодарность',
];
const luckyColors = ['синий', 'золотой', 'изумрудный', 'белый', 'бордовый', 'сиреневый', 'серебристый', 'бирюзовый'];
const weekParts = ['Начало недели', 'Середина недели', 'Выходные'];

class _Texts {
  final List<String> general, love, money, health, advice;
  const _Texts(this.general, this.love, this.money, this.health, this.advice);
}

const _serious = _Texts(
  [
    'День благоприятен для проявления инициативы и решения накопившихся вопросов.',
    'Обстоятельства складываются спокойно: хорошее время, чтобы завершить начатое.',
    'День требует внимательности к деталям и взвешенных решений.',
    'Возможны неожиданные новости; сохраняйте спокойствие и гибкость.',
    'Удачный период для общения и новых договорённостей.',
  ],
  [
    'В личных отношениях важна открытость: невысказанные ожидания могут привести к недопониманию.',
    'Проявите внимание к близким, это укрепит доверие.',
    'Не торопите события, дайте отношениям развиваться естественно.',
    'Хороший день для серьёзного разговора о планах.',
  ],
  [
    'В профессиональной сфере рекомендуется действовать структурированно, избегая импульсивных решений.',
    'Финансовые вопросы лучше рассматривать в контексте долгосрочной стратегии.',
    'Подходящее время для обсуждения новых проектов; крупные траты лучше отложить.',
    'Проверьте документы и сроки, это убережёт от ошибок.',
  ],
  [
    'Энергия высокая, но берегите нервы: стресс может сказаться на самочувствии.',
    'Организму нужен отдых: ложитесь спать раньше обычного.',
    'Полезна умеренная физическая активность и прогулки.',
    'Следите за режимом питания и пейте больше воды.',
  ],
  [
    'Составьте краткий план действий на день и придерживайтесь приоритетов.',
    'Проверьте документы перед отправкой.',
    'Поговорите с коллегой о том, что давно откладывали.',
    'Сделайте паузу на 10 минут в середине дня.',
    'Завершите одно незаконченное дело.',
  ],
);

const _easy = _Texts(
  [
    'День про «брать и делать»! Есть идея — запускайте прямо сейчас 🚀',
    'Спокойный день, чтобы закрыть хвосты и выдохнуть ✨',
    'Мелочи сегодня решают всё, так что будьте внимательны 🔍',
    'Возможны сюрпризы, ловите волну 🌊',
    'Самое время болтать, знакомиться и договариваться 💬',
  ],
  [
    'Честность рулит: скажите то, о чём думали 💞',
    'Маленький знак внимания сделает чей-то день 🌷',
    'Не гоните коней, пусть всё идёт своим чередом 💫',
    'Отличный день для разговора по душам ☕',
  ],
  [
    'Смело предлагайте свои варианты, вас услышат 💼',
    'Шопинг лучше отложить: велик риск купить «просто потому что красиво» 🛍',
    'Идеи для проектов — да, крупные траты — пока нет 💰',
    'Перепроверьте сроки, чтобы не было сюрпризов 📅',
  ],
  [
    'Энергии много, но нервы берегите 🧘',
    'Сегодня можно лечь пораньше, и это не лень 😴',
    'Прогулка вместо лифта — уже победа 🚶',
    'Вода, вода и ещё раз вода 💧',
  ],
  [
    'Поставьте одну большую цель и три маленьких шага к ней — и вперёд!',
    'Перед отправкой перечитайте всё ещё раз 😉',
    'Напишите тому, кому давно хотели написать.',
    'Устройте себе 10 минут тишины.',
    'Закройте одну «висящую» задачу и похвалите себя.',
  ],
);

class Horoscope {
  final String mood, energy, general, love, money, health, advice, color;
  final List<int> numbers;
  final List<String>? week; // по частям недели, только для недельного
  const Horoscope(
    this.mood,
    this.energy,
    this.general,
    this.love,
    this.money,
    this.health,
    this.advice,
    this.color,
    this.numbers,
    this.week,
  );
}

int weekNumber(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 604800000;

Horoscope horoscopeFor(int sign, DateTime date, {bool week = false, bool easy = false}) {
  final t = easy ? _easy : _serious;
  final key = signs[sign].name + (week ? 'w${weekNumber(date)}' : dayKey(date));
  return Horoscope(
    pick(moods, '${key}m'),
    pick(energyTags, '${key}e'),
    pick(t.general, '${key}g'),
    pick(t.love, '${key}love'),
    pick(t.money, '${key}money'),
    pick(t.health, '${key}health'),
    pick(t.advice, '${key}a'),
    pick(luckyColors, '${key}c'),
    [for (var i = 1; i <= 3; i++) stableHash('${key}n$i') % 40 + 1],
    week ? [for (var i = 0; i < 3; i++) '${weekParts[i]}: ${pick(moods, '$key$i').toLowerCase()}'] : null,
  );
}

/// Ежедневный гороскоп по знаку: четыре блока по 3–4 связных предложения.
/// Смысл задают энергия Солнца и фаза Луны в этот день и стихия знака,
/// день недели и черта знака вписываются в текст. Один день, один текст для знака.
List<(String, String)> dailyHoroscope(int sign, DateTime date, {bool easy = false}) {
  final key = '${signs[sign].name}|${dayKey(date)}|daily';
  final sun = sunEnergyFor(date).index;
  final moon = phaseOfDay(date).index; // фаза на начало суток: текст не меняется в течение дня
  final el = sign % 4;
  String fill(String s) => s
      .replaceAll('{day}', weekdayNames[date.weekday - 1])
      .replaceAll('{signs}', signsDative[sign])
      .replaceAll('{trait}', signTraits[sign]);
  String p(List<String> l, String salt) => fill(pick(l, '$key$salt'));
  String join(List<String> parts, String emoji) => easy ? '${parts.join(' ')} $emoji' : parts.join(' ');
  return [
    (
      'Общий настрой',
      join([p(moodOpenBySun[sun], 'o1'), p(moodMiddleByElement[el], 'o2'), p(moodCloseByMoon[moon], 'o3')], '✨'),
    ),
    ('Общение', join([p(talkByElement[el], 't1'), p(talkByMoon[moon], 't2'), p(talkEvening, 't3')], '💬')),
    ('Дела и финансы', join([p(workBySun[sun], 'w1'), p(workTrait, 'w2'), p(moneyByMoon[moon], 'w3')], '💼')),
    ('Итог дня', join([p(summaryBySun[sun], 's1'), p(summaryClose, 's2')], '🌙')),
  ];
}

// ===== Восточный гороскоп =====
const eastAnimals = [
  ['Крыса', 'находчивость и обаяние'],
  ['Бык', 'трудолюбие и надёжность'],
  ['Тигр', 'смелость и страсть'],
  ['Кролик', 'мягкость и дипломатичность'],
  ['Дракон', 'энергия и харизма'],
  ['Змея', 'мудрость и интуиция'],
  ['Лошадь', 'свобода и движение'],
  ['Коза', 'творчество и доброта'],
  ['Обезьяна', 'ум и изобретательность'],
  ['Петух', 'честность и прямота'],
  ['Собака', 'верность и справедливость'],
  ['Свинья', 'щедрость и жизнелюбие'],
];
const _trines = [
  [0, 4, 8],
  [1, 5, 9],
  [2, 6, 10],
  [3, 7, 11],
];

/// Восточный Новый год упрощённо считаем 5 февраля, как в макете.
bool beforeEastNewYear(DateTime b) => b.month < 2 || (b.month == 2 && b.day < 5);

int eastIndexOf(DateTime b) {
  final y = beforeEastNewYear(b) ? b.year - 1 : b.year;
  return ((y - 4) % 12 + 12) % 12;
}

List<String> eastBestWith(int a) =>
    _trines.firstWhere((t) => t.contains(a)).where((x) => x != a).map((x) => eastAnimals[x][0]).toList();

// ===== Совместимость по стихиям =====
class Compatibility {
  final String level, text;
  const Compatibility(this.level, this.text);
}

Compatibility compatibility(int a, int b) {
  final ea = a % 4, eb = b % 4;
  final same = ea == eb;
  final friendly = (ea == 0 && eb == 2) || (ea == 2 && eb == 0) || (ea == 1 && eb == 3) || (ea == 3 && eb == 1);
  final level = same
      ? 'Одна стихия: понимаете друг друга с полуслова'
      : friendly
      ? 'Стихии дополняют друг друга'
      : 'Разные стихии: союз через компромисс';
  final body = same
      ? 'Похожие ценности и ритм жизни. Важно не соревноваться и оставлять друг другу пространство.'
      : friendly
      ? 'Один даёт то, чего не хватает другому. Хорошая основа для долгих отношений.'
      : 'Вам будет интересно вместе, но придётся договариваться о темпе и привычках. Различия могут стать вашей силой.';
  return Compatibility(level, '${elementIcons[ea]} ${elements[ea]} и ${elementIcons[eb]} ${elements[eb]}. $body');
}
