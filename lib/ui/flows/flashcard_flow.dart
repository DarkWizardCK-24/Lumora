import '../ui.dart';

Future<void> showDeckForm(BuildContext context, {Deck? deck}) => showPanel(
  context,
  title: deck == null ? 'New deck' : 'Edit deck',
  child: _DeckForm(deck),
);

class _DeckForm extends StatefulWidget {
  const _DeckForm(this.deck);

  final Deck? deck;

  @override
  State<_DeckForm> createState() => _DeckFormState();
}

class _DeckFormState extends State<_DeckForm> {
  late final _name = TextEditingController(text: widget.deck?.name);
  late int _color =
      widget.deck?.colorIndex ??
      context.read<LearningStore>().decks.length % labelColors.length;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name the deck');
      return;
    }
    final nav = context.read<NavProvider>();
    final deck = widget.deck ?? Deck(name: name);
    context.read<LearningStore>().decks.save(
      deck
        ..name = name
        ..colorIndex = _color,
    );
    Navigator.pop(context);
    if (widget.deck == null) nav.open(AppSection.flashcards, deck.id);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Name',
        child: TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Python keywords',
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      Labelled(
        'Colour',
        child: ColorField(
          index: _color,
          onChanged: (i) => setState(() => _color = i),
        ),
      ),
      SubmitButton(
        label: widget.deck == null ? 'Create deck' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );
}

/// Adds cards to [deck] one after another, or edits [card].
Future<void> showCardForm(BuildContext context, Deck deck, {Flashcard? card}) =>
    showPanel(
      context,
      title: card == null ? 'Add cards' : 'Edit card',
      child: _CardForm(deck, card),
    );

class _CardForm extends StatefulWidget {
  const _CardForm(this.deck, this.card);

  final Deck deck;
  final Flashcard? card;

  @override
  State<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<_CardForm> {
  late final _front = TextEditingController(text: widget.card?.front);
  late final _back = TextEditingController(text: widget.card?.back);
  final _frontFocus = FocusNode();
  int _added = 0;
  String? _error;

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    _frontFocus.dispose();
    super.dispose();
  }

  void _submit() {
    final front = _front.text.trim(), back = _back.text.trim();
    if (front.isEmpty || back.isEmpty) {
      setState(() => _error = 'Fill in both sides');
      return;
    }
    final card =
        widget.card ??
        Flashcard(
          deckId: widget.deck.id,
          front: front,
          back: back,
          due: Clock.today(),
        );
    context.read<LearningStore>().cards.save(
      card
        ..front = front
        ..back = back,
    );
    if (widget.card != null) return Navigator.pop(context);
    _front.clear();
    _back.clear();
    _frontFocus.requestFocus();
    setState(() {
      _added++;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Front',
        child: TextField(
          controller: _front,
          focusNode: _frontFocus,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Question'),
        ),
      ),
      Labelled(
        'Back',
        child: TextField(
          controller: _back,
          minLines: 2,
          maxLines: 6,
          decoration: InputDecoration(hintText: 'Answer', errorText: _error),
        ),
      ),
      if (_added > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Pill(
            '$_added added',
            color: context.colors.success,
            icon: Icons.check_rounded,
          ),
        ),
      SubmitButton(
        label: widget.card == null ? 'Add and write another' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );
}
