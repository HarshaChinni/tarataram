// Extracts the cook's own wording. A rating or a comment without a useful
// instruction does not produce a reminder.
List<String> extractReminders(String note) {
  final reminders = <String>[];
  final seen = <String>{};
  for (final fragment in note.split(_sentenceBreak)) {
    final text = fragment.trim().replaceFirst(_bullet, '').trim();
    if (text.isEmpty || !_isActionable(text)) continue;
    final key = text.toLowerCase().replaceFirst(_ending, '').trim();
    if (!seen.add(key)) continue;
    reminders.add(text);
    if (reminders.length == 4) break;
  }
  return reminders;
}

bool _isActionable(String text) {
  return _instruction.hasMatch(text) ||
      _adjustment.hasMatch(text) ||
      _standalone.hasMatch(text) ||
      _experiment.hasMatch(text) ||
      (_future.hasMatch(text) && _cookingVerb.hasMatch(text)) ||
      _teluguInstruction.hasMatch(text);
}

final _sentenceBreak = RegExp(r'[\r\n]+|;\s*|(?<=[.!?।])\s+');
final _bullet = RegExp(r'^(?:[-*•]+|\d+[.)])\s+');
final _ending = RegExp(r'[.!?।]+$');
const _verbs =
    r'add|adjust|avoid|bake|blend|boil|chill|chop|cool|cook|cover|crush|'
    r'cut|decrease|dilute|discard|double|drain|dry|ferment|finish|'
    r'flip|fry|garnish|grind|halve|heat|increase|keep|knead|leave|let|lower|'
    r'marinate|mash|measure|mix|omit|peel|pour|preheat|press|raise|'
    r'reduce|remove|replace|rest|rinse|roast|sauté|saute|season|'
    r'serve|simmer|skip|slice|soak|steam|stir|strain|substitute|'
    r'swap|temper|toast|turn|uncover|use|wait|warm|wash|whisk';

final _instruction = RegExp(
  r"^(?:(?:please|maybe|try|always|never|don't|do not|"
  r"remember to|make sure to|next time)\b[,:]?\s+)*"
  '(?:$_verbs)'
  r'\s+\S',
  caseSensitive: false,
);

final _adjustment = RegExp(
  r'^(?:(?:a little|slightly|much)\s+)?(?:more|less|fewer|extra)\s+\w'
  r'|\bneeds?\s+(?:a little\s+)?(?:more|less|fewer|extra)\s+\w',
  caseSensitive: false,
);

final _standalone = RegExp(
  r"^(?:(?:never|do not|don['’]t)\s+)?"
  r"(?:overmix|overcook|undercook|stir|whisk|simmer|strain|rinse)\s*[.!?।]*$",
  caseSensitive: false,
);
final _experiment = RegExp(
  r'^(?:maybe\s+)?try\s+(?:adding|baking|boiling|cooking|cutting|'
  r'frying|grinding|mixing|reducing|roasting|simmering|soaking|'
  r'steaming|stirring|using)\s+\S',
  caseSensitive: false,
);

final _future = RegExp(
  r'\b(?:next time|next batch|should|remember to|will try)\b',
  caseSensitive: false,
);
final _cookingVerb = RegExp('\\b(?:$_verbs)\\b', caseSensitive: false);
final _teluguInstruction = RegExp(
  r'వేయండి|వేయాలి|వేసుకోండి|వేసుకోవాలి|తగ్గించండి|తగ్గించాలి|పెంచండి|'
  r'పెంచాలి|ఉడికించండి|ఉడికించాలి|వండండి|వండాలి|కలపండి|కలపాలి|'
  r'నానబెట్టండి|నానబెట్టాలి|వాడండి|వాడాలి|వేయవద్దు|వేయకండి|మానేయండి',
);
