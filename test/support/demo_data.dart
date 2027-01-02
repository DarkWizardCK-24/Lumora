import 'package:lumora/ui/ui.dart';

/// The fixed moment used by tests and screenshots: a Thursday morning.
final demoNow = DateTime(2027, 1, 14, 10, 20);

/// Fills [store] with a few weeks of believable learning.
Future<void> addDemoData(LearningStore store) async {
  final today = dateOnly(demoNow);
  await store.updateSettings((s) {
    s
      ..dailyGoalMinutes = 120
      ..appearance = AppearanceMode.light
      ..mail.on = true
      ..mail.host = MailProvider.gmail.host
      ..mail.address = 'asha@example.com'
      ..mail.password = 'demo'
      ..mail.sendTo = 'asha@example.com'
      ..remindersShown.addAll({'0': today.dayKey, '1': today.dayKey});
  });

  List<CheckItem> steps(int done, List<String> texts) => [
    for (final (i, t) in texts.indexed) CheckItem(text: t, done: i < done),
  ];

  final python = Target(
    id: 'python',
    title: 'Finish Python basics',
    why: 'So I can automate my reports at work',
    start: today.plusDays(-24),
    due: today.plusDays(21),
    goalHours: 30,
    checklist: steps(3, [
      'Install Python and VS Code',
      'Pick a course',
      'Join a study group',
      'Build a small project',
    ]),
  );
  final dsa = Target(
    id: 'dsa',
    title: 'Solve 60 DSA problems',
    start: today.plusDays(-30),
    due: today.plusDays(12),
    goalHours: 40,
    colorIndex: 2,
    checklist: steps(2, [
      'Arrays',
      'Strings',
      'Linked lists',
      'Trees',
      'Graphs',
    ]),
  );
  final spanish = Target(
    id: 'spanish',
    title: 'Hold a 10-minute chat in Spanish',
    start: today.plusDays(-12),
    due: today.plusDays(48),
    goalHours: 12,
    colorIndex: 3,
    checklist: steps(1, ['Learn 200 words', 'Present tense', 'Find a partner']),
  );
  await store.targets.saveAll([python, dsa, spanish]);

  var order = 0;
  Topic topic(
    String target,
    int day,
    String title, {
    String? id,
    bool done = false,
    List<CheckItem>? checklist,
  }) => Topic(
    id: id,
    targetId: target,
    title: title,
    day: today.plusDays(day),
    order: order++,
    doneAt: done ? demoNow.plusDays(day) : null,
    checklist: checklist,
  );

  await store.topics.saveAll([
    for (final (i, title) in const [
      'Variables and types',
      'Strings',
      'Lists and tuples',
      'Dictionaries',
      'If, else and loops',
      'Writing a first program',
      'List comprehensions',
      'Sorting with a key',
    ].indexed)
      topic('python', -23 + i * 3, title, done: true),
    topic(
      'python',
      0,
      'Functions and arguments',
      id: 'functions',
      checklist: steps(3, [
        'Read the chapter',
        'Try default values',
        'Use *args and **kwargs',
        'Write 2 programs of my own',
      ]),
    ),
    topic('python', 0, 'Import your own module', done: true),
    topic(
      'python',
      1,
      'Read and write CSV files',
      checklist: steps(0, ['Open a file', 'Loop over rows']),
    ),
    topic('python', 2, 'Errors: try and except'),
    topic('python', 4, 'Classes and objects'),
    topic('python', 6, 'Working with dates'),
    topic('python', 9, 'Calling a web API'),
    topic('python', 12, 'Build the report script'),
    for (final (i, title) in const [
      'Arrays',
      'Strings',
      'Hash maps',
      'Two pointers',
      'Sliding window',
      'Stacks',
    ].indexed)
      topic('dsa', -24 + i * 4, title, done: true),
    topic('dsa', -1, 'Linked lists'),
    topic('dsa', 1, 'Binary trees'),
    topic('dsa', 3, 'Heaps'),
    topic('dsa', 6, 'Graphs'),
    topic('spanish', -8, 'Greetings', done: true),
    topic('spanish', -4, 'Present tense', done: true),
    topic('spanish', 2, 'Ser and estar'),
    topic('spanish', 9, 'Ordering food'),
    topic('spanish', 16, 'Past tense'),
  ]);

  await store.dailyGoals.saveAll([
    DailyGoal(
      targetId: 'python',
      title: 'Write 20 lines of code',
      from: today.plusDays(-20),
      doneOn: {
        for (var d = -20; d <= 0; d++)
          if (d % 5 != 2) today.plusDays(d).dayKey,
      },
    ),
    DailyGoal(
      targetId: 'dsa',
      title: 'Solve 2 problems',
      from: today.plusDays(-20),
      weekdays: [1, 2, 3, 4, 5],
      doneOn: {for (var d = -20; d < 0; d += 2) today.plusDays(d).dayKey},
    ),
  ]);

  Booking booking(
    int day,
    int hour,
    int minute,
    int length,
    String title,
    String? target, [
    BookingStatus status = BookingStatus.done,
  ]) => Booking(
    title: title,
    date: today.plusDays(day),
    startMinute: hour * 60 + minute,
    duration: length,
    targetId: target,
    status: status,
    seriesId: title == 'Spanish vocabulary' ? 'vocab' : null,
  );

  const planned = BookingStatus.planned;
  await store.bookings.saveAll([
    for (var d = -30; d < 0; d++)
      if (d % 7 != 4) ...[
        booking(
          d,
          7,
          30,
          45 + (d * 17).abs() % 50,
          d.isEven ? 'Python practice' : 'DSA problems',
          d.isEven ? 'python' : 'dsa',
          d == -11 ? planned : BookingStatus.done,
        ),
        if (d % 3 == 0)
          booking(
            d,
            19,
            0,
            30,
            'Spanish vocabulary',
            'spanish',
            d == -6 || d == -18 ? planned : BookingStatus.done,
          ),
      ],
    booking(0, 7, 30, 45, 'Python: writing functions', 'python'),
    booking(0, 9, 0, 30, 'Two-pointer problems', 'dsa'),
    booking(0, 10, 0, 45, 'Python: modules and imports', 'python', planned),
    booking(0, 19, 0, 30, 'Spanish vocabulary', 'spanish', planned),
    for (var d = 1; d < 15; d++)
      if (d % 7 != 4)
        booking(
          d,
          7,
          30,
          60,
          d.isEven ? 'Python practice' : 'DSA problems',
          d.isEven ? 'python' : 'dsa',
          planned,
        ),
  ]);
  await store.studyLogs.save(
    StudyLog(
      title: 'Watched a talk on recursion',
      date: today.plusDays(-10),
      minutes: 40,
      targetId: 'dsa',
    ),
  );

  await store.tasks.saveAll([
    Task(
      title: 'Submit Python quiz 3',
      due: today,
      priority: TaskPriority.high,
      targetId: 'python',
    ),
    Task(
      title: 'Revise linked list notes',
      due: today,
      targetId: 'dsa',
      checklist: steps(1, [
        'Singly linked',
        'Doubly linked',
        'Cycle detection',
      ]),
    ),
    Task(title: 'Print the vocabulary sheet', due: today, doneAt: demoNow),
    Task(
      title: 'Book a speaking partner',
      due: today.plusDays(2),
      targetId: 'spanish',
    ),
    Task(
      title: 'Read chapter 6: modules',
      due: today.plusDays(4),
      priority: TaskPriority.low,
      targetId: 'python',
    ),
    Task(title: 'Find a good book on algorithms', priority: TaskPriority.low),
  ]);
  await store.dayChecklists.save(
    DayChecklist(
      id: today.dayKey,
      checklist: steps(2, [
        'Warm up with 5 flashcards',
        'No phone while studying',
        'Write down one thing I learned',
      ]),
    ),
  );

  Note note(
    String title,
    String body,
    List<String> tags,
    int daysAgo, {
    bool favourite = false,
    String? dayKey,
    String? topicId,
  }) => Note(
    title: title,
    body: body,
    tags: tags,
    favourite: favourite,
    dayKey: dayKey,
    topicId: topicId,
    updatedAt: demoNow.subtract(Duration(days: daysAgo)),
  );

  await store.notes.saveAll([
    note(
      'Python functions',
      'A function is a named block of code you can run again.\n\n'
          'def greet(name="friend"):\n'
          '    return f"Hello {name}"\n\n'
          'Remember\n'
          '- Default values are created once, so never use a list as default.\n'
          '- *args collects extra positional values, **kwargs extra named ones.\n'
          '- Return early to keep the code flat.\n\n'
          'Next: write a module and import it from another file.',
      ['python', 'basics'],
      0,
      favourite: true,
      topicId: 'functions',
    ),
    note(
      'Two pointers',
      'Use when the array is sorted. Move the left pointer up when the sum is '
          'too small and the right pointer down when it is too big.',
      ['dsa'],
      1,
    ),
    note(
      'Ser and estar',
      'Ser for what something is, estar for how it is or where it is.',
      ['spanish', 'grammar'],
      3,
      favourite: true,
    ),
    note(
      Fmt.longDay(today.plusDays(-1)),
      'Slow start, but the last problem clicked after I drew it on paper.',
      [],
      1,
      dayKey: today.plusDays(-1).dayKey,
    ),
  ]);

  await store.attachments.saveAll([
    Attachment(
      ownerId: 'python',
      kind: AttachmentKind.code,
      name: 'word_count.py',
      language: 'Python',
      code: 'def word_count(text):\n    return len(text.split())\n',
    ),
    Attachment(
      ownerId: 'python',
      kind: AttachmentKind.file,
      name: 'Python cheat sheet.pdf',
      size: 842000,
    ),
    Attachment(
      ownerId: 'functions',
      kind: AttachmentKind.code,
      name: 'greet.py',
      language: 'Python',
      code:
          '# Default values and keyword arguments\n'
          'def greet(name="friend", *, polite=True):\n'
          '    word = "Hello" if polite else "Hey"\n'
          '    return f"{word}, {name}!"\n\n'
          'print(greet())\n'
          'print(greet("Asha", polite=False))\n',
    ),
    Attachment(
      ownerId: 'functions',
      kind: AttachmentKind.file,
      name: 'Notebook page 12.jpg',
      size: 1240000,
    ),
    Attachment(
      ownerId: 'functions',
      kind: AttachmentKind.file,
      name: 'Functions chapter.pdf',
      size: 684000,
    ),
  ]);

  await store.problems.saveAll([
    CodingProblem(
      title: 'Two Sum',
      platform: 'LeetCode',
      minutes: 15,
      date: today.plusDays(-1),
      nextReview: today,
      approach: 'Keep a map of value to index and look for the missing part.',
      code:
          'def two_sum(nums, target):\n'
          '    seen = {}  # value -> index\n'
          '    for i, n in enumerate(nums):\n'
          '        if target - n in seen:\n'
          '            return [seen[target - n], i]\n'
          '        seen[n] = i\n',
    ),
    CodingProblem(
      title: 'Longest Substring Without Repeats',
      platform: 'LeetCode',
      difficulty: Difficulty.medium,
      result: SolveResult.withHelp,
      minutes: 40,
      date: today.plusDays(-3),
      nextReview: today,
    ),
    CodingProblem(
      title: 'Merge Intervals',
      platform: 'LeetCode',
      difficulty: Difficulty.medium,
      minutes: 30,
      date: today.plusDays(-5),
      reviewStage: 1,
      nextReview: today.plusDays(2),
    ),
    CodingProblem(
      title: 'Trapping Rain Water',
      platform: 'HackerRank',
      difficulty: Difficulty.hard,
      result: SolveResult.unsolved,
      minutes: 60,
      date: today.plusDays(-8),
      nextReview: today.plusDays(1),
    ),
  ]);

  await store.decks.saveAll([
    Deck(id: 'd1', name: 'Python keywords'),
    Deck(id: 'd2', name: 'Spanish: food', colorIndex: 3),
    Deck(id: 'd3', name: 'Big-O of everything', colorIndex: 2),
  ]);
  await store.cards.saveAll([
    for (final (i, (front, back)) in const [
      ('What does yield do?', 'Turns a function into a generator.'),
      ('When does finally run?', 'Always, with or without an error.'),
      ('What is a lambda?', 'A small function without a name.'),
    ].indexed)
      Flashcard(
        deckId: 'd1',
        front: front,
        back: back,
        due: today.plusDays(i == 2 ? 4 : 0),
        repetitions: i,
        interval: i * 3,
      ),
    for (final (front, back) in const [
      ('la manzana', 'the apple'),
      ('el pan', 'the bread'),
      ('la leche', 'the milk'),
    ])
      Flashcard(deckId: 'd2', front: front, back: back, due: today),
    Flashcard(
      deckId: 'd3',
      front: 'Binary search',
      back: 'O(log n)',
      due: today.plusDays(6),
    ),
  ]);

  await store.reviews.save(
    WeeklyReview(
      id: today.startOfWeek.dayKey,
      wins: 'Studied every day before work.',
      improve: 'Move Spanish to the morning, evenings are too busy.',
    ),
  );
}
