import 'dart:async';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:survey_kit/survey_kit.dart';
import 'package:survey_kit_audio/src/audio_content.dart';

class AudioWidget extends StatefulWidget {
  const AudioWidget({super.key, required this.audioContent});

  final AudioContent audioContent;

  @override
  State<AudioWidget> createState() => _AudioWidgetState();
}

class _AudioWidgetState extends State<AudioWidget> {
  AudioPlayer? _player;
  ModalRoute<dynamic>? _route;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _pauseIfHidden();
  }

  @override
  void didUpdateWidget(covariant AudioWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioContent.url != widget.audioContent.url) {
      _load();
    }
  }

  void _load() {
    _release();
    final url = widget.audioContent.url;
    if (url.trim().isEmpty || Uri.tryParse(url) == null) {
      return;
    }
    final player = AudioPlayer();
    _player = player;
    _isLoading = true;
    _subscriptions.add(
      player.errorStream.listen(
        (error) => _fail(player, error, StackTrace.current),
      ),
    );
    unawaited(_initialize(player, url));
  }

  Future<void> _initialize(AudioPlayer player, String url) async {
    try {
      await player.setUrl(url);
      if (!mounted || player != _player) {
        return;
      }

      void refresh(Object? _) {
        if (mounted && player == _player) {
          setState(() {});
        }
      }

      _subscriptions
        ..add(
          player.playerStateStream.listen((state) {
            _pauseIfHidden();
            refresh(state);
          }),
        )
        ..add(player.durationStream.listen(refresh))
        ..add(player.positionStream.listen(refresh));
      setState(() => _isLoading = false);
      if (widget.audioContent.autoPlay && _route?.isCurrent != false) {
        await player.play();
      }
    } catch (error, stackTrace) {
      _fail(player, error, stackTrace);
    }
  }

  void _fail(AudioPlayer player, Object error, StackTrace stackTrace) {
    if (!mounted || player != _player) {
      return;
    }
    final loading = _isLoading;
    setState(_release);
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'survey_kit_audio',
        context: ErrorDescription(
          loading ? 'while loading audio' : 'during audio playback',
        ),
      ),
    );
  }

  void _pauseIfHidden() {
    final player = _player;
    if (player != null && player.playing && _route?.isCurrent == false) {
      unawaited(
        player.pause().catchError((Object error, StackTrace stackTrace) {
          _fail(player, error, stackTrace);
        }),
      );
    }
  }

  Future<void> _togglePlayback(AudioPlayer player) async {
    try {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
      } else if (player.playing) {
        await player.pause();
        return;
      }
      if (player == _player && _route?.isCurrent != false) {
        await player.play();
      }
    } catch (error, stackTrace) {
      _fail(player, error, stackTrace);
    }
  }

  Future<void> _seek(AudioPlayer player, double seconds) async {
    try {
      await player.seek(Duration(seconds: seconds.toInt()));
    } catch (error, stackTrace) {
      _fail(player, error, stackTrace);
    }
  }

  void _release() {
    final player = _player;
    _player = null;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(
      player?.dispose().catchError((Object error, StackTrace stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'survey_kit_audio',
            context: ErrorDescription('while disposing audio'),
          ),
        );
      }),
    );
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    final twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '$twoDigitMinutes:$twoDigitSeconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = widget.audioContent.title;
    final subtitle = widget.audioContent.subtitle;
    final externalLink = widget.audioContent.externalLink;

    return Column(
      children: [
        if (title != null) ...[
          SelectableText(title, style: theme.textTheme.titleLarge),
          smallVerticalSpacer,
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: _buildPlayer(),
        ),
        if (externalLink != null) ...[
          smallVerticalSpacer,
          LinkText(link: externalLink),
        ],
        if (subtitle != null) ...[
          smallVerticalSpacer,
          SelectableText(subtitle, style: theme.textTheme.bodyMedium),
        ],
      ],
    );
  }

  Widget _buildPlayer() {
    final labels = context
        .dependOnInheritedWidgetOfExactType<SurveyConfiguration>()
        ?.localizations;
    final player = _player;
    if (player == null) {
      return Column(
        children: [
          const Icon(Icons.music_off_outlined, size: 48),
          IconButton(
            tooltip: labels?['audioRetry'] ?? 'Retry audio',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(_load),
          ),
        ],
      );
    }

    final duration = player.duration ?? Duration.zero;
    final position = player.position;
    final maxSeconds = math.max(0.0, duration.inSeconds.toDouble());
    final positionSeconds = position.inSeconds.toDouble().clamp(
      0.0,
      maxSeconds,
    );
    final showPause =
        player.playing && player.processingState != ProcessingState.completed;

    return Column(
      children: [
        SizedBox(
          height: 64,
          child: Center(
            child: _isLoading
                ? CircularProgressIndicator.adaptive(
                    semanticsLabel: labels?['audioLoading'] ?? 'Loading audio',
                  )
                : IconButton(
                    tooltip: showPause
                        ? (labels?['audioPause'] ?? 'Pause audio')
                        : (labels?['audioPlay'] ?? 'Play audio'),
                    iconSize: 48,
                    icon: Icon(
                      showPause
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_filled,
                    ),
                    onPressed: () => _togglePlayback(player),
                  ),
          ),
        ),
        Slider(
          value: positionSeconds,
          max: maxSeconds,
          onChanged: !_isLoading && maxSeconds > 0
              ? (value) => _seek(player, value)
              : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDuration(position)),
              Text(_formatDuration(duration)),
            ],
          ),
        ),
      ],
    );
  }
}
