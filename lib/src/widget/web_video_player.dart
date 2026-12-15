import 'dart:async';

import 'package:flutter/material.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';
import 'package:universal_html/html.dart' as html;

class WebVideoPlayer extends StatefulWidget {
  const WebVideoPlayer(
    this.src, {
    super.key,
    this.autoplay = false,
    this.controls = true,
    this.loop = false,
    this.startAt = 0,
    this.aspectRatio = 16 / 9,
  });

  final String src;
  final double startAt;

  final bool autoplay;
  final bool loop;

  final bool controls;
  final double aspectRatio;

  @override
  State<WebVideoPlayer> createState() => _WebVideoPlayerState();
}

class _WebVideoPlayerState extends State<WebVideoPlayer> {
  html.VideoElement? _video;
  StreamSubscription<html.Event>? _metadata;
  StreamSubscription<html.Event>? _errors;
  Key _viewKey = UniqueKey();
  bool _loaded = false;
  bool _failed = false;

  @override
  void didUpdateWidget(WebVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.src != oldWidget.src || widget.startAt != oldWidget.startAt) {
      _reset();
    } else {
      _video
        ?..autoplay = widget.autoplay
        ..controls = widget.controls
        ..loop = widget.loop;
    }
  }

  void _attach(Key key, Object element) {
    if (!mounted || key != _viewKey) {
      return;
    }
    final video = element as html.VideoElement;
    _video = video;
    _metadata = video.onLoadedMetadata.listen((_) {
      if (mounted && video == _video) {
        setState(() => _loaded = true);
      }
    });
    _errors = video.onError.listen((_) {
      if (mounted && video == _video) {
        _release();
        setState(() => _failed = true);
      }
    });
    video
      ..autoplay = widget.autoplay
      ..loop = widget.loop
      ..controls = widget.controls
      ..preload = 'metadata'
      ..style.border = 'none'
      ..style.height = '100%'
      ..style.width = '100%'
      ..setAttribute('controlsList', 'nodownload')
      ..setAttribute('playsinline', 'true')
      ..src = '${widget.src}#t=${widget.startAt}';
  }

  void _reset() {
    _release();
    _viewKey = UniqueKey();
    _loaded = false;
    _failed = false;
  }

  void _release() {
    unawaited(_metadata?.cancel());
    unawaited(_errors?.cancel());
    _video
      ?..pause()
      ..removeAttribute('src')
      ..load();
    _video = null;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = SurveyConfiguration.maybeOf(context)?.localizations;
    if (_failed || widget.src.trim().isEmpty) {
      return Center(
        heightFactor: 1,
        child: TextButton.icon(
          onPressed: () => setState(_reset),
          icon: const Icon(Icons.refresh),
          label: Text(labels?['videoRetry'] ?? 'Could not load video. Retry'),
        ),
      );
    }
    final viewKey = _viewKey;
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          HtmlElementView.fromTagName(
            key: viewKey,
            tagName: 'video',
            onElementCreated: (element) => _attach(viewKey, element),
          ),
          if (!_loaded)
            IgnorePointer(
              child: Center(
                child: CircularProgressIndicator.adaptive(
                  semanticsLabel: labels?['videoLoading'] ?? 'Loading video',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
