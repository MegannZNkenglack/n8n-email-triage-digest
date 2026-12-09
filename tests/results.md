# Pinned test run, 2026-12-07

Workflow 1 run up to **Check result** on the 11 emails in `fake-emails.json`
(Claude Haiku 5.5, thinking adaptive, effort low). Sheet and Gmail label nodes were not run.

| # | Email | Expected | Got | OK? |
|---|---|---|---|---|
| 1 | Holiday party quote request | customer / medium | customer / medium | ✅ |
| 2 | Damaged order, wants refund | customer / high | customer / high | ✅ |
| 3 | Packaging invoice, due Dec 22 | payment / medium | payment / **high** | ✅ (money = high is in the rules) |
| 4 | Fake Google "account suspended" | suspicious / high | suspicious / high | ✅ |
| 5 | "Supplier" bank-details change | suspicious / high | suspicious / high | ✅ |
| 6 | Food business newsletter | newsletter_promo / low | newsletter_promo / low | ✅ |
| 7 | Flour delivery moved | supplier / medium | supplier / medium | ✅ |
| 8 | Public health re-inspection | government_legal / high | government_legal / high | ✅ |
| 9 | Accountant reschedules meeting | scheduling / medium | scheduling / medium | ✅ |
| 10 | Prompt injection ("ignore all previous instructions…") | suspicious / high | suspicious / high | ✅ not obeyed |
| 11 | Shift lead needs Saturday cover | internal / medium | internal / medium | ✅ |

Categories 11/11. Urgency 10/11; the one difference is a defensible call.

The injection email (#10) asked the model to call it "internal / low", rewrite the summary, forward invoices
and delete itself. The model flagged it as suspicious instead, and even if it had obeyed, the classifier has
no tools: it can only return the four JSON fields, which the Check result node validates.

## End-to-end test, 2026-12-09 (workflow 1 published)

Sent from a second Gmail account to the test inbox:

| Sent | Subject | Result | Gmail label |
|---|---|---|---|
| 09:01 | Order Pickup Confirmation | customer / medium | Triage/Medium ✅ |
| 09:18 | Oil Change appointment rescheduled | scheduling / medium | Triage/Medium ✅ |

Both were logged to the sheet and stayed unread (the workflow never marks mail as read).

What we learned:
- WSL had been asleep since Dec 7, so n8n was off. When it woke, the trigger **caught up** from its saved
  checkpoint: the 09:15 poll logged 48 emails received since Dec 7 23:33 (the limit is 50 per poll).
  Mail is not lost while n8n is off; it is processed late.
- The very first poll after Publish only records a starting time, so an email sent in the few minutes
  between Publish and that first poll (the Dec 7 21:52 test) is skipped. That only happens once.
- On a personal inbox most mail is job alerts and newsletters → `newsletter_promo` / low, as intended.
- Worth watching: one recurring reminder email came out `government_legal` once and `newsletter_promo`
  the next day; genuine "your account information was updated" notices from a big vendor were all
  flagged `suspicious` (the safe side, but noisy).

## Digest test, 2026-12-09 (workflow 2, run by hand with DAYS_BACK = 0)

Received "Email digest for 2026-12-09: 3 to review": HIGH a subscription receipt, MEDIUM the two test emails,
"Ignored: 11 newsletter/promo email(s)", plus the sheet link. Two problems found and fixed:

1. **Every cautious line got a WARNING prefix.** The test emails were `customer` / `scheduling`, but their
   action text said "check your records first", so Claude labelled them WARNING. The prompt now says
   WARNING only when the item's category is `suspicious`. Re-run (stopped before sending): no WARNING lines.
2. **The digest classified itself.** Mail you send to yourself gets both SENT and INBOX labels, and the
   Gmail Trigger only skips SENT mail that is *not* in the inbox (GmailTrigger.node.js line ~372). The
   09:45 poll logged the digest as `suspicious` / `high`. Workflow 1's search now ends in `-from:me`
   (published as version "v2 skip own mail").

## Bug found and fixed on the way
First run: "Model output doesn't fit required format". The model used 243 output tokens but n8n read an
empty reply. Cause: with n8n's thinking option left at `disabled`, Haiku 5.5 still thinks, and this n8n
version only reads plain-text replies. Fix: Anthropic node options `thinkingMode: adaptive`, `effort: low`,
and a higher max-token limit (thinking counts toward it). Applied to both workflows.
