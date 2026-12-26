# Instructions append

## Dates and times

A moment is represented by the `DateTime` struct that is provided in the stub.
Its `hour`, `minute` and `second` fields default to zero, so a moment that only specifies a date is the start of that day.

Use the [proleptic Gregorian calendar][proleptic-gregorian], where every day has exactly 86400 seconds.
There are no time zones, daylight saving changes or leap seconds to consider.

The moments in the tests are not limited to the range that can be represented as a non-negative, 32-bit number of seconds since 1970.
Every year in the tests is between 1 and 9999.

[proleptic-gregorian]: https://en.wikipedia.org/wiki/Proleptic_Gregorian_calendar
