typedef Json = Map<String, dynamic>;

/// Anything that is stored as one encrypted record.
abstract class Entity {
  String get id;

  Json toJson();
}

DateTime? dateOrNull(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((v) => v.name == name, orElse: () => fallback);
