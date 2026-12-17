import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:survey_kit/survey_kit.dart' show SurveyConfiguration;
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class SurveyKitVideoPlayer extends StatefulWidget {
  const SurveyKitVideoPlayer({
    super.key,
    required this.videoUrl,
    this.loop = false,
    this.autoPlay = false,
  });

  final String videoUrl;
  final bool loop;
  final bool autoPlay;

  @override
  State<SurveyKitVideoPlayer> createState() => _SurveyKitVideoPlayerState();
}

class _SurveyKitVideoPlayerState extends State<SurveyKitVideoPlayer> {
  VideoPlayerController? _controller;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SurveyKitVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl ||
        oldWidget.loop != widget.loop ||
        oldWidget.autoPlay != widget.autoPlay) {
      _load();
    }
  }

  void _load() {
    _disposeControllers();
    final url = Uri.tryParse(widget.videoUrl);
    if (url == null || widget.videoUrl.trim().isEmpty) {
      return;
    }
    final controller = VideoPlayerController.networkUrl(url);
    _controller = controller;
    unawaited(_initialize(controller));
  }

  Future<void> _initialize(VideoPlayerController controller) async {
    try {
      await controller.initialize();
      if (!mounted || controller != _controller) {
        return;
      }
      if (controller.value.errorDescription case final error?) {
        throw StateError(error);
      }
      controller.addListener(_checkPlayback);
      final chewie = ChewieController(
        videoPlayerController: controller,
        autoPlay: widget.autoPlay,
        looping: widget.loop,
      );
      setState(() => _chewieController = chewie);
    } catch (error, stackTrace) {
      _fail(controller, error, stackTrace);
    }
  }

  void _checkPlayback() {
    final controller = _controller;
    final error = controller?.value.errorDescription;
    if (controller != null && error != null) {
      _fail(controller, StateError(error), StackTrace.current);
    }
  }

  void _fail(
    VideoPlayerController controller,
    Object error,
    StackTrace stackTrace,
  ) {
    if (!mounted || controller != _controller) {
      return;
    }
    final loading = _chewieController == null;
    setState(_disposeControllers);
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'survey_kit_video',
        context: ErrorDescription(
          loading ? 'while initializing video' : 'during video playback',
        ),
      ),
    );
  }

  void _disposeControllers() {
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_checkPlayback);
    _chewieController?.dispose();
    _chewieController = null;
    unawaited(
      controller?.dispose().catchError((Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'survey_kit_video',
            context: ErrorDescription('while disposing video'),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = context
        .dependOnInheritedWidgetOfExactType<SurveyConfiguration>()
        ?.localizations;
    final controller = _controller;
    if (controller == null) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off_outlined, size: 48),
              IconButton(
                tooltip: labels?['videoRetry'] ?? 'Retry video',
                icon: const Icon(Icons.refresh),
                onPressed: () => setState(_load),
              ),
            ],
          ),
        ),
      );
    }

    final chewieController = _chewieController;
    if (chewieController == null) {
      return SizedBox(
        height: 200,
        child: Center(
          child: CircularProgressIndicator.adaptive(
            semanticsLabel: labels?['videoLoading'] ?? 'Loading video',
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: chewieController.aspectRatio ?? 16 / 9,
      child: VisibilityDetector(
        key: ObjectKey(controller),
        onVisibilityChanged: (info) {
          if (info.visibleFraction == 0 &&
              controller == _controller &&
              controller.value.isPlaying) {
            unawaited(
              controller.pause().catchError((
                Object error,
                StackTrace stackTrace,
              ) {
                _fail(controller, error, stackTrace);
              }),
            );
          }
        },
        child: Chewie(controller: chewieController),
      ),
    );
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }
}
