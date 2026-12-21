import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';
import 'package:survey_kit_audio/survey_kit_audio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = 'com.ryanheise.just_audio';
  late List<Completer<void>> loads;
  late List<String> disposed;
  late List<String> ids;
  late List<String> playback;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> sendEvent(
    String id,
    ProcessingState state, {
    int? errorCode,
  }) async {
    await messenger.handlePlatformMessage(
      '$channel.events.$id',
      const StandardMethodCodec().encodeSuccessEnvelope({
        'processingState': state.index,
        'updateTime': 0,
        'updatePosition': 0,
        'bufferedPosition': 0,
        'duration': const Duration(seconds: 30).inMicroseconds,
        'errorCode': errorCode,
      }),
      null,
    );
  }

  setUp(() {
    loads = [];
    disposed = [];
    ids = [];
    playback = [];
    messenger.setMockMethodCallHandler(
      const MethodChannel('$channel.methods'),
      (call) async {
        final args = call.arguments as Map<Object?, Object?>;
        if (call.method == 'init') {
          final id = args['id']! as String;
          ids.add(id);
          for (final stream in ['events', 'data']) {
            messenger.setMockMethodCallHandler(
              MethodChannel('$channel.$stream.$id'),
              (_) async => null,
            );
          }
          messenger.setMockMethodCallHandler(
            MethodChannel('$channel.methods.$id'),
            (method) async {
              if (method.method == 'load') {
                final load = Completer<void>();
                loads.add(load);
                await load.future;
                await sendEvent(id, ProcessingState.ready);
              } else if (method.method == 'play' || method.method == 'pause') {
                playback.add(method.method);
              } else if (method.method == 'seek') {
                throw PlatformException(
                  code: 'SeekError',
                  message: 'Unavailable',
                );
              }
              return <String, Object?>{};
            },
          );
        } else if (call.method == 'disposePlayer') {
          disposed.add(args['id']! as String);
        }
        return <String, Object?>{};
      },
    );
  });

  const content = AudioContent(
    id: 'audio-1',
    url: 'https://example.com/clip.mp3',
    autoPlay: true,
    title: 'Title',
    subtitle: 'Subtitle',
    externalLink: 'https://example.com/transcript',
  );

  group('AudioContent JSON', () {
    test('round-trips through jsonEncode and jsonDecode', () {
      final decoded =
          jsonDecode(jsonEncode(content.toJson())) as Map<String, dynamic>;
      final restored = AudioContent.fromJson(decoded);

      expect(decoded['type'], AudioContent.type);
      expect(restored.toJson(), content.toJson());
    });

    test('dispatches through Content.fromJson once registered', () {
      Content.registerFromJson(AudioContent.type, AudioContent.fromJson);

      final restored = Content.fromJson(
        jsonDecode(jsonEncode(content.toJson())) as Map<String, dynamic>,
      );

      expect(restored, isA<AudioContent>());
      expect(restored.toJson(), content.toJson());
    });

    test('applies defaults for optional fields', () {
      final restored = AudioContent.fromJson(const {
        'type': 'audio',
        'url': 'https://example.com/clip.mp3',
      });

      expect(restored.autoPlay, isFalse);
      expect(restored.title, isNull);
      expect(restored.externalLink, isNull);
    });
  });

  testWidgets('plugin builder renders the audio widget', (tester) async {
    final builder = SurveyKitAudio().contentWidgetBuilders[AudioContent]!;

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: builder(content))),
    );
    await tester.pump();

    expect(find.byType(AudioWidget), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Subtitle'), findsOneWidget);
    expect(
      find.text('https://example.com/transcript', findRichText: true),
      findsOneWidget,
    );
    await _pumpUntil(tester, () => loads.isNotEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    loads.single.complete();
    await _pumpUntil(tester, () => disposed.isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  Widget screen(String url) => MaterialApp(
    home: Scaffold(
      body: AudioWidget(audioContent: AudioContent(url: url)),
    ),
  );

  testWidgets(
    'a failed load releases the audio player and retry creates a new one',
    (tester) async {
      await tester.pumpWidget(screen(content.url));
      await _pumpUntil(tester, () => loads.isNotEmpty);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      loads.single.completeError(
        PlatformException(code: '404', message: 'Unavailable'),
      );
      await _pumpUntil(tester, () => disposed.isNotEmpty);
      expect(find.byType(Slider), findsNothing);
      expect(tester.takeException(), isA<PlayerException>());
      expect(disposed.single, ids.first);
      await tester.tap(find.byTooltip('Retry audio'));
      await tester.pump();
      await _pumpUntil(tester, () => loads.length == 2);
      expect(ids.toSet(), hasLength(2));
      loads.last.complete();
      await _pumpUntil(
        tester,
        () => find.byTooltip('Play audio').evaluate().isNotEmpty,
      );
      expect(find.byType(Slider), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpUntil(tester, () => disposed.length == 2);
      expect(disposed, ids);
    },
  );

  testWidgets('source changes and disposal ignore late audio failures', (
    tester,
  ) async {
    await tester.pumpWidget(screen(content.url));
    await _pumpUntil(tester, () => loads.isNotEmpty);
    await tester.pumpWidget(screen('https://example.com/new.mp3'));
    await _pumpUntil(tester, () => loads.length == 2);
    loads.first.completeError(
      PlatformException(code: '404', message: 'Old source'),
    );
    await tester.pump();
    expect(find.byTooltip('Retry audio'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    loads.last.completeError(
      PlatformException(code: '404', message: 'Late failure'),
    );
    await _pumpUntil(tester, () => disposed.length == 2);
    expect(disposed.toSet(), hasLength(2));
    expect(tester.takeException(), isNull);
  });

  for (final loading in [false, true]) {
    testWidgets(
      'branching away from ${loading ? 'loading' : 'playing'} audio keeps it paused',
      (tester) async {
        final controller = SurveyController();
        await tester.pumpWidget(
          MaterialApp(
            home: SurveyKit(
              surveyController: controller,
              task: SurveyFlow(
                steps: [
                  Step(
                    id: 'clip',
                    content: const [
                      AudioContent(
                        url: 'https://example.com/clip.mp3',
                        autoPlay: true,
                      ),
                    ],
                  ),
                  Step(id: 'skip', content: const []),
                  Step(
                    id: 'target',
                    content: const [TextContent(text: 'Target')],
                  ),
                ],
                navigationRules: {'clip': DirectNavigationRule('target')},
              ),
              registries: [SurveyKitAudio()],
              onResult: (_) {},
            ),
          ),
        );
        await _pumpUntil(tester, () => loads.isNotEmpty);
        if (!loading) {
          loads.single.complete();
          await _pumpUntil(tester, () => playback.contains('play'));
          expect(find.byTooltip('Pause audio'), findsOneWidget);
        }
        controller.next();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Target'), findsOneWidget);
        if (loading) {
          loads.single.complete();
        } else {
          await _pumpUntil(tester, () => playback.contains('pause'));
        }
        await _pumpUntil(
          tester,
          () => find
              .byTooltip('Play audio', skipOffstage: false)
              .evaluate()
              .isNotEmpty,
        );
        controller.stepBack();
        await tester.pumpAndSettle();
        expect(find.byTooltip('Play audio'), findsOneWidget);
        expect(playback, loading ? isEmpty : ['play', 'pause']);
        expect(ids, hasLength(1));
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpUntil(tester, () => disposed.isNotEmpty);
      },
    );
  }

  testWidgets('a failed seek releases the player and offers retry', (
    tester,
  ) async {
    await tester.pumpWidget(screen(content.url));
    await _pumpUntil(tester, () => loads.isNotEmpty);
    loads.single.complete();
    await _pumpUntil(
      tester,
      () => find.byTooltip('Play audio').evaluate().isNotEmpty,
    );
    await tester.tap(find.byType(Slider));
    await _pumpUntil(tester, () => disposed.isNotEmpty);
    expect(find.byTooltip('Retry audio'), findsOneWidget);
    expect(tester.takeException(), isA<PlatformException>());
  });

  testWidgets('audio stream errors offer retry after initialization', (
    tester,
  ) async {
    await tester.pumpWidget(screen(content.url));
    await _pumpUntil(tester, () => loads.isNotEmpty);
    loads.single.complete();
    await _pumpUntil(
      tester,
      () => find.byTooltip('Play audio').evaluate().isNotEmpty,
    );
    await sendEvent(ids.single, ProcessingState.idle, errorCode: 1);
    await _pumpUntil(tester, () => disposed.isNotEmpty);
    expect(find.byTooltip('Retry audio'), findsOneWidget);
    expect(tester.takeException(), isA<PlayerException>());
  });
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 10 && !ready(); i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
  await tester.pump();
  expect(ready(), isTrue);
}
