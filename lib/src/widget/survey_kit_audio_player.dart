import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';

class SurveyKitAudioPlayer extends StatefulWidget {
  final String audioUrl;

  const SurveyKitAudioPlayer({super.key, required this.audioUrl});

  @override
  _SurveyKitAudioPlayerState createState() => _SurveyKitAudioPlayerState();
}

class _SurveyKitAudioPlayerState extends State<SurveyKitAudioPlayer>
    with WidgetsBindingObserver {
  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerException>? _errors;
  Stream<PositionData>? _positions;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didUpdateWidget(SurveyKitAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.audioUrl != oldWidget.audioUrl) {
      _load();
    }
  }

  void _load() {
    _release();
    if (widget.audioUrl.trim().isEmpty ||
        Uri.tryParse(widget.audioUrl) == null) {
      return;
    }
    final player = AudioPlayer();
    _audioPlayer = player;
    _errors = player.errorStream.listen((_) => _fail(player));
    unawaited(_initialize(player));
  }

  Future<void> _initialize(AudioPlayer player) async {
    try {
      await player.setUrl(widget.audioUrl);
      if (!mounted || player != _audioPlayer) {
        return;
      }
      setState(() {
        _positions =
            Rx.combineLatest3<Duration, Duration, Duration?, PositionData>(
              player.positionStream,
              player.bufferedPositionStream,
              player.durationStream,
              (position, buffered, duration) =>
                  PositionData(position, buffered, duration ?? Duration.zero),
            );
      });
    } catch (_) {
      _fail(player);
    }
  }

  void _fail(AudioPlayer player) {
    if (mounted && player == _audioPlayer) {
      setState(_release);
    }
  }

  void _release() {
    final player = _audioPlayer;
    _audioPlayer = null;
    _positions = null;
    unawaited(_errors?.cancel());
    _errors = null;
    unawaited(
      player?.dispose().catchError((Object error) {
        debugPrint('Could not release audio player (${error.runtimeType}).');
      }),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release();
    super.dispose();
  }

  void _perform(AudioPlayer player, Future<void> action) {
    unawaited(action.catchError((Object _) => _fail(player)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final player = _audioPlayer;
    if (state == AppLifecycleState.paused && player != null && player.playing) {
      _perform(player, player.stop());
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = SurveyConfiguration.maybeOf(context)?.localizations;
    final player = _audioPlayer;
    if (player == null) {
      return Center(
        heightFactor: 1,
        child: TextButton.icon(
          onPressed: () => setState(_load),
          icon: const Icon(Icons.refresh),
          label: Text(labels?['audioRetry'] ?? 'Could not load audio. Retry'),
        ),
      );
    }
    final positions = _positions;
    if (positions == null) {
      return SizedBox(
        height: 74,
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: labels?['audioLoading'] ?? 'Loading audio',
          ),
        ),
      );
    }
    return Container(
      height: 74,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .1),
      ),
      child: Row(
        children: [
          StreamBuilder<PlayerState>(
            stream: player.playerStateStream,
            initialData: player.playerState,
            builder: (context, snapshot) {
              final state = snapshot.requireData;
              if (state.processingState == ProcessingState.loading ||
                  state.processingState == ProcessingState.buffering) {
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: CircularProgressIndicator(
                    semanticsLabel: labels?['audioLoading'] ?? 'Loading audio',
                  ),
                );
              }
              if (!state.playing) {
                return AudioActionButton(
                  icon: Icons.play_arrow,
                  tooltip: labels?['audioPlay'] ?? 'Play audio',
                  onPressed: () => _perform(player, player.play()),
                );
              }
              if (state.processingState == ProcessingState.completed) {
                return AudioActionButton(
                  icon: Icons.replay,
                  tooltip: labels?['audioReplay'] ?? 'Replay audio',
                  onPressed: () => _perform(player, player.seek(Duration.zero)),
                );
              }
              return AudioActionButton(
                icon: Icons.pause,
                tooltip: labels?['audioPause'] ?? 'Pause audio',
                onPressed: () => _perform(player, player.pause()),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<PositionData>(
              stream: positions,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final duration = data?.duration ?? Duration.zero;
                final position = data?.position ?? Duration.zero;
                final remaining = duration - position;
                return Row(
                  children: [
                    Expanded(
                      child: SeekBar(
                        duration: duration,
                        position: position,
                        bufferedPosition:
                            data?.bufferedPosition ?? Duration.zero,
                        onChangeEnd: (value) =>
                            _perform(player, player.seek(value)),
                      ),
                    ),
                    Text(
                      (remaining.isNegative ? Duration.zero : remaining).text,
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }
}

class PositionData {
  final Duration position;
  final Duration bufferedPosition;
  final Duration duration;

  PositionData(this.position, this.bufferedPosition, this.duration);
}

class AudioActionButton extends StatelessWidget {
  const AudioActionButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
  });

  final VoidCallback onPressed;

  final IconData icon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      iconSize: 38.0,
      onPressed: onPressed,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
    );
  }
}

class SeekBar extends StatefulWidget {
  final Duration duration;
  final Duration position;
  final Duration bufferedPosition;
  final ValueChanged<Duration>? onChanged;
  final ValueChanged<Duration>? onChangeEnd;

  const SeekBar({
    Key? key,
    required this.duration,
    required this.position,
    required this.bufferedPosition,
    this.onChanged,
    this.onChangeEnd,
  }) : super(key: key);

  @override
  SeekBarState createState() => SeekBarState();
}

class SeekBarState extends State<SeekBar> {
  double? _dragValue;
  late SliderThemeData _sliderThemeData;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _sliderThemeData = SliderTheme.of(context).copyWith(trackHeight: 2.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        SliderTheme(
          data: _sliderThemeData.copyWith(
            thumbShape: HiddenThumbComponentShape(),
            activeTrackColor:
                _sliderThemeData.activeTrackColor ??
                theme.primaryColor.withValues(alpha: 1),
            inactiveTrackColor:
                _sliderThemeData.inactiveTrackColor ?? Colors.grey.shade300,
          ),
          child: ExcludeSemantics(
            child: Slider(
              min: 0.0,
              max: widget.duration.inMilliseconds.toDouble(),
              value: min(
                widget.bufferedPosition.inMilliseconds.toDouble(),
                widget.duration.inMilliseconds.toDouble(),
              ),
              onChanged: (value) {
                setState(() {
                  _dragValue = value;
                });
                if (widget.onChanged != null) {
                  widget.onChanged!(Duration(milliseconds: value.round()));
                }
              },
              onChangeEnd: (value) {
                if (widget.onChangeEnd != null) {
                  widget.onChangeEnd!(Duration(milliseconds: value.round()));
                }
                _dragValue = null;
              },
            ),
          ),
        ),
        SliderTheme(
          data: _sliderThemeData.copyWith(
            inactiveTrackColor: Colors.transparent,
          ),
          child: Slider(
            min: 0.0,
            max: widget.duration.inMilliseconds.toDouble(),
            value: min(
              _dragValue ?? widget.position.inMilliseconds.toDouble(),
              widget.duration.inMilliseconds.toDouble(),
            ),
            onChanged: (value) {
              setState(() {
                _dragValue = value;
              });
              if (widget.onChanged != null) {
                widget.onChanged!(Duration(milliseconds: value.round()));
              }
            },
            onChangeEnd: (value) {
              if (widget.onChangeEnd != null) {
                widget.onChangeEnd!(Duration(milliseconds: value.round()));
              }
              _dragValue = null;
            },
          ),
        ),
      ],
    );
  }
}

class HiddenThumbComponentShape extends SliderComponentShape {
  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.zero;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {}
}

extension on Duration {
  String get text => toString().split('.').first;
}
