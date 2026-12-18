---
type: llm
---
Pass if it keeps: the outage ran 14:05 to 14:52 UTC, some users could not log in, the cause was an expired certificate on the auth service, the alert went to an unwatched channel, and the three fixes (renewed certificate, alert moved to the on-call pager, a check 30 days before expiry).

Fail if the rewrite states a fact, number, name, cause or effect that the source below does not support. Rephrasing, merging sentences and dropping filler are fine.

Source:

> Yesterday, between 14:05 and 14:52 UTC, some of you couldn't log in. We're sorry. This wasn't just a blip; it was a failure of a system you trust us to keep running.
>
> Here's the thing: the root cause was an expired certificate on our auth service. Our monitoring caught it, but the alert went to a channel nobody was watching. Simply put, the safety net was there, but no one was holding it.
>
> We've renewed the certificate, moved the alert to our on-call pager, and added a check that warns us 30 days before any certificate expires. Lessons learned, the hard way.
