import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';
import 'package:survey_kit/survey_kit.dart' show SurveyConfiguration;
import 'package:web/web.dart' as web;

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
  web.HTMLVideoElement? _video;
  ModalRoute<dynamic>? _route;
  Key _viewKey = UniqueKey();
  bool _isLoaded = false;
  bool _hasError = false;

  late final JSFunction _onLoadedMetadata = ((web.Event _) {
    if (mounted) {
      setState(() => _isLoaded = true);
    }
  }).toJS;

  late final JSFunction _onError = ((web.Event _) {
    if (mounted) {
      _release();
      setState(() => _hasError = true);
    }
  }).toJS;

  late final JSFunction _onPlay = ((web.Event _) {
    if (_route?.isCurrent == false) {
      _video?.pause();
    }
  }).toJS;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_route?.isCurrent == false) {
      _video
        ?..autoplay = false
        ..pause();
    }
  }

  @override
  void didUpdateWidget(covariant WebVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.src != widget.src || oldWidget.startAt != widget.startAt) {
      _reset();
    } else {
      if (oldWidget.autoplay != widget.autoplay) {
        _video?.autoplay = widget.autoplay && _route?.isCurrent != false;
      }
      _video
        ?..loop = widget.loop
        ..controls = widget.controls;
    }
  }

  void _reset() {
    _release();
    _viewKey = UniqueKey();
    _isLoaded = false;
    _hasError = false;
  }

  void _release() {
    _video
      ?..removeEventListener('loadedmetadata', _onLoadedMetadata)
      ..removeEventListener('error', _onError)
      ..removeEventListener('play', _onPlay)
      ..pause()
      ..removeAttribute('src')
      ..load();
    _video = null;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _onElementCreated(Key key, Object element) {
    if (!mounted || key != _viewKey) {
      return;
    }
    final video = element as web.HTMLVideoElement;
    _video = video;
    video
      ..addEventListener('loadedmetadata', _onLoadedMetadata)
      ..addEventListener('error', _onError)
      ..addEventListener('play', _onPlay)
      ..setAttribute('controlsList', 'nodownload')
      ..playsInline = true
      ..style.border = 'none'
      ..style.height = '100%'
      ..style.width = '100%'
      ..autoplay = widget.autoplay && _route?.isCurrent != false
      ..loop = widget.loop
      ..controls = widget.controls
      ..src = '${widget.src}#t=${widget.startAt}';
  }

  @override
  Widget build(BuildContext context) {
    final labels = context
        .dependOnInheritedWidgetOfExactType<SurveyConfiguration>()
        ?.localizations;
    final viewKey = _viewKey;
    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: _hasError || widget.src.trim().isEmpty
          ? Center(
              child: IconButton(
                tooltip: labels?['videoRetry'] ?? 'Retry video',
                iconSize: 48,
                icon: const Icon(Icons.refresh),
                onPressed: () => setState(_reset),
              ),
            )
          : Stack(
              alignment: Alignment.center,
              children: [
                HtmlElementView.fromTagName(
                  key: viewKey,
                  tagName: 'video',
                  onElementCreated: (element) =>
                      _onElementCreated(viewKey, element),
                ),
                if (!_isLoaded)
                  CircularProgressIndicator.adaptive(
                    semanticsLabel: labels?['videoLoading'] ?? 'Loading video',
                  ),
              ],
            ),
    );
  }
}
