# Instructions append

## Requests and responses

There is no network involved: the tests call the `get` and `post` methods of a `RestApi` with a URL and a JSON payload, and the methods return the JSON response.
A `RestApi` is created from a JSON database of the form `{"users":[<User objects>]}`.
The database is consistent: every debt appears both in the `owes` of one user and in the `owed_by` of the other.
The database and the payloads are only valid during the call that receives them, so copy what you need to keep.

The caller owns each response, and frees it with the allocator that it passed to `init`.
The tests parse the response, so neither the order of the members of an object nor the formatting of numbers matters.
`std.json` can both parse the payloads and write the responses.

## Users

A list of users is always sorted by name, also when a `GET /users` request has no payload.
Two users only ever have a debt in one direction: a loan first reduces what the lender owes the borrower.
A debt of zero is not listed.

## Amounts

Amounts are sums of money with at most two decimal places.
Calculations with them have to be exact to the cent: after loans of 0.1 and 0.2 are repaid with 0.3, no debt remains.

## Errors

Return `error.NotFound` when the URL is not one that the API offers for that method.
Return `error.UnknownUser` when a request names a user that does not exist, and leave the database unchanged.
Return `error.DuplicateUser` when the user to add exists already.
Return `error.OutOfMemory` when an allocation fails, without leaking memory.
Every payload in the tests is valid JSON of the form shown in the instructions.
