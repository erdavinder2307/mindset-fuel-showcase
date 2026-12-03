import 'package:daily_pick_sample/daily_pick.dart';
import 'package:test/test.dart';

void main() {
  // Fixed wall-clock offsets, so no test depends on the machine's time zone.
  const utc = Duration.zero;
  const plus530 = Duration(hours: 5, minutes: 30);
  const minus8 = Duration(hours: -8);

  // Tests move time by building instants, never by waiting.
  final day0 = DateTime.utc(2026, 3, 1);

  DailyPicker<int> numbers(int n, {int seed = 0}) =>
      DailyPicker<int>(List<int>.generate(n, (i) => i), seed: seed);

  /// A day number near 2026 at which a cycle of [n] days begins. Cycle k covers
  /// the days from k * n up to (k + 1) * n - 1.
  int cycleStart(int n) => (20000 ~/ n) * n;

  /// The index picked on each of [days] consecutive days from [first].
  List<int> sequence(DailyPicker<Object?> picker, int first, int days) => [
    for (var d = 0; d < days; d++)
      picker.indexFor(
        startOfCalendarDay(first + d, utcOffset: utc),
        utcOffset: utc,
      ),
  ];

  group('calendarDay', () {
    test('1970-01-01 UTC is day 0', () {
      expect(calendarDay(DateTime.utc(1970), utcOffset: utc), 0);
      expect(calendarDay(DateTime.utc(1970, 1, 2), utcOffset: utc), 1);
    });

    test('the last millisecond of a day is still that day', () {
      final lastMs = DateTime.utc(2026, 3, 1, 23, 59, 59, 999);
      expect(
        calendarDay(lastMs, utcOffset: utc),
        calendarDay(day0, utcOffset: utc),
      );
      expect(
        calendarDay(
          lastMs.add(const Duration(milliseconds: 1)),
          utcOffset: utc,
        ),
        calendarDay(day0, utcOffset: utc) + 1,
      );
    });

    test('a positive offset moves the boundary earlier in UTC', () {
      // 18:30 UTC is midnight at +05:30.
      final before = DateTime.utc(2026, 3, 1, 18, 29, 59);
      final after = DateTime.utc(2026, 3, 1, 18, 30);
      expect(
        calendarDay(before, utcOffset: plus530),
        calendarDay(day0, utcOffset: utc),
      );
      expect(
        calendarDay(after, utcOffset: plus530),
        calendarDay(day0, utcOffset: utc) + 1,
      );
    });

    test('a negative offset moves the boundary later in UTC', () {
      // 08:00 UTC is midnight at -08:00.
      final before = DateTime.utc(2026, 3, 1, 7, 59, 59);
      final after = DateTime.utc(2026, 3, 1, 8);
      expect(
        calendarDay(before, utcOffset: minus8),
        calendarDay(day0, utcOffset: utc) - 1,
      );
      expect(
        calendarDay(after, utcOffset: minus8),
        calendarDay(day0, utcOffset: utc),
      );
    });

    test('days before 1970 are negative', () {
      expect(calendarDay(DateTime.utc(1969, 12, 31), utcOffset: utc), -1);
      expect(
        calendarDay(DateTime.utc(1969, 12, 31, 23, 59), utcOffset: utc),
        -1,
      );
    });

    test('counts consecutively across a leap day and a year end', () {
      int day(int y, int m, int d) =>
          calendarDay(DateTime.utc(y, m, d), utcOffset: utc);
      expect(day(2028, 3, 1) - day(2028, 2, 29), 1);
      expect(day(2028, 2, 29) - day(2028, 2, 28), 1);
      expect(day(2027, 3, 1) - day(2027, 2, 28), 1);
      expect(day(2027, 1, 1) - day(2026, 12, 31), 1);
    });

    test('gives the same answer for a UTC and a local copy of an instant', () {
      final instant = DateTime.utc(2026, 7, 4, 12, 34, 56);
      expect(
        calendarDay(instant, utcOffset: plus530),
        calendarDay(instant.toLocal(), utcOffset: plus530),
      );
    });

    test('without an offset it is the device local calendar day', () {
      final instant = DateTime.utc(2026, 7, 4, 12, 34, 56);
      final localOffset = instant.toLocal().timeZoneOffset;
      expect(
        calendarDay(instant),
        calendarDay(instant, utcOffset: localOffset),
      );
    });
  });

  group('startOfCalendarDay', () {
    test('round trips with calendarDay for several offsets', () {
      for (final offset in [utc, plus530, minus8]) {
        for (final day in [-400, -1, 0, 1, 20512, 20513]) {
          final start = startOfCalendarDay(day, utcOffset: offset);
          expect(calendarDay(start, utcOffset: offset), day);
          expect(
            calendarDay(
              start.subtract(const Duration(microseconds: 1)),
              utcOffset: offset,
            ),
            day - 1,
          );
        }
      }
    });

    test('with an offset it returns UTC instants 24 hours apart', () {
      final a = startOfCalendarDay(20513, utcOffset: plus530);
      final b = startOfCalendarDay(20514, utcOffset: plus530);
      expect(a.isUtc, isTrue);
      expect(b.difference(a), const Duration(hours: 24));
    });

    test(
      'with an offset, midnight on the wall clock is the right UTC time',
      () {
        final start = startOfCalendarDay(
          calendarDay(day0, utcOffset: utc),
          utcOffset: plus530,
        );
        expect(start, DateTime.utc(2026, 2, 28, 18, 30));
      },
    );

    test('without an offset it is a local date at the start of the day', () {
      final day = calendarDay(DateTime.utc(2026, 7, 4, 12));
      final start = startOfCalendarDay(day);
      expect(start.isUtc, isFalse);
      expect(calendarDay(start), day);
    });
  });

  group('construction', () {
    test('rejects an empty list', () {
      expect(() => DailyPicker<int>(const []), throwsArgumentError);
    });

    test('copies the input, so later edits do not change the picks', () {
      final source = ['a', 'b', 'c', 'd'];
      final picker = DailyPicker<String>(source);
      final before = [
        for (var d = 0; d < 20; d++)
          picker.itemFor(startOfCalendarDay(d, utcOffset: utc), utcOffset: utc),
      ];
      source
        ..clear()
        ..add('z');
      final after = [
        for (var d = 0; d < 20; d++)
          picker.itemFor(startOfCalendarDay(d, utcOffset: utc), utcOffset: utc),
      ];
      expect(after, before);
      expect(picker.length, 4);
    });

    test('exposes an unmodifiable list', () {
      final picker = DailyPicker<int>([1, 2, 3]);
      expect(() => picker.items.add(4), throwsUnsupportedError);
    });

    test('accepts any iterable and any item type', () {
      final fromSet = DailyPicker<String>({'x', 'y', 'z'});
      expect(fromSet.length, 3);
      final fromRecords = DailyPicker<(int, String)>([(1, 'a'), (2, 'b')]);
      expect(fromRecords.itemFor(day0, utcOffset: utc).$1, isIn([1, 2]));
    });

    test('a single item is always picked', () {
      final picker = DailyPicker<String>(['only']);
      for (var d = -3; d < 40; d++) {
        expect(
          picker.itemFor(startOfCalendarDay(d, utcOffset: utc), utcOffset: utc),
          'only',
        );
      }
    });
  });

  group('stability', () {
    test('the pick is the same at every hour of a day', () {
      final picker = numbers(30, seed: 7);
      // Local day D at +05:30 begins at 18:30 UTC the evening before.
      final start = startOfCalendarDay(20513, utcOffset: plus530);
      final expected = picker.indexFor(start, utcOffset: plus530);
      for (var minute = 0; minute < 24 * 60; minute += 7) {
        final moment = start.add(Duration(minutes: minute));
        expect(picker.indexFor(moment, utcOffset: plus530), expected);
      }
    });

    test('two pickers with the same list and seed agree', () {
      final a = numbers(25, seed: 99);
      final b = numbers(25, seed: 99);
      expect(sequence(a, 19000, 300), sequence(b, 19000, 300));
    });

    test('jumping ahead gives what stepping day by day gives', () {
      // A phone suspended for many days has no ticks to catch up on: the
      // answer depends only on the timestamp.
      final picker = numbers(11, seed: 3);
      final stepped = sequence(picker, 20000, 500);
      for (final offset in [0, 1, 3, 77, 250, 499]) {
        final jumped = picker.indexFor(
          startOfCalendarDay(20000 + offset, utcOffset: utc),
          utcOffset: utc,
        );
        expect(jumped, stepped[offset]);
      }
    });

    test('a clock moved backwards gives the earlier day again', () {
      final picker = numbers(9, seed: 5);
      final earlier = DateTime.utc(2026, 3, 1, 10);
      final later = DateTime.utc(2026, 3, 4, 10);
      final first = picker.indexFor(earlier, utcOffset: utc);
      picker.indexFor(later, utcOffset: utc);
      expect(picker.indexFor(earlier, utcOffset: utc), first);
    });
  });

  group('rotation', () {
    test('every item appears exactly once per cycle, in every cycle', () {
      const n = 7;
      final picker = numbers(n, seed: 1);
      for (var cycle = 0; cycle < 30; cycle++) {
        final days = sequence(picker, cycleStart(n) + cycle * n, n);
        expect(days.toSet().length, n, reason: 'cycle $cycle: $days');
      }
    });

    test('never the same item on two consecutive days', () {
      for (final n in [2, 3, 4, 5, 10, 31]) {
        for (final seed in [0, 1, 42]) {
          final picker = numbers(n, seed: seed);
          final days = sequence(picker, 19000, n * 200);
          for (var i = 1; i < days.length; i++) {
            expect(
              days[i],
              isNot(days[i - 1]),
              reason: 'n=$n seed=$seed day index $i',
            );
          }
        }
      }
    });

    test('two items simply alternate', () {
      final picker = numbers(2, seed: 8);
      final days = sequence(picker, 20000, 10);
      for (var i = 2; i < days.length; i++) {
        expect(days[i], days[i - 2]);
      }
      expect(days[0], isNot(days[1]));
    });

    test('the order changes from one cycle to the next', () {
      const n = 10;
      final picker = numbers(n, seed: 4);
      final orders = {
        for (var cycle = 0; cycle < 20; cycle++)
          sequence(picker, cycleStart(n) + cycle * n, n).join(','),
      };
      expect(orders.length, greaterThan(15));
    });

    test('different seeds give different orders', () {
      final orders = {
        for (var seed = 1; seed <= 5; seed++)
          sequence(numbers(12, seed: seed), cycleStart(12), 12).join(','),
      };
      expect(orders.length, greaterThan(1));
    });

    test('over many full cycles every item is shown equally often', () {
      const n = 13;
      const cycles = 40;
      final picker = numbers(n, seed: 6);
      final counts = List<int>.filled(n, 0);
      for (final index in sequence(picker, cycleStart(n), n * cycles)) {
        counts[index]++;
      }
      expect(counts, everyElement(cycles));
    });

    test('works for days before 1970', () {
      const n = 6;
      final picker = numbers(n, seed: 9);
      final days = sequence(picker, -600, n * 5);
      for (var i = 1; i < days.length; i++) {
        expect(days[i], isNot(days[i - 1]));
      }
      expect(days.sublist(0, n).toSet().length, n);
    });

    test('accepts negative and very large seeds', () {
      for (final seed in [-1, -123456789, 1 << 40, 9007199254740991]) {
        final days = sequence(numbers(8, seed: seed), 20000, 80);
        for (var i = 1; i < days.length; i++) {
          expect(days[i], isNot(days[i - 1]));
        }
      }
    });
  });

  group('pickFor, upcoming and untilNextPick', () {
    test('pickFor describes the span that contains the moment', () {
      final picker = DailyPicker<String>(['a', 'b', 'c', 'd', 'e'], seed: 2);
      final moment = DateTime.utc(2026, 3, 1, 20); // 01:30 next day at +05:30
      final pick = picker.pickFor(moment, utcOffset: plus530);
      expect(pick.day, calendarDay(moment, utcOffset: plus530));
      expect(pick.item, picker.items[pick.index]);
      expect(pick.startsAt, DateTime.utc(2026, 3, 1, 18, 30));
      expect(pick.endsAt, DateTime.utc(2026, 3, 2, 18, 30));
      expect(moment.isBefore(pick.startsAt), isFalse);
      expect(moment.isBefore(pick.endsAt), isTrue);
    });

    test('the pick changes exactly at endsAt', () {
      final picker = numbers(12, seed: 3);
      final pick = picker.pickFor(day0, utcOffset: minus8);
      final justBefore = pick.endsAt.subtract(const Duration(microseconds: 1));
      expect(picker.indexFor(justBefore, utcOffset: minus8), pick.index);
      expect(
        picker.indexFor(pick.endsAt, utcOffset: minus8),
        isNot(pick.index),
      );
    });

    test('upcoming lists consecutive days that match pickFor', () {
      final picker = numbers(9, seed: 11);
      final picks = picker.upcoming(day0, days: 14, utcOffset: plus530);
      expect(picks, hasLength(14));
      for (var i = 0; i < picks.length; i++) {
        expect(picks[i].day, picks.first.day + i);
        final again = picker.pickFor(picks[i].startsAt, utcOffset: plus530);
        expect(again.index, picks[i].index);
        if (i > 0) expect(picks[i].startsAt, picks[i - 1].endsAt);
      }
    });

    test('upcoming accepts zero days and rejects negative days', () {
      final picker = numbers(5);
      expect(picker.upcoming(day0, days: 0, utcOffset: utc), isEmpty);
      expect(() => picker.upcoming(day0, days: -1), throwsArgumentError);
    });

    test('untilNextPick counts down to the next midnight', () {
      final picker = numbers(5);
      final thirtySecondsLeft = DateTime.utc(2026, 3, 1, 18, 29, 30);
      expect(
        picker.untilNextPick(thirtySecondsLeft, utcOffset: plus530),
        const Duration(seconds: 30),
      );
      final atMidnight = DateTime.utc(2026, 3, 1, 18, 30);
      expect(
        picker.untilNextPick(atMidnight, utcOffset: plus530),
        const Duration(hours: 24),
      );
    });

    test('without an offset the span still contains the moment', () {
      final picker = numbers(5);
      final moment = DateTime.utc(2026, 7, 4, 12, 34, 56);
      final pick = picker.pickFor(moment);
      expect(pick.startsAt.isAfter(moment), isFalse);
      expect(pick.endsAt.isAfter(moment), isTrue);
      expect(picker.untilNextPick(moment), greaterThan(Duration.zero));
      expect(
        picker.untilNextPick(moment),
        lessThanOrEqualTo(const Duration(hours: 25)),
      );
    });
  });
}
