import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'widgets/soft.dart';

/// Короткая инструкция и предупреждение.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const _sections = [
    (
      Icons.event_seat_rounded,
      'Удобное положение',
      'Сядьте с опорой на спинку или лягте на спину. Одну ладонь можно '
          'положить на живот, другую — на грудь.',
    ),
    (
      Icons.accessibility_new_rounded,
      'Расслабленные плечи',
      'Плечи опущены и не поднимаются на вдохе. Челюсть и лицо расслаблены.',
    ),
    (
      Icons.waves_rounded,
      'Мягкое движение живота',
      'На вдохе живот слегка поднимается под ладонью, на выдохе мягко '
          'опускается. Грудь движется мало. Так ощущается работа диафрагмы.',
    ),
    (
      Icons.self_improvement_rounded,
      'Без усилия',
      'Не нужно делать максимально глубокий вдох или выдыхать до конца. '
          'Дышите тихо и комфортно. Если ритм кажется тяжёлым — укоротите '
          'фазы или выберите режим без задержек.',
    ),
    (
      Icons.crop_square_rounded,
      'Квадратное дыхание',
      'Вдох, задержка, выдох, задержка — четыре фазы одной длины. Задержки '
          'здесь короткие и спокойные, без напряжения; это не тренировка '
          'задержки дыхания. Длину стороны выбирайте такую, при которой '
          'дышать легко.',
    ),
    (
      Icons.palette_rounded,
      'Цвета и значки фаз',
      'Вдох — голубой, стрелка вверх. Задержка после вдоха — золотистый, '
          'значок паузы. Выдох — лавандовый, стрелка вниз. Задержка после '
          'выдоха — персиковый, значок паузы. Название фазы всегда написано '
          'текстом.',
    ),
    (
      Icons.visibility_rounded,
      'Про анимацию',
      'Лёгкие, диафрагма, круг и квадрат — условная подсказка ритма. '
          'Анимация ничего не измеряет: цвет и размер не показывают объём '
          'вдоха или насыщение крови кислородом.',
    ),
    (
      Icons.pause_circle_rounded,
      'Пауза и сворачивание',
      'Занятие можно приостановить в любой момент. Если свернуть '
          'приложение, погасить экран или переключиться на другую вкладку '
          'браузера, занятие встанет на паузу само — продолжите, когда будете '
          'готовы.',
    ),
    (
      Icons.flag_rounded,
      'Окончание занятия',
      'Если заданное время заканчивается посреди цикла, приложение спокойно '
          'доводит цикл до конца выдоха и только потом завершает занятие. Если '
          'время истекает во время задержки после выдоха — занятие '
          'завершается сразу.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final accents = [
      palette.inhale,
      palette.holdIn,
      palette.exhale,
      palette.holdOut,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Инструкция')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                SoftCard(
                  color: palette.holdOut.soft,
                  borderColor: palette.holdOut.accent,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBubble(
                        icon: Icons.health_and_safety_rounded,
                        background: palette.card,
                        foreground: palette.holdOut.strong,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Если появились головокружение, покалывание, нехватка '
                          'воздуха или любой дискомфорт — остановитесь и вернитесь '
                          'к обычному дыханию. Не нужно терпеть или «дотягивать» '
                          'занятие до конца.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: palette.labelActive,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < _sections.length; i++) ...[
                  _Section(
                    icon: _sections[i].$1,
                    title: _sections[i].$2,
                    text: _sections[i].$3,
                    accent: accents[i % accents.length],
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 4),
                Text(
                  'Приложение помогает в спокойной практике дыхания. Оно не '
                  'ставит диагнозы, не лечит и не заменяет консультацию врача.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.text,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String text;
  final PhaseAccent accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBubble(
            icon: icon,
            background: accent.soft,
            foreground: accent.strong,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                const SizedBox(height: 4),
                Text(text, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
