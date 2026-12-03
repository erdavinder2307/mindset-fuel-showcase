/// An item-of-the-day picker that is a pure function of the wall clock.
///
/// Give it a list and it returns one item per calendar day:
///
/// * the same item all day, however often or whenever it is asked,
/// * every item exactly once per cycle of `length` days, in a different order
///   each cycle (a "shuffle bag"),
/// * never the same item on two consecutive days (when there are two or more
///   items),
/// * the same answer on every device that uses the same list and seed, with no
///   storage and no network.
///
/// Nothing here counts ticks or remembers the last pick. The only input is an
/// absolute timestamp, so a phone that was suspended for three days gets the
/// right item the moment it wakes, and a clock moved backwards simply gives
/// the earlier day's item again.
///
/// A "day" is a calendar date on a wall clock, not 24 hours of ticks, so a 23
/// or 25 hour day (daylight saving) is still one day. By default the wall
/// clock is the device's local time. Pass `utcOffset` to use a fixed offset
/// instead, for example to make tests independent of the machine's time zone.
///
/// To alert someone when the pick changes while the app is suspended, schedule
/// an OS-level notification at [DailyPick.endsAt]. In-app timers do not run
/// while suspended; that platform code is not part of this package.
library;

/// Number of whole calendar days since 1970-01-01 on a wall clock.
///
/// The wall clock is the device's local time, or UTC plus [utcOffset] when an
/// offset is given. Days before 1970 are negative.
int calendarDay(DateTime moment, {Duration? utcOffset}) {
  final wall = _wallClock(moment, utcOffset);
  final midnight = DateTime.utc(wall.year, wall.month, wall.day);
  return midnight.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
}

/// The instant a calendar [day] begins.
///
/// With no [utcOffset] the result is a local `DateTime` (the first valid local
/// instant of that date). With an offset it is the UTC instant at which the
/// wall clock at that offset reads 00:00.
DateTime startOfCalendarDay(int day, {Duration? utcOffset}) {
  final date = DateTime.utc(1970).add(Duration(days: day));
  if (utcOffset == null) {
    return DateTime(date.year, date.month, date.day);
  }
  return date.subtract(utcOffset);
}

DateTime _wallClock(DateTime moment, Duration? utcOffset) =>
    utcOffset == null ? moment.toLocal() : moment.toUtc().add(utcOffset);

/// The item chosen for one calendar day, with the span it is valid for.
final class DailyPick<T> {
  const DailyPick({
    required this.item,
    required this.index,
    required this.day,
    required this.startsAt,
    required this.endsAt,
  });

  /// The chosen item.
  final T item;

  /// Position of [item] in the picker's list.
  final int index;

  /// The calendar day, as returned by [calendarDay].
  final int day;

  /// When this pick begins (local midnight, or midnight at the given offset).
  final DateTime startsAt;

  /// When the next pick begins. Schedule a notification for this instant.
  final DateTime endsAt;

  @override
  String toString() => 'DailyPick(day: $day, index: $index, item: $item)';
}

/// Picks one item per calendar day from a fixed list.
///
/// The list order and [seed] together decide the whole future sequence, so keep
/// both stable once the app has shipped. Adding or removing an item changes the
/// sequence from the next cycle boundary on, which is usually acceptable for
/// content that is only ever read once a day.
final class DailyPicker<T> {
  /// Creates a picker over a copy of [items].
  ///
  /// Throws [ArgumentError] if [items] is empty.
  DailyPicker(Iterable<T> items, {this.seed = 0})
    : _items = List<T>.unmodifiable(items) {
    if (_items.isEmpty) {
      throw ArgumentError.value(items, 'items', 'must not be empty');
    }
  }

  /// Chooses a different sequence of orders for the same list.
  final int seed;

  final List<T> _items;

  /// The items, in the order they were given. Unmodifiable.
  List<T> get items => _items;

  /// How many items there are, which is also the length of one cycle in days.
  int get length => _items.length;

  /// Index of the item for the day that contains [moment].
  int indexFor(DateTime moment, {Duration? utcOffset}) =>
      _indexForDay(calendarDay(moment, utcOffset: utcOffset));

  /// The item for the day that contains [moment].
  T itemFor(DateTime moment, {Duration? utcOffset}) =>
      _items[indexFor(moment, utcOffset: utcOffset)];

