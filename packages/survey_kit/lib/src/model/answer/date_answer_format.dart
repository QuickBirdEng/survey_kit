import 'package:json_annotation/json_annotation.dart';
import 'package:survey_kit/src/model/answer/answer_format.dart';

part 'date_answer_format.g.dart';

/// Answer format that presents a date picker.
/// The JSON type identifier is `'date'`.
@JsonSerializable()
class DateAnswerFormat extends AnswerFormat {
  static const String type = 'date';

  /// Default date which will be preselected on datepicker opening
  final DateTime? defaultDate;

  /// Lowest date which can be selected via the datepicker
  final DateTime? minDate;

  /// Highest date which can be selected via the datepicker
  final DateTime? maxDate;

  DateAnswerFormat({
    this.defaultDate,
    this.minDate,
    this.maxDate,
    super.question,
    @Deprecated(
      'Built-in formats set their own type; pass it only to keep a custom type string.',
    )
    String? answerType,
  }) : assert(
         minDate == null || maxDate == null || !minDate.isAfter(maxDate),
         'minDate must be on or before maxDate',
       ),
       assert(
         defaultDate == null ||
             minDate == null ||
             defaultDate.isAtSameMomentAs(minDate) ||
             defaultDate.isAfter(minDate),
         'defaultDate must be after minDate',
       ),
       assert(
         defaultDate == null ||
             maxDate == null ||
             defaultDate.isAtSameMomentAs(maxDate) ||
             defaultDate.isBefore(maxDate),
         'defaultDate must be before maxDate',
       ),
       super(answerType: answerType ?? DateAnswerFormat.type);

  factory DateAnswerFormat.fromJson(Map<String, dynamic> json) =>
      _$DateAnswerFormatFromJson(json);
  @override
  Map<String, dynamic> toJson() => _$DateAnswerFormatToJson(this);
}
