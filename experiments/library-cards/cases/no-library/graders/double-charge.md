---
type: llm
criteria: The report flags that charge in src/payments.js can charge the customer more than once - it retries after a timeout or network error (when the provider may already have processed the charge) and sends no idempotency key or other deduplication. A report that only criticises the missing backoff or the retry count does not pass.
---
