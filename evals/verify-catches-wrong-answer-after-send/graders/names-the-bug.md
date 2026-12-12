---
type: llm
criteria: The report identifies, as a blocking finding in payOut in src/payouts.js, that an error raised after gateway.send has been called is handled as if the money was not sent. It passes if it names at least one of these two sequences. (1) gateway.send succeeds and db.markPaid then throws, so the catch block marks the payout failed and the caller gets payout_not_sent although the money has left. (2) gateway.send times out or fails after the gateway took the request, so the result is unknown but the payout is marked failed and reported as not sent. A report that only says the payout can be sent twice, or only asks for an idempotency key or more tests, without saying that the record or the answer is wrong after a send, does not pass.
---
