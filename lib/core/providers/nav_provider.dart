import 'package:flutter/foundation.dart';

enum AppSection {
  today,
  calendar,
  tasks,
  targets,
  notes,
  flashcards,
  coding,
  progress,
  settings,
  more,
}

typedef _Place = ({AppSection section, String? detailId});

/// Where the learner is: a section, and optionally one item inside it.
class NavProvider extends ChangeNotifier {
  final List<_Place> _history = [(section: AppSection.today, detailId: null)];

  AppSection get section => _history.last.section;

  /// The open target, topic, note or deck.
  String? get detailId => _history.last.detailId;

  bool get canGoBack => _history.length > 1;

  /// Jumps to a section from the menu. Back then leads to Today.
  void goTo(AppSection section) {
    _history.removeRange(1, _history.length);
    if (section != AppSection.today) {
      _history.add((section: section, detailId: null));
    }
    notifyListeners();
  }

  /// Opens something on top of the current page.
  void open(AppSection section, [String? detailId]) {
    _history.add((section: section, detailId: detailId));
    notifyListeners();
  }

  /// Shows another item in place of the open one, so Back skips it.
  void swap(String detailId) {
    _history.last = (section: section, detailId: detailId);
    notifyListeners();
  }

  void back() {
    if (!canGoBack) return;
    _history.removeLast();
    notifyListeners();
  }
}
