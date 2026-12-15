import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/src/widget/survey_kit_audio_player.dart';
import 'package:survey_kit/src/widget/survey_kit_video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _VideoPlatform extends VideoPlayerPlatform {
  final urls = <String?>[];
  final events = <StreamController<VideoEvent>>[];
  final disposed = <int>[];

  @override
  Future<void> init() async {}

  @override
  Future<int> createWithOptions(VideoCreationOptions options) async {
    urls.add(options.dataSource.uri);
    events.add(StreamController<VideoEvent>());
    return events.length - 1;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => events[playerId].stream;

  @override
  Future<void> dispose(int playerId) async {
    disposed.add(playerId);
    await events[playerId].close();
  }
}

Widget _screen(Widget content) => MaterialApp(home: Scaffold(body: content));

Future<void> _pumpUntil(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 10 && !ready(); i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
  expect(ready(), isTrue);
}

void main() {
  group('Video content', () {
    late _VideoPlatform platform;
    const first = SurveyKitVideoPlayer(
      videoUrl: 'https://example.com/first.mp4',
    );
    const second = SurveyKitVideoPlayer(
      videoUrl: 'https://example.com/second.mp4',
    );

    setUp(() {
      final original = VideoPlayerPlatform.instance;
      platform = _VideoPlatform();
      VideoPlayerPlatform.instance = platform;
      addTearDown(() => VideoPlayerPlatform.instance = original);
    });

    testWidgets('a failed load releases the player and can be retried', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(first));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      platform.events.single.addError(
        PlatformException(code: 'VideoError', message: 'Unavailable'),
      );
      await tester.pumpAndSettle();
      await _pumpUntil(tester, () => platform.disposed.length == 1);
      expect(platform.disposed, [0]);
      await tester.tap(find.text('Could not load video. Retry'));
      await tester.pump();
      expect(platform.urls, [first.videoUrl, first.videoUrl]);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpUntil(tester, () => platform.disposed.length == 2);
      expect(platform.disposed, [0, 1]);
    });

    testWidgets('replacing a loading video disposes only its own player', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(first));
      await tester.pumpWidget(_screen(second));
      await tester.pumpWidget(_screen(second));
      expect(platform.urls, [first.videoUrl, second.videoUrl]);
      await _pumpUntil(tester, () => platform.disposed.length == 1);
      expect(platform.disposed, [0]);
      expect(platform.events.last.hasListener, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpUntil(tester, () => platform.disposed.length == 2);
      expect(platform.disposed, [0, 1]);
    });
  });

  group('Audio content', () {
    const source = SurveyKitAudioPlayer(
      audioUrl: 'https://example.com/test.mp3',
    );
    const channel = 'com.ryanheise.just_audio';
    late List<Completer<void>> loads;
    late List<String> disposed;

    setUp(() {
      loads = [];
      disposed = [];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('$channel.methods'),
        (call) async {
          final args = call.arguments as Map<Object?, Object?>;
          if (call.method == 'init') {
            final id = args['id']! as String;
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

    testWidgets('retrying failed audio creates a fresh player', (tester) async {
      await tester.pumpWidget(_screen(source));
      await _pumpUntil(tester, () => loads.isNotEmpty);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      loads.single.completeError(
        PlatformException(code: '404', message: 'Unavailable'),
      );
      await tester.pumpAndSettle();
      await _pumpUntil(tester, () => disposed.isNotEmpty);
      await tester.tap(find.text('Could not load audio. Retry'));
      await tester.pump();
      await _pumpUntil(tester, () => loads.length == 2);
      await tester.pumpWidget(const SizedBox.shrink());
      loads.last.complete();
      await tester.pump();
      await _pumpUntil(tester, () => disposed.length == 2);
      expect(disposed.toSet(), hasLength(2));
    });

    testWidgets('late failures cannot replace a newer audio source', (
      tester,
    ) async {
      await tester.pumpWidget(_screen(source));
      await _pumpUntil(tester, () => loads.isNotEmpty);
      await tester.pumpWidget(
        _screen(
          const SurveyKitAudioPlayer(audioUrl: 'https://example.com/new.mp3'),
        ),
      );
      await _pumpUntil(tester, () => loads.length == 2);
      loads.first.completeError(
        PlatformException(code: '404', message: 'Old source'),
      );
      await tester.pump();
      expect(find.text('Could not load audio. Retry'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      loads.last.completeError(
        PlatformException(code: '404', message: 'Late failure'),
      );
      await tester.pump();
      await _pumpUntil(tester, () => disposed.length == 2);
      expect(disposed.toSet(), hasLength(2));
    });
  });
}
