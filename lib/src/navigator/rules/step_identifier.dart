String stepIdentifierFromJson(Object? value) => switch (value) {
  String() => value,
  {'id': final String id} => id,
  _ => throw const FormatException(
    'Expected a step ID or an object with a string id',
  ),
};
