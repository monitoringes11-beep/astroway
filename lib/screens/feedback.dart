import 'package:flutter/material.dart';

import '../data/dream_base.dart';
import '../logic/feedback_sender.dart';
import '../main.dart';
import '../theme.dart';

const feedbackKinds = ['Нравится', 'Не нравится', 'Не хватает', 'Ошибка'];
const feedbackSections = [
  'Главный экран',
  'Прогноз дня',
  'Сонник',
  'Гороскоп',
  'Расклады',
  'Знаки судьбы',
  'Луна и Солнце',
  'Нумерология',
  'Тайны ладони',
  'Профили и вход',
  'Другое',
];
/// Оценка: слово уходит в отзыв, иконка только на экране.
const feedbackMoods = ['Отлично', 'Хорошо', 'Так себе', 'Плохо'];
const _moodIcons = [
  Icons.sentiment_very_satisfied_outlined,
  Icons.sentiment_satisfied_outlined,
  Icons.sentiment_neutral_outlined,
  Icons.sentiment_dissatisfied_outlined,
];

/// Поля письма. Имя и дата рождения не отправляются, только то, что человек выбрал и написал.
Map<String, String> feedbackFields({
  required String? mood,
  required Set<String> kinds,
  required Set<String> sections,
  required String text,
  List<String> missed = const [],
}) => {
  'Оценка': ?mood,
  if (kinds.isNotEmpty) 'Тип': kinds.join(', '),
  if (sections.isNotEmpty) 'Раздел': sections.join(', '),
  if (text.trim().isNotEmpty) 'Отзыв': text.trim(),
  if (missed.isNotEmpty) 'Не нашлось в соннике': missed.join('; '),
  'Версия': 'AstroWay 1.0',
};

class FeedbackScreen extends StatefulWidget {
  final AppState app;
  const FeedbackScreen({super.key, required this.app});
  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _text = TextEditingController();
  String? _mood;
  final _kinds = <String>{};
  final _sections = <String>{};
  // Тексты снов личные: по умолчанию не отправляем, человек сам видит их и решает.
  bool _withMissed = false;
  List<String> _missed = [];

  @override
  void initState() {
    super.initState();
    DreamBase.missed(key: widget.app.missedKey).then((m) {
      if (mounted) setState(() => _missed = m.reversed.take(20).toList());
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _ready => _text.text.trim().isNotEmpty || _mood != null;

  bool _sending = false;

  Future<void> _send() async {
    setState(() => _sending = true);
    final ok = await FeedbackSender.send(
      feedbackFields(
        mood: _mood,
        kinds: _kinds,
        sections: _sections,
        text: _text.text,
        missed: _withMissed ? _missed : const [],
      ),
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _text.clear();
      _mood = null;
      _kinds.clear();
      _sections.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Спасибо, отзыв отправлен' : 'Спасибо. Отзыв сохранён и отправится сам, когда появится сеть'),
      ),
    );
  }

  Widget _chips(List<String> items, Set<String> selected) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final k in items)
        FilterChip(
          label: Text(k),
          selected: selected.contains(k),
          showCheckmark: false,
          onSelected: (v) => setState(() => v ? selected.add(k) : selected.remove(k)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Обратная связь'), backgroundColor: AW.navy),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          const Text(
            'Расскажите, что нравится, чего не хватает и что мешает. Мы читаем каждый отзыв и по ним дополняем приложение.',
            style: TextStyle(height: 1.4),
          ),
          const SizedBox(height: 16),
          const Label('Как вам AstroWay?'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < feedbackMoods.length; i++)
                ChoiceChip(
                  avatar: Icon(_moodIcons[i], size: 18),
                  label: Text(feedbackMoods[i]),
                  selected: _mood == feedbackMoods[i],
                  showCheckmark: false,
                  onSelected: (v) => setState(() => _mood = v ? feedbackMoods[i] : null),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Label('О чём отзыв'),
          const SizedBox(height: 8),
          _chips(feedbackKinds, _kinds),
          const SizedBox(height: 16),
          const Label('Какой раздел'),
          const SizedBox(height: 8),
          _chips(feedbackSections, _sections),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            minLines: 4,
            maxLines: 10,
            maxLength: 2000,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Например: хочу расклад на отношения, а в соннике не нашлось слова «вокзал»',
            ),
          ),
          if (_missed.isNotEmpty) ...[
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => setState(() => _withMissed = !_withMissed),
                child: Row(
                  children: [
                    Checkbox(value: _withMissed, onChanged: (v) => setState(() => _withMissed = v ?? false)),
                    Expanded(
                      child: Text(
                        'Добавить сны, для которых не нашлось толкования (${_missed.length})',
                        style: const TextStyle(color: AW.soft),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_withMissed)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AW.gold.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Уйдёт вместе с отзывом:\n${_missed.map((m) => '• $m').join('\n')}',
                  style: const TextStyle(color: AW.soft, fontSize: 12.5, height: 1.35),
                ),
              ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _ready && !_sending ? _send : null,
            child: Text(_sending ? 'Отправляю…' : 'Отправить отзыв'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Отзыв уйдёт на сервер AstroWay. Имя и дата рождения не отправляются.',
            style: TextStyle(color: AW.soft, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
