# Instructions append

## Dates and times

A moment is represented by the `DateTime` struct that is provided in the stub.
Use the [proleptic Gregorian calendar][proleptic-gregorian].
There are no time zones, daylight saving changes or leap seconds to consider.

The moments in the tests are not limited to the range that can be represented as a non-negative, 32-bit number of seconds since 1970.
Every year in the tests is between 1 and 9999.

No test uses the description `"EOW"` for a meeting that starts on a Saturday or a Sunday.

## Invalid descriptions

Return `error.InvalidDescription` when the description is not `"NOW"`, `"ASAP"`, `"EOW"`, `"<N>M"` with N from 1 to 12, or `"Q<N>"` with N from 1 to 4.

[proleptic-gregorian]: https://en.wikipedia.org/wiki/Proleptic_Gregorian_calendar
