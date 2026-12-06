import 'package:flutter_test/flutter_test.dart';
import 'package:tarataram/features/cooking/countdown.dart';
import 'package:tarataram/features/cooking/reminders.dart';

void main() {
  test('extracts up to four unique instructions verbatim in source order', () {
    const note =
        'Everyone loved it. Use one less whistle next time.\n'
        '• Add 1.5 tsp lemon juice.\n'
        'Use one less whistle next time!\n'
        'నీళ్లు తగ్గించాలి.\n'
        'Try soaking the rice.\n'
        'Toast the cumin.\n'
        'Add a curry leaf.';
    const expected = [
      'Use one less whistle next time.',
      'Add 1.5 tsp lemon juice.',
      'నీళ్లు తగ్గించాలి.',
      'Try soaking the rice.',
    ];
    expect(extractReminders(note), expected);
    expect(extractReminders(note), expected);
  });

  test('discerns adjustments from descriptions and reactions', () {
    expect(
      extractReminders('Loved it! Everyone should try it next time.'),
      isEmpty,
    );
    expect(extractReminders('  '), isEmpty);
    expect(
      extractReminders(
        "Do not overmix. This needs less salt. We should stir sooner.",
      ),
      ['Do not overmix.', 'This needs less salt.', 'We should stir sooner.'],
    );
  });

  test('countdown pauses, resumes, finishes and starts fresh', () {
    final start = DateTime(2026, 12, 6, 17);
    final countdown = CookCountdown(10);
    countdown.start(start);
    final pause = start.add(const Duration(milliseconds: 3400));
    expect(countdown.secondsAt(pause), 7);
    countdown.pause(pause);
    final resume = pause.add(const Duration(minutes: 1));
    expect(countdown.secondsAt(resume), 7);
    countdown.start(resume);
    final done = resume.add(const Duration(milliseconds: 6600));
    expect(countdown.completeIfElapsed(done), isTrue);
    expect(countdown.completeIfElapsed(done), isFalse);
    expect(countdown.secondsAt(done), 0);
    countdown.start(done);
    expect(countdown.secondsAt(done), 10);
    countdown.reset();
    expect(countdown.isRunning, isFalse);
    expect(countdown.secondsAt(done), 10);
  });
}
