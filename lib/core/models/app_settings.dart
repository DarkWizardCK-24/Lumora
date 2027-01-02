import 'entity.dart';
import 'mail_settings.dart';

enum AppearanceMode { system, light, dark }

/// The accent a learner picks for the whole app.
enum AccentTheme {
  indigo('Indigo'),
  purple('Purple'),
  green('Green');

  const AccentTheme(this.label);
  final String label;
}

/// Settings of one account. There is a single record per account.
class AppSettings implements Entity {
  AppSettings({
    this.appearance = AppearanceMode.system,
    this.accent = AccentTheme.indigo,
    this.dailyGoalMinutes = 60,
    this.remindersOn = true,
    List<int>? reminderTimes,
    MailSettings? mail,
    Map<String, String>? remindersShown,
  }) : reminderTimes = reminderTimes ?? [8 * 60, 20 * 60],
       mail = mail ?? MailSettings(),
       remindersShown = remindersShown ?? {};

  factory AppSettings.fromJson(Json j) => AppSettings(
    appearance: enumByName(
      AppearanceMode.values,
      j['appearance'],
      AppearanceMode.system,
    ),
    accent: enumByName(AccentTheme.values, j['accent'], AccentTheme.indigo),
    dailyGoalMinutes: j['dailyGoalMinutes'] ?? 60,
    remindersOn: j['remindersOn'] ?? true,
    reminderTimes: (j['reminderTimes'] as List?)?.cast<int>().toList(),
    mail: j['mail'] == null ? null : MailSettings.fromJson(j['mail']),
    remindersShown: Map<String, String>.from(j['remindersShown'] ?? {}),
  );

  static const recordId = 'settings';

  @override
  String get id => recordId;

  AppearanceMode appearance;
  AccentTheme accent;
  int dailyGoalMinutes;
  bool remindersOn;

  /// The two daily reminder times, in minutes after midnight.
  final List<int> reminderTimes;

  final MailSettings mail;

  /// Reminder slot index to the last day key it was shown on.
  final Map<String, String> remindersShown;

  @override
  Json toJson() => {
    'appearance': appearance.name,
    'accent': accent.name,
    'dailyGoalMinutes': dailyGoalMinutes,
    'remindersOn': remindersOn,
    'reminderTimes': reminderTimes,
    'mail': mail.toJson(),
    'remindersShown': remindersShown,
  };
}
