import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:material_ui/material_ui.dart';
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
  ModalRoute<dynamic>? _route;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_route?.isCurrent == false) {
      _pauseIfPlaying();
    }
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
        looping: widget.loop,
      );
      setState(() => _chewieController = chewie);
      if (widget.autoPlay && _route?.isCurrent != false) {
        await controller.play();
      }
    } catch (error, stackTrace) {
      _fail(controller, error, stackTrace);
    }
  }

  void _checkPlayback() {
    final controller = _controller;
    final error = controller?.value.errorDescription;
    if (controller != null && error != null) {
      _fail(controller, StateError(error), StackTrace.current);
    } else if (_route?.isCurrent == false) {
      _pauseIfPlaying();
    }
  }

  void _pauseIfPlaying() {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isPlaying ||
        _chewieController?.isFullScreen == true) {
      return;
    }
    unawaited(
      controller.pause().catchError((Object error, StackTrace stackTrace) {
        _fail(controller, error, stackTrace);
      }),
    );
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
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (constraints.maxHeight >= 100)
                  const Icon(Icons.videocam_off_outlined, size: 48),
                Flexible(
                  child: IconButton(
                    tooltip: labels?['videoRetry'] ?? 'Retry video',
                    icon: const Icon(Icons.refresh),
                    onPressed: () => setState(_load),
                  ),
                ),
              ],
            ),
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
          if (info.visibleFraction == 0 && controller == _controller) {
            _pauseIfPlaying();
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final player = Chewie(controller: chewieController);
            if (constraints.maxWidth >= 240 && constraints.maxHeight >= 100) {
              return player;
            }
            return FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: 240, height: 135, child: player),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }
}
