import 'data/dream_base.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'logic/feedback_sender.dart';
import 'logic/memory.dart';
import 'logic/notifier.dart';
import 'logic/profile.dart';
import 'screens/home.dart';
import 'screens/onboarding.dart';
import 'screens/profiles.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DreamBase.loadAsset();
  final store = await Store.open();
  FeedbackSender.flushQueue(); // неотправленные отзывы уходят в фоне
  Notifier.refresh(prefs: store.prefs, entry: store.active, easy: store.easyTone); // план уведомлений на месяц вперёд
  runApp(AstroWayApp(store: store));
}

/// Общие настройки приложения: профиль, тон, крупный шрифт.
class AppState extends ChangeNotifier {
  final Store store;
  AppState(this.store);

  Profile? get profile => store.profile;
  List<ProfileEntry> get profiles => store.profiles;

  /// Память волшебницы активного профиля.
  WitchMemory get memory => WitchMemory(store.prefs, Store.memoryKeyFor(store.activeId ?? Store.legacyId));

  /// Куда записываются сны активного профиля, для которых не нашлось символа.
  String get missedKey => Store.missedKeyFor(store.activeId ?? Store.legacyId);

  /// Уведомления пересобираются при каждой смене профиля, кода или тона.
  Future<void> refreshNotices() => Notifier.refresh(prefs: store.prefs, entry: store.active, easy: store.easyTone);

  Future<void> addProfile(Profile p) async {
    await store.addProfile(p);
    Notifier.askOnce(store.prefs);
    refreshNotices();
    notifyListeners();
  }

  Future<void> login(ProfileEntry e) async {
    await store.login(e.id);
    refreshNotices();
    notifyListeners();
  }

  Future<void> logout() async {
    await store.logout();
    refreshNotices();
    notifyListeners();
  }

  Future<void> deleteProfile(String id) async {
    await store.deleteProfile(id);
    refreshNotices();
    notifyListeners();
  }

  Future<void> setPin(String id, String? pin) async {
    await store.setPin(id, pin);
    refreshNotices();
    notifyListeners();
  }

  bool get easy => store.easyTone;

  /// Крупный шрифт: что человек выбрал сам, а если не выбирал — автоматически для 50+.
  bool get large {
    final saved = store.largeFont;
    if (saved != null) return saved;
    final p = profile;
    return p != null && p.ageOn(DateTime.now()) >= 50; // авто для 50+
  }

  Future<void> saveProfile(Profile p) async {
    await store.saveProfile(p);
    Notifier.askOnce(store.prefs);
    refreshNotices();
    notifyListeners();
  }

  Future<void> setEasy(bool v) async {
    await store.setEasyTone(v);
    refreshNotices();
    notifyListeners();
  }

  Future<void> setLarge(bool v) async {
    await store.setLargeFont(v);
    notifyListeners();
  }
}

class AstroWayApp extends StatefulWidget {
  final Store store;
  const AstroWayApp({super.key, required this.store});
  @override
  State<AstroWayApp> createState() => _AstroWayAppState();
}

class _AstroWayAppState extends State<AstroWayApp> with WidgetsBindingObserver {
  late final AppState app = AppState(widget.store);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (app.profile != null) Notifier.askOnce(app.store.prefs);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Вернулись в приложение — продлеваем план уведомлений.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) app.refreshNotices();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => MaterialApp(
        title: 'AstroWay',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(MediaQuery.of(context).textScaler.scale(14) / 14 * (app.large ? 1.18 : 1.0)),
          ),
          child: child!,
        ),
        home: app.profile != null
            ? HomeScreen(key: ValueKey(app.store.activeId), app: app)
            : app.profiles.isEmpty
            ? OnboardingScreen(app: app)
            : ProfilesScreen(app: app),
      ),
    );
  }
}
