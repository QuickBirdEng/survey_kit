import 'dart:async';
import 'dart:convert';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';
import 'package:survey_kit_video/survey_kit_video.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:visibility_detector/visibility_detector.dart';

void main() {
  late _VideoPlatform platform;
  setUp(() {
    final original = VideoPlayerPlatform.instance;
    platform = _VideoPlatform();
    VideoPlayerPlatform.instance = platform;
    final interval = VisibilityDetectorController.instance.updateInterval;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    addTearDown(() {
      VideoPlayerPlatform.instance = original;
      VisibilityDetectorController.instance.updateInterval = interval;
    });
  });

  Future<void> expectDisposed(WidgetTester tester, List<int> ids) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(platform.disposed, ids);
  }

  const content = VideoContent(
    id: 'video-1',
    url: 'https://example.com/clip.mp4',
    autoPlay: true,
    loop: true,
    width: 320,
    height: 180,
    title: 'Title',
    subtitle: 'Subtitle',
    externalLink: 'https://example.com/more',
  );

  group('VideoContent JSON', () {
    test('round-trips through jsonEncode and jsonDecode', () {
      final decoded =
          jsonDecode(jsonEncode(content.toJson())) as Map<String, dynamic>;
      final restored = VideoContent.fromJson(decoded);

      expect(decoded['type'], VideoContent.type);
      expect(restored.toJson(), content.toJson());
    });

    test('dispatches through Content.fromJson once registered', () {
      Content.registerFromJson(VideoContent.type, VideoContent.fromJson);

      final restored = Content.fromJson(
        jsonDecode(jsonEncode(content.toJson())) as Map<String, dynamic>,
      );

      expect(restored, isA<VideoContent>());
      expect(restored.toJson(), content.toJson());
    });

    test('applies defaults for optional fields', () {
      final restored = VideoContent.fromJson(const {
        'type': 'video',
        'url': 'https://example.com/clip.mp4',
      });

      expect(restored.autoPlay, isFalse);
      expect(restored.loop, isFalse);
      expect(restored.width, isNull);
    });
  });

  testWidgets('plugin builder renders the video widget', (tester) async {
    final builder = SurveyKitVideo().contentWidgetBuilders[VideoContent]!;

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: builder(content))),
    );
    await tester.pump();

    expect(find.byType(VideoWidget), findsOneWidget);
    expect(find.byType(SurveyKitVideoPlayer), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Subtitle'), findsOneWidget);
    expect(
      find.text('https://example.com/more', findRichText: true),
      findsOneWidget,
    );
    expect(platform.urls.single, content.url);
    await tester.pumpWidget(const SizedBox.shrink());
    await expectDisposed(tester, [0]);
  });

  Widget screen(String url) => MaterialApp(
    home: Scaffold(body: SurveyKitVideoPlayer(videoUrl: url)),
  );

  testWidgets('malformed URLs show a retry without creating a player', (
    tester,
  ) async {
    await tester.pumpWidget(screen('https://[broken'));
    expect(find.byTooltip('Retry video'), findsOneWidget);
    expect(platform.urls, isEmpty);
    await tester.pumpWidget(screen(content.url));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(platform.urls, [content.url]);
    await tester.pumpWidget(const SizedBox.shrink());
    await expectDisposed(tester, [0]);
  });

  testWidgets('a failed video load releases its controller before retry', (
    tester,
  ) async {
    await tester.pumpWidget(screen(content.url));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    platform.events.single.addError(
      PlatformException(code: 'VideoError', message: 'Unavailable'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<PlatformException>());
    await expectDisposed(tester, [0]);
    await tester.tap(find.byTooltip('Retry video'));
    await tester.pump();
    expect(platform.urls, [content.url, content.url]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await expectDisposed(tester, [0, 1]);
  });

  testWidgets('replacing a loading video disposes only its own player', (
    tester,
  ) async {
    const next = 'https://example.com/new.mp4';
    await tester.pumpWidget(screen(content.url));
    await tester.pumpWidget(screen(next));
    await tester.pumpWidget(screen(next));
    expect(platform.urls, [content.url, next]);
    await expectDisposed(tester, [0]);
    expect(platform.events.last.hasListener, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await expectDisposed(tester, [0, 1]);
  });

  testWidgets(
    'video playback errors release the active player and allow retry',
    (tester) async {
      await tester.pumpWidget(screen(content.url));
      platform.events.single.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(seconds: 4),
          size: const Size(640, 360),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(Chewie), findsOneWidget);
      platform.events.single.addError(
        PlatformException(code: 'VideoError', message: 'Playback interrupted'),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isA<StateError>());
      await expectDisposed(tester, [0]);
      expect(find.byType(Chewie), findsNothing);
      expect(find.byTooltip('Retry video'), findsOneWidget);
    },
  );
}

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
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> pause(int playerId) async {}

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();

  @override
  Future<void> dispose(int playerId) async {
    disposed.add(playerId);
    await events[playerId].close();
  }
}
