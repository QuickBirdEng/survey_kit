@TestOn('chrome')
library;

import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:survey_kit_video/survey_kit_video.dart';
import 'package:web/web.dart' as web;

extension type _VideoSpy(JSObject _) {
  external JSFunction get pause;
  external set pause(JSFunction callback);
}

class _VideoRegistry extends ui_web.PlatformViewRegistry {
  final _elements = <int, web.Element>{};

  web.HTMLVideoElement get video =>
      _elements.values.single as web.HTMLVideoElement;

  @override
  Object getViewById(int viewId) => _elements[viewId]!;

  Future<void> handleView(MethodCall call) async {
    if (call.method == 'create') {
      final args = call.arguments as Map<Object?, Object?>;
      final params = args['params'] as Map<Object?, Object?>?;
      final tag = params?['tagName'] as String? ?? 'div';
      _elements[args['id']! as int] = web.document.createElement(tag);
    } else if (call.method == 'dispose') {
      _elements.remove(call.arguments);
    }
  }
}

void main() {
  const firstUrl = 'data:video/mp4;base64,AAAA';
  const secondUrl = 'data:video/mp4;base64,BBBB';
  late _VideoRegistry registry;

  setUp(() {
    registry = _VideoRegistry();
    ui_web.debugOverridePlatformViewRegistry(registry);
    addTearDown(() => ui_web.debugOverridePlatformViewRegistry(null));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform_views,
          registry.handleView,
        );
  });

  Future<web.HTMLVideoElement> showPlayer(
    WidgetTester tester,
    String src,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: WebVideoPlayer(src))),
    );
    await tester.pump();
    return registry.video;
  }

  testWidgets(
    'a replacement waits for its own metadata and ignores stale events',
    (tester) async {
      final first = await showPlayer(tester, firstUrl);
      expect(first.controls, isTrue);
      expect(first.src, startsWith(firstUrl));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      first.dispatchEvent(web.Event('loadedmetadata'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);

      final second = await showPlayer(tester, secondUrl);
      expect(first.getAttribute('src'), isNull);
      expect(second.src, startsWith(secondUrl));
      first
        ..dispatchEvent(web.Event('error'))
        ..dispatchEvent(web.Event('loadedmetadata'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      second.dispatchEvent(web.Event('loadedmetadata'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(HtmlElementView), findsOneWidget);
    },
  );

  testWidgets('covering the video pauses it and cancels pending autoplay', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: WebVideoPlayer(firstUrl, autoplay: true)),
      ),
    );
    await tester.pump();
    final video = registry.video;
    var pauses = 0;
    final spy = _VideoSpy(video);
    final original = spy.pause;
    spy.pause = (() {
      pauses++;
      original.callAsFunction(video);
    }).toJS;
    addTearDown(() => spy.pause = original);
    expect(video.autoplay, isTrue);
    final navigator = Navigator.of(tester.element(find.byType(WebVideoPlayer)))
      ..push<void>(MaterialPageRoute(builder: (_) => const Scaffold()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(video.autoplay, isFalse);
    expect(pauses, isPositive);
    final beforeLatePlay = pauses;
    video
      ..dispatchEvent(web.Event('loadedmetadata'))
      ..dispatchEvent(web.Event('play'));
    expect(pauses, greaterThan(beforeLatePlay));
    navigator.pop();
    await tester.pumpAndSettle();
    expect(registry.video, same(video));
    expect(video.autoplay, isFalse);
  });

  testWidgets('retry creates a fresh video and disposal releases the source', (
    tester,
  ) async {
    final failed = await showPlayer(tester, firstUrl);
    failed.dispatchEvent(web.Event('error'));
    await tester.pump();
    expect(failed.getAttribute('src'), isNull);
    expect(find.byType(HtmlElementView), findsNothing);

    await tester.tap(find.byTooltip('Retry video'));
    await tester.pump();
    await tester.pump();
    final retried = registry.video;
    expect(retried, isNot(same(failed)));
    expect(retried.src, startsWith(firstUrl));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(retried.getAttribute('src'), isNull);
  });
}
