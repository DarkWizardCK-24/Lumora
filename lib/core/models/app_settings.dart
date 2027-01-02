import 'entity.dart';
import 'mail_settings.dart';

enum AppearanceMode { system, light, dark }

/// The accent a learner picks for the whole app.
enum AccentTheme {
  indigo('Indigo'),
  green('Green'),
  purple('Purple'),
  amber('Amber');

  const AccentTheme(this.label);
  final String label;
}

/// Settings of one account. There is a single record per account.
class AppSettings implements Entity {
  AppSettings({
    this.appearance = AppearanceMode.light,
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
    // The first design followed the system unless told otherwise.
    appearance: j['design'] == null && j['appearance'] != 'dark'
        ? AppearanceMode.light
        : enumByName(
            AppearanceMode.values,
            j['appearance'],
            AppearanceMode.light,
          ),
    // Amber was the default of the second design, not a choice.
    accent: j['design'] != _design && j['accent'] == 'amber'
        ? AccentTheme.indigo
        : enumByName(AccentTheme.values, j['accent'], AccentTheme.indigo),
    dailyGoalMinutes: j['dailyGoalMinutes'] ?? 60,
    remindersOn: j['remindersOn'] ?? true,
    reminderTimes: (j['reminderTimes'] as List?)?.cast<int>().toList(),
    mail: j['mail'] == null ? null : MailSettings.fromJson(j['mail']),
    remindersShown: Map<String, String>.from(j['remindersShown'] ?? {}),
  );

  /// Version of the design. Settings saved before it start with its colours.
  static const _design = 3;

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
    'design': _design,
    'appearance': appearance.name,
    'accent': accent.name,
    'dailyGoalMinutes': dailyGoalMinutes,
    'remindersOn': remindersOn,
    'reminderTimes': reminderTimes,
    'mail': mail.toJson(),
    'remindersShown': remindersShown,
  };
}
