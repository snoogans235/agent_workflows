---
name: pr-review
description: Review a GitHub pull request in any repository using gh. Draft actionable findings with T1–T5 severity and exact line references, and publish a GitHub review when asked.
---

# PR Review

Use `gh pr view` and `gh pr diff` for the supplied PR URL or number. Verify the repository, PR number, base, and head SHA. Read the PR description, linked acceptance criteria, repository instructions, checks, and existing discussion. Check existing inline review comments separately with `gh api --paginate repos/OWNER/REPO/pulls/NUMBER/comments`. Use the reviewed commits when reading surrounding code and tests. Report missing scope or inaccessible evidence as a verification gap.

## What to check

Start with the diff and follow changed behavior into the callers, tests, and data it affects. Apply the checks relevant to the change and use the repository's conventions to judge findings.

- **Correctness and acceptance.** Trace normal entry points and edge cases to observable results. Look for missed acceptance criteria, regressions, and incorrect error handling.
- **Test reliability.** Look for timing assumptions, uncontrolled clocks or randomness, shared state, execution-order dependencies, and incomplete cleanup.
- **Test effectiveness.** Identify the regression each test should catch and check whether it would fail. Look for mocks that bypass the behavior, assertions that repeat fixture values, and negative tests that accept the wrong error.
- **Security and privacy.** Check authorization, ownership, isolation, handling of untrusted input, and exposure of secrets or private data. Identify the affected trust boundary and who can reach it.
- **Data integrity and recovery.** Check what happens when a write fails halfway, work is retried, or operations run concurrently.
- **Architecture and layer boundaries.** Look for rules in the wrong layer, storage details leaking into public interfaces, and duplicated rules that can diverge. Cite repository guidance or established patterns.
- **Performance and scalability.** Look for per-item I/O, unbounded work, and costs that grow on common paths. Explain the workload or growth pattern that makes the issue matter.
- **Compatibility and rollout.** Check whether API, schema, or configuration changes break existing callers or stored data. Consider migration, deployment order, and rollback where relevant.

## Severity

Rate the demonstrated consequence. The size of the fix has no bearing on its tier.

| Tier | Meaning | Disposition |
| --- | --- | --- |
| T1 | A nit with no meaningful behavior impact, such as a typo. | Optional. |
| T2 | A concrete improvement to clarity, maintenance, or tests. | Can merge as-is. |
| T3 | An actionable defect or improvement with limited current impact, such as a scalability issue at higher volumes. | Can merge. The author can address it now or defer it. |
| T4 | A material defect on a supported path. | Fix and re-review before merge. |
| T5 | A serious issue, such as data loss or unauthorized access, or a demonstrated failure to meet an explicit acceptance criterion. | Fix and verify before merge. |

Distinguish a proven missed criterion from a verification gap. A gap can hold up merge when the project requires that verification. Cite the criterion for each missed acceptance criterion finding.

## Write the findings

Lead with findings in severity order. Each finding requires a tier, exact repository-relative file and line, and a short summary of what goes wrong. In one or two plain sentences, explain when it happens and why it matters. Keep exact code names where they help the author. A self-explanatory nit can be one line.

Add reproduction steps when they help verify the issue. Include the necessary setup, action, and expected and actual results. Say whether you reproduced it or inferred it from the code. Omit findings without a precise location. Report any material verification gap separately.

Example: **[T3] Each order triggers a separate database query** at `src/orders/list.ts:42`. Opening a list of 100 orders runs 100 extra queries, one for each order's customer.

## Draft or post the review

Return the review in chat by default. Keep the summary to the overall result, merge blockers, and material verification gaps. If there are no findings, say so and identify what you reviewed.

When asked to post, use one GitHub review with a short summary and one comment per distinct issue. Anchor each comment to the line in the diff where the author should make the change. For a whole-file issue, cite the exact lines that support it and use a representative inline anchor when available. Put findings without a valid diff anchor in the same review summary with their exact file and line. Consult GitHub's [review creation parameters](https://docs.github.com/en/rest/pulls/reviews#create-a-review-for-a-pull-request) when preparing anchors.

Before submitting, recheck the PR head and base. If either changed, refresh the affected findings and anchors. Use `gh api --method POST repos/OWNER/REPO/pulls/NUMBER/reviews --input REVIEW.json` with the reviewed `commit_id`, summary `body`, `event`, and inline `comments`. Use `COMMENT` for a request to post findings. Use `REQUEST_CHANGES` or `APPROVE` only when explicitly asked for that review action. Verify the returned review URL and commit. If submission may have succeeded, check existing reviews before retrying.
