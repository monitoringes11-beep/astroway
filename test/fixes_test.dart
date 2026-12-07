import 'dart:convert';
import 'dart:io';

import 'package:astroway/data/dream_base.dart';
import 'package:astroway/logic/feedback_sender.dart';
import 'package:astroway/logic/horoscope.dart';
import 'package:astroway/logic/interpret.dart';
import 'package:astroway/logic/memory.dart';
import 'package:astroway/logic/profile.dart';
import 'package:astroway/logic/svg_path.dart';
import 'package:astroway/main.dart';
import 'package:astroway/screens/privacy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(
    () => DreamBase.load(File('assets/dreams_ru.json').readAsStringSync()),
  );

  final anna = Profile(
    name: 'Анна',
    gender: Gender.female,
    birthday: DateTime(1990, 11, 5),
    birthSlot: '09–12',
  );
  final oleg = Profile(
    name: 'Олег',
    gender: Gender.male,
    birthday: DateTime(1960, 3, 1),
    birthSlot: slotUnknown,
  );

  test('ключа бота в приложении нет: без FEEDBACK_URL отправка выключена', () {
    expect(FeedbackSender.configured, isFalse);
  });

  test('очередь отзывов: параллельная отправка без дублей и потерь', () async {
    SharedPreferences.setMockInitialValues({
      'astroway-feedback-queue': [
        jsonEncode({'Отзыв': 'старый'}),
        'не json',
      ],
    });
    final sent = <String>[];
    FeedbackSender.transport = (m) async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      sent.add(m['Отзыв']!);
      return true;
    };
    await Future.wait([
      FeedbackSender.flushQueue(),
      FeedbackSender.send({'Отзыв': 'новый'}),
    ]);
    expect(sent, ['старый', 'новый']);
    expect(await FeedbackSender.queued(), 0);
  });

  test('отзыв не теряется, если очередь отправляется одновременно', () async {
    SharedPreferences.setMockInitialValues({
      'astroway-feedback-queue': [
        jsonEncode({'Отзыв': 'старый'}),
      ],
    });
    FeedbackSender.transport = (m) async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return false; // сети нет
    };
    await Future.wait([
      FeedbackSender.flushQueue(),
      FeedbackSender.send({'Отзыв': 'новый'}),
    ]);
    expect(await FeedbackSender.queued(), 2);
  });

  test(
    'сны без толкования: у каждого профиля свои и удаляются с профилем',
    () async {
      SharedPreferences.setMockInitialValues({
        'astroway-missed-dreams': ['общий старый сон'],
      });
      final prefs = await SharedPreferences.getInstance();
      final store = Store(prefs);
      expect(prefs.containsKey('astroway-missed-dreams'), isFalse);
      final a = await store.addProfile(anna);
      final o = await store.addProfile(oleg);
      await DreamBase.logMissed('сон Анны', key: Store.missedKeyFor(a));
      expect(await DreamBase.missed(key: Store.missedKeyFor(o)), isEmpty);
      expect(await DreamBase.missed(key: Store.missedKeyFor(a)), ['сон Анны']);
      await store.deleteProfile(a);
      expect(await DreamBase.missed(key: Store.missedKeyFor(a)), isEmpty);
    },
  );

  test(
    'крупный шрифт: ручной выбор не сбрасывается при входе и сохранении',
    () async {
      SharedPreferences.setMockInitialValues({});
      final app = AppState(Store(await SharedPreferences.getInstance()));
      await app.store.addProfile(oleg); // 66 лет
      expect(app.large, isTrue); // авто для 50+
      await app.setLarge(false);
      await app.saveProfile(oleg);
      await app.login(app.store.active!);
      expect(app.large, isFalse);
    },
  );

  test('память волшебницы обращается на «вы» при любом поле', () async {
    SharedPreferences.setMockInitialValues({});
    final mem = WitchMemory(await SharedPreferences.getInstance());
    final now = DateTime(2026, 11, 11);
    await mem.add(WitchAnswer(now, ['Вода'], 'переезд', 'dream'));
    final noGender = Profile(
      name: 'Саша',
      gender: Gender.unspecified,
      birthday: anna.birthday,
      birthSlot: slotUnknown,
    );
    expect(
      interpretDream('вода', noGender, now, mem).memoryLine,
      contains('вы связали образ'),
    );
    expect(
      interpretDream('вода', oleg, now, mem).memoryLine,
      contains('вы связали образ'),
    );
  });

  test('ежедневный гороскоп не меняется в течение дня', () {
    // за месяц Луна несколько раз меняет фазу посреди дня
    for (var day = 1; day <= 30; day++) {
      final morning = DateTime(2026, 11, day, 0, 30),
          night = DateTime(2026, 11, day, 23, 30);
      expect(
        dailyHoroscope(3, night).map((b) => b.$2).join(),
        dailyHoroscope(3, morning).map((b) => b.$2).join(),
        reason: 'день $day',
      );
    }
  });

  testWidgets('политика конфиденциальности открывается со всеми разделами', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PrivacyScreen()));
    expect(find.text('Политика конфиденциальности AstroWay'), findsOneWidget);
    expect(find.text(privacySections.first[0]), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(privacySections.last[0]),
      300,
      scrollable: find.byType(Scrollable),
    );
    expect(tester.takeException(), isNull);
  });

  test('SVG-путь: число после Z не зацикливает разбор', () {
    final p = parseSvgPath('M 0 0 L 10 10 Z 5 M 1 1 L 2 2');
    expect(p.getBounds().width, greaterThan(0));
  });
}
