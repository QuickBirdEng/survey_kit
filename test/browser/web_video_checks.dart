@TestOn('chrome')
library;

import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/src/widget/web_video_player.dart';
import 'package:universal_html/html.dart' as html;

class _VideoRegistry extends ui_web.PlatformViewRegistry {
  final _elements = <int, html.Element>{};

  html.VideoElement get video =>
      _elements.values.whereType<html.VideoElement>().single;

  @override
  Object getViewById(int viewId) => _elements[viewId]!;

  Future<void> handleView(MethodCall call) async {
    if (call.method == 'create') {
      final args = call.arguments as Map<Object?, Object?>;
      final params = args['params'] as Map<Object?, Object?>?;
      final tag = params?['tagName'] as String? ?? 'div';
      _elements[args['id']! as int] = html.Element.tag(tag);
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

  Future<html.VideoElement> showPlayer(WidgetTester tester, String src) async {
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
      first.dispatchEvent(html.Event('loadedmetadata'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);

      final second = await showPlayer(tester, secondUrl);
      expect(first.attributes['src'], isNull);
      expect(second.src, startsWith(secondUrl));
      first
        ..dispatchEvent(html.Event('error'))
        ..dispatchEvent(html.Event('loadedmetadata'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      second.dispatchEvent(html.Event('loadedmetadata'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(HtmlElementView), findsOneWidget);
    },
  );

  testWidgets('retry creates a fresh video and disposal releases the source', (
    tester,
  ) async {
    final failed = await showPlayer(tester, firstUrl);
    failed.dispatchEvent(html.Event('error'));
    await tester.pump();
    expect(failed.attributes['src'], isNull);
    expect(find.byType(HtmlElementView), findsNothing);

    await tester.tap(find.text('Could not load video. Retry'));
    await tester.pump();
    await tester.pump();
    final retried = registry.video;
    expect(retried, isNot(same(failed)));
    expect(retried.src, startsWith(firstUrl));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(retried.attributes['src'], isNull);
  });
}