  /// The pick for the day that contains [moment], with its start and end.
  DailyPick<T> pickFor(DateTime moment, {Duration? utcOffset}) =>
      _pickForDay(calendarDay(moment, utcOffset: utcOffset), utcOffset);

  /// The picks for [days] consecutive days, starting with the day that
  /// contains [from]. Useful for scheduling a week of notifications at once.
  ///
  /// Throws [ArgumentError] if [days] is negative.
  List<DailyPick<T>> upcoming(
    DateTime from, {
    required int days,
    Duration? utcOffset,
  }) {
    if (days < 0) {
      throw ArgumentError.value(days, 'days', 'must not be negative');
    }
    final first = calendarDay(from, utcOffset: utcOffset);
    return [for (var i = 0; i < days; i++) _pickForDay(first + i, utcOffset)];
  }

  /// How long until the pick changes, as seen at [now].
  Duration untilNextPick(DateTime now, {Duration? utcOffset}) =>
      pickFor(now, utcOffset: utcOffset).endsAt.difference(now);

  DailyPick<T> _pickForDay(int day, Duration? utcOffset) {
    final index = _indexForDay(day);
    return DailyPick<T>(
      item: _items[index],
      index: index,
      day: day,
      startsAt: startOfCalendarDay(day, utcOffset: utcOffset),
      endsAt: startOfCalendarDay(day + 1, utcOffset: utcOffset),
    );
  }

  int _indexForDay(int day) {
    final n = length;
    // Dart's % is never negative, so this also works for days before 1970.
    final position = day % n;
    final cycle = (day - position) ~/ n;
    return _orderForCycle(cycle)[position];
  }

  /// The order the items appear in during one cycle.
  List<int> _orderForCycle(int cycle) {
    // With one or two items there is nothing to shuffle. Two items simply
    // alternate, which also guarantees no repeat on consecutive days.
    if (length <= 2) return _shuffled(0);

    final order = _shuffled(cycle);
    // Do not start a cycle with the item that ended the previous one. Swapping
    // the first two entries leaves the last entry alone because length > 2,
    // so the previous cycle's last item is exactly its raw shuffle's last.
    final previousLast = _shuffled(cycle - 1).last;
    if (order.first == previousLast) {
      final first = order[0];
      order[0] = order[1];
      order[1] = first;
    }
    return order;
  }

  /// A deterministic Fisher-Yates shuffle of 0..length-1 for [cycle].
  List<int> _shuffled(int cycle) {
    final order = List<int>.generate(length, (i) => i);
    final random = _MinStd(seed, cycle);
    for (var i = length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final held = order[i];
      order[i] = order[j];
      order[j] = held;
    }
    return order;
  }

  @override
  String toString() => 'DailyPicker(length: $length, seed: $seed)';
}

/// The Park-Miller "minimal standard" generator.
///
/// Dart's own seeded `Random` is not promised to produce the same numbers on
/// every platform or SDK version, and a daily pick must. This generator uses
/// only small multiplications, so every intermediate value stays below 2^53
/// and the sequence is identical on the VM and on the web.
final class _MinStd {
  _MinStd(int seed, int cycle) : _state = _startState(seed, cycle) {
    // Discard a few outputs so nearby seeds and cycles do not start alike.
    for (var i = 0; i < 4; i++) {
      _next();
    }
  }

  static const int _modulus = 2147483647; // 2^31 - 1, a prime
  static const int _multiplier = 48271;

  int _state;

  static int _startState(int seed, int cycle) {
    // Fold both inputs below 2^31 first, so the bit operations below behave
    // the same on every platform (the web truncates them to 32 bits).
    var h = ((seed % _modulus) * 31 + (cycle % _modulus) + 1) % _modulus;
    for (var i = 0; i < 3; i++) {
      h = ((h ^ (h >> 13)) * 40503 + 12345) % _modulus;
    }
    return h == 0 ? 1 : h;
  }

  int _next() => _state = (_state * _multiplier) % _modulus;

  /// A number from 0 (inclusive) to [max] (exclusive). The tiny bias from
  /// using `%` is irrelevant for choosing what to show on a given day.
  int nextInt(int max) => _next() % max;
}
