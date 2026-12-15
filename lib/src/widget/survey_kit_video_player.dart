import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';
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
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SurveyKitVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != oldWidget.videoUrl ||
        widget.autoPlay != oldWidget.autoPlay ||
        widget.loop != oldWidget.loop) {
      _load();
    }
  }

  void _load() {
    _release();
    final url = Uri.tryParse(widget.videoUrl);
    _failed = url == null || widget.videoUrl.trim().isEmpty;
    if (url != null && !_failed) {
      final controller = VideoPlayerController.networkUrl(url);
      _controller = controller;
      unawaited(_initialize(controller));
    }
  }

  Future<void> _initialize(VideoPlayerController controller) async {
    try {
      await controller.initialize();
      if (!mounted || controller != _controller) {
        return;
      }
      controller.addListener(_checkPlayback);
      final chewie = ChewieController(
        videoPlayerController: controller,
        autoPlay: widget.autoPlay,
        looping: widget.loop,
      );
      setState(() => _chewieController = chewie);
    } catch (_) {
      _fail(controller);
    }
  }

  void _checkPlayback() {
    final controller = _controller;
    if (controller != null && controller.value.hasError) {
      _fail(controller);
    }
  }

  void _fail(VideoPlayerController controller) {
    if (mounted && controller == _controller) {
      _release();
      setState(() => _failed = true);
    }
  }

  void _release() {
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_checkPlayback);
    _chewieController?.dispose();
    _chewieController = null;
    unawaited(
      controller?.dispose().catchError((Object error) {
        debugPrint('Could not release video player (${error.runtimeType}).');
      }),
    );
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = SurveyConfiguration.maybeOf(context)?.localizations;
    final controller = _controller;
    final chewie = _chewieController;
    if (_failed) {
      return Center(
        heightFactor: 1,
        child: TextButton.icon(
          onPressed: () => setState(_load),
          icon: const Icon(Icons.refresh),
          label: Text(labels?['videoRetry'] ?? 'Could not load video. Retry'),
        ),
      );
    }
    if (controller == null || chewie == null) {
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
      aspectRatio: chewie.aspectRatio ?? controller.value.aspectRatio,
      child: VisibilityDetector(
        key: ObjectKey(controller),
        onVisibilityChanged: (info) {
          if (info.visibleFraction == 0 &&
              controller == _controller &&
              controller.value.isPlaying) {
            unawaited(
              controller.pause().catchError((Object _) => _fail(controller)),
            );
          }
        },
        child: Chewie(controller: chewie),
      ),
    );
  }
}
