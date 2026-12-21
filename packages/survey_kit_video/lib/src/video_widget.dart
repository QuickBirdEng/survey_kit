import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:survey_kit/survey_kit.dart';
import 'package:survey_kit_video/src/survey_kit_video_player.dart';
import 'package:survey_kit_video/src/video_content.dart';
import 'package:survey_kit_video/src/web_video_player.dart';

class VideoWidget extends StatelessWidget {
  const VideoWidget({super.key, required this.videoContent});

  final VideoContent videoContent;

  double? _dimension(double? value) =>
      value != null && value.isFinite && value > 0 ? value : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxHeight = _dimension(videoContent.height) ?? 550.0;
    final widget = kIsWeb
        ? WebVideoPlayer(
            videoContent.url,
            autoplay: videoContent.autoPlay,
            loop: videoContent.loop,
          )
        : SurveyKitVideoPlayer(
            videoUrl: videoContent.url,
            autoPlay: videoContent.autoPlay,
            loop: videoContent.loop,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (videoContent.title != null) ...[
          SelectableText(
            videoContent.title!,
            style: theme.textTheme.titleLarge,
          ),
          smallVerticalSpacer,
        ],
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: maxHeight.clamp(0, 100),
            maxHeight: maxHeight,
            maxWidth: _dimension(videoContent.width) ?? double.infinity,
          ),
          child: widget,
        ),
        if (videoContent.externalLink != null) ...[
          smallVerticalSpacer,
          LinkText(link: videoContent.externalLink!),
        ],
        if (videoContent.subtitle != null) ...[
          smallVerticalSpacer,
          SelectableText(
            videoContent.subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
          ),
        ],
      ],
    );
  }
}
