# Daily pick (sample module)

A small, dependency-free Dart package that chooses one item per calendar day from a list.
It is a pure function of the wall clock: no storage, no network, no timers.

Think of "one quote a day", "tip of the day" or "prompt of the day". A naive version stores
yesterday's pick, or counts ticks since launch, and then repeats an item, skips one, or
shows a different one after the phone was suspended. This model has nothing to remember:

- **Same item all day.** The pick depends only on the calendar date, so asking at 00:01 or at
  23:59, once or a thousand times, gives the same answer.
- **Every item once per cycle, in a new order each cycle** (a "shuffle bag"). With `n` items,
  each one appears exactly once every `n` days.
- **Never the same item two days in a row**, including across a cycle boundary.
- **Same answer on every device** that uses the same list and `seed`. The shuffle uses a tiny
  built-in generator instead of Dart's `Random`, because a seeded `Random` is not promised to
  give the same numbers on every platform or SDK version.
- **Wall clock, never ticks.** The only input is an absolute timestamp. A phone suspended for
  three days returns the right item the moment it wakes, and a clock moved backwards gives the
  earlier day's item again.
- **A day is a calendar date, not 24 hours.** Daylight-saving days of 23 or 25 hours are still
  one day. By default the wall clock is the device's local time; pass `utcOffset` to use a
  fixed offset (the tests do, so they pass in any time zone).
- **Tells you when the pick changes.** `DailyPick.endsAt` is the absolute instant of the next
  pick, so an app can schedule an OS-level local notification for it. In-app timers do not run
  while an app is suspended; that platform code is not part of this package.

Written fresh for this showcase. It is generic, uses no product data and is not code from
Mindset Fuel.

## Use

```dart
import 'package:daily_pick_sample/daily_pick.dart';

final picker = DailyPicker<String>(
  ['first item', 'second item', 'third item', 'fourth item'],
  seed: 2026, // keep the list order and the seed stable once shipped
);

final now = DateTime.now();
final pick = picker.pickFor(now);

print(pick.item);                    // the item for today
print(pick.endsAt);                  // schedule a notification for this instant
print(picker.untilNextPick(now));    // e.g. 9:41:00.000000

// A week of picks, for scheduling notifications ahead of time:
for (final p in picker.upcoming(now, days: 7)) {
  print('${p.startsAt}: ${p.item}');
}
```

## Test

Dart 3.8 or newer:

```bash
dart pub get
dart test
```

## Files

| File | What it is |
|---|---|
| `lib/daily_pick.dart` | `DailyPicker<T>`, `DailyPick<T>`, `calendarDay`, `startOfCalendarDay` |
| `test/daily_pick_test.dart` | 35 tests: calendar days and offsets, stability, jumping ahead, a clock moved backwards, one item per cycle, no consecutive repeats, seeds, days before 1970, spans and countdowns |
| `pubspec.yaml` | Package definition; the only dependency is `test`, for development |
| `analysis_options.yaml` | Strict analyzer settings |
