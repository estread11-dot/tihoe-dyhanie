import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tihoe_dyhanie/src/app.dart';
import 'package:tihoe_dyhanie/src/data/app_state.dart';
import 'package:tihoe_dyhanie/src/data/key_value_store.dart';
import 'package:tihoe_dyhanie/src/model/app_settings.dart';
import 'package:tihoe_dyhanie/src/model/rhythm.dart';
import 'package:tihoe_dyhanie/src/model/session_controller.dart';
import 'package:tihoe_dyhanie/src/services/app_services.dart';
import 'package:tihoe_dyhanie/src/services/device_services.dart';
import 'package:tihoe_dyhanie/src/services/sound_service.dart';
import 'package:tihoe_dyhanie/src/ui/session/breath_visual.dart';

class Env {
  Env({AppSettings? settings, RhythmSettings? rhythm}) {
    if (settings != null) state.updateSettings(settings);
    if (rhythm != null) state.updateRhythm(rhythm);
  }

  final clock = FakeClock();
  final store = MemoryStore();
  late final state = AppState(store);
  final sound = SilentSoundService();
  final device = NoDeviceServices(vibrationAvailable: true);
  late final services = AppServices(
    state: state,
    sound: sound,
    device: device,
    clockFactory: () => clock,
  );
}

Future<void> setScreen(
  WidgetTester tester,
  Size logical, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = logical * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Продвигает «реальное» время сессии кадрами по 100 мс.
Future<void> advance(WidgetTester tester, Env env, num seconds) async {
  final frames = (seconds * 10).round();
  for (var i = 0; i < frames; i++) {
    env.clock.advance(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> openSession(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Начать').first);
  await tester.pump();
  // Время занятия идёт только по FakeClock, поэтому кадры перехода
  // между экранами его не сдвигают.
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('главный сценарий квадратного дыхания', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env();
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();

    expect(find.text('Тихое дыхание'), findsOneWidget);
    expect(find.text('Практика'), findsOneWidget);
    expect(find.text('Инструкция'), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);

    await tester.tap(find.text('Квадратное дыхание'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Сторона квадрата'), 200);
    expect(find.text('Сторона квадрата'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('1 мин'), 200);
    await tester.ensureVisible(find.text('1 мин'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 мин'));
    await tester.pumpAndSettle();
    expect(env.state.rhythm.minutes, 1);
    expect(env.state.rhythm.mode, BreathingMode.box);

    await openSession(tester);
    expect(find.text('Квадратное дыхание'), findsOneWidget);
    expect(find.text('Вдох'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('1. Вдох'), findsWidgets);
    expect(find.text('4. Задержка'), findsWidgets);
    expect(env.device.keepAwakeCalls, [true]);

    await advance(tester, env, 4.5);
    expect(find.text('Задержка'), findsOneWidget);
    expect(find.text('после вдоха'), findsOneWidget);

    // Пауза кнопкой: всё замирает.
    await tester.tap(find.text('Пауза'));
    await tester.pump();
    expect(find.text('Занятие приостановлено'), findsOneWidget);
    expect(find.text('Продолжить'), findsOneWidget);
    expect(
      find.text('4'),
      findsOneWidget,
    ); // 4.5 с → до конца задержки 3.5 → «4»
    await advance(tester, env, 10);
    expect(find.text('Задержка'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(env.device.keepAwakeCalls.last, isFalse);

    await tester.tap(find.text('Продолжить'));
    await tester.pump();
    expect(find.text('Занятие приостановлено'), findsNothing);

    // Пробел — пауза и продолжение с клавиатуры.
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('Занятие приостановлено'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('Занятие приостановлено'), findsNothing);

    // Esc — вопрос о завершении; «Продолжить занятие» возвращает к практике.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Завершить занятие?'), findsOneWidget);
    await tester.tap(find.text('Продолжить занятие'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Завершить занятие?'), findsNothing);
    expect(find.text('Занятие приостановлено'), findsNothing);

    await advance(tester, env, 4);
    expect(find.text('Выдох'), findsOneWidget);

    // До конца: 60 с практики (паузы не считаются).
    await advance(tester, env, 52);
    await tester.pumpAndSettle();
    expect(find.text('Занятие завершено'), findsOneWidget);
    expect(find.text('Завершённых циклов'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    expect(env.state.history.length, 1);
    expect(env.state.history.first.completedCycles, 4);
    expect(env.state.history.first.activeSeconds, 60);
    expect(env.state.history.first.reachedPlannedEnd, isTrue);

    await tester.ensureVisible(find.text('На главный экран'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('На главный экран'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Начать'), findsOneWidget);
    expect(env.state.rhythm.mode, BreathingMode.box);
  });

  testWidgets('длительность видна сразу и меняется на 5 минут', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env(rhythm: RhythmSettings.defaults.copyWith(minutes: 1));
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();

    // Сводка у кнопки «Начать» ведёт к выбору длительности.
    await tester.tap(find.textContaining('1 минута · цикл'));
    await tester.pumpAndSettle();
    expect(find.text('Длительность занятия').hitTestable(), findsOneWidget);
    await tester.tap(find.text('5 мин'));
    await tester.pumpAndSettle();
    expect(env.state.rhythm.minutes, 5);
    expect(find.textContaining('5 минут · цикл'), findsOneWidget);

    // «Своё» — например, 4 минуты.
    await tester.tap(find.text('Своё'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '4');
    await tester.pumpAndSettle();
    expect(env.state.rhythm.minutes, 4);
    expect(find.textContaining('4 минуты · цикл'), findsOneWidget);
  });

  testWidgets('режим можно выбрать экранным диктором', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final handle = tester.ensureSemantics();
    final env = Env();
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();

    final label = RegExp(r'^Квадратное дыхание\.');
    final tile = find.bySemanticsLabel(label);
    expect(tile, findsOneWidget);
    expect(
      tester.getSemantics(tile),
      isSemantics(isButton: true, hasTapAction: true, isSelected: false),
    );

    tester.semantics.tap(find.semantics.byLabel(label));
    await tester.pumpAndSettle();
    expect(env.state.rhythm.mode, BreathingMode.box);
    expect(
      tester.getSemantics(tile),
      isSemantics(isButton: true, isSelected: true),
    );
    handle.dispose();
  });

  testWidgets('автопауза при сворачивании и понятное объяснение', (
    tester,
  ) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env();
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();
    await openSession(tester);
    await advance(tester, env, 2);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    env.clock.advance(const Duration(minutes: 3));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.text('Занятие приостановлено'), findsOneWidget);
    expect(find.textContaining('свёрнуто'), findsOneWidget);
    // Свёрнутое время не засчитано: всё ещё вдох, осталось 2 с.
    expect(find.text('Вдох'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Продолжить'));
    await tester.pump();
    await advance(tester, env, 2.2);
    expect(find.text('Выдох'), findsOneWidget);
  });

  testWidgets('переключение визуализаций во время занятия', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env(
      rhythm: RhythmSettings.defaults.copyWith(mode: BreathingMode.box),
    );
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();
    await openSession(tester);
    await advance(tester, env, 1);
    expect(find.byType(BreathVisual), findsOneWidget);

    Future<void> pick(String item) async {
      await tester.tap(find.byTooltip('Вид анимации'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(item).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await pick('Круг');
    expect(env.state.settings.visualization, VisualizationKind.circle);
    expect(find.byType(BreathVisual), findsOneWidget);
    await advance(tester, env, 1);

    await pick('Без анимации');
    expect(env.state.settings.visualization, VisualizationKind.none);
    // Иллюстрация остаётся на экране — неподвижная.
    expect(find.byType(BreathVisual), findsOneWidget);
    expect(find.text('Вдох'), findsOneWidget);
    await advance(tester, env, 1);

    await pick('Лёгкие');
    await pick('Уменьшить движение');
    expect(env.state.settings.reduceMotion, isTrue);
    expect(find.byType(BreathVisual), findsOneWidget);
    await advance(tester, env, 2);
    expect(find.text('Задержка'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('размер анимации не меняется при смене фаз и паузе', (
    tester,
  ) async {
    await setScreen(tester, const Size(412, 915));
    final env = Env(
      rhythm: RhythmSettings.defaults.copyWith(mode: BreathingMode.box),
    );
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();
    await openSession(tester);

    Rect visualRect() => tester.getRect(find.byType(BreathVisual));
    final initial = visualRect();
    for (final t in [2.0, 4.0, 4.0, 4.0]) {
      await advance(tester, env, t);
      expect(visualRect(), initial, reason: 'фаза ${env.clock.now}');
    }
    await tester.tap(find.text('Пауза'));
    await tester.pump();
    expect(find.text('Занятие приостановлено'), findsOneWidget);
    expect(visualRect(), initial);
    await tester.tap(find.text('Продолжить'));
    await tester.pump();
    expect(visualRect(), initial);
  });

  testWidgets('звук и вибрация при смене фаз', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env(
      settings: AppSettings.defaults.copyWith(soundOn: true, vibrationOn: true),
      rhythm: RhythmSettings.defaults.copyWith(mode: BreathingMode.box),
    );
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();
    await openSession(tester);
    await advance(tester, env, 8.5);
    expect(env.sound.played, [
      SessionCue.inhale,
      SessionCue.holdAfterInhale,
      SessionCue.exhale,
    ]);
    expect(env.device.vibrations.length, 3);
  });

  testWidgets('некорректное своё время не запускает занятие', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env();
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Своё'), 200);
    await tester.ensureVisible(find.text('Своё'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Своё'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.pumpAndSettle();
    expect(find.textContaining('от 1 до 60 минут'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Начать'));
    await tester.pumpAndSettle();
    expect(find.text('Пауза'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.enterText(find.byType(TextField), '7');
    await tester.pumpAndSettle();
    expect(env.state.rhythm.minutes, 7);
  });

  testWidgets('очистка истории с подтверждением', (tester) async {
    await setScreen(tester, const Size(400, 860));
    final env = Env();
    await env.state.addHistory(
      HistoryEntry(
        startedAt: DateTime(2026, 11, 15, 9, 30),
        activeSeconds: 300,
        completedCycles: 30,
        modeTitle: 'Без задержек',
        rhythmText: 'Вдох 4 с · выдох 6 с',
        reachedPlannedEnd: true,
      ),
    );
    await tester.pumpWidget(TihoeApp(services: env.services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Очистить историю'), 300);
    await tester.ensureVisible(find.text('Очистить историю'));
    await tester.pumpAndSettle();
    expect(find.textContaining('15 нояб., 09:30'), findsOneWidget);
    await tester.tap(find.text('Очистить историю'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Очистить'));
    await tester.pumpAndSettle();
    expect(env.state.history, isEmpty);
    expect(find.text('Здесь появятся завершённые занятия.'), findsOneWidget);
  });

  group('Вёрстка без переполнения', () {
    final cases = <(String, Size, double)>[
      ('узкий телефон, шрифт ×2', const Size(320, 640), 2.0),
      ('телефон, шрифт ×1.3', const Size(390, 844), 1.3),
      ('телефон горизонтально', const Size(844, 390), 1.0),
      ('планшет', const Size(820, 1180), 1.0),
      ('широкий экран ПК', const Size(1440, 900), 1.0),
    ];
    for (final (name, size, scale) in cases) {
      for (final viz in VisualizationKind.values) {
        testWidgets('$name — ${viz.title}', (tester) async {
          await setScreen(tester, size, textScale: scale);
          final env = Env(
            settings: AppSettings.defaults.copyWith(visualization: viz),
            rhythm: RhythmSettings.defaults.copyWith(mode: BreathingMode.box),
          );
          await tester.pumpWidget(TihoeApp(services: env.services));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(FilledButton, 'Начать').first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          await advance(tester, env, 1);
          await tester.tap(find.widgetWithText(FilledButton, 'Пауза'));
          await tester.pump();
          expect(find.text('Занятие приостановлено'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
