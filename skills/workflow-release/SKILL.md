---
name: workflow-release
description: Prepare a versioned Git release tag at the verified HEAD of main using landed changes and YouTrack tickets, recommend a major.minor.hotfix version, and publish the tag plus a GitHub Release with approved notes after user confirmation. Use for GitHub version releases, not deployments or package publication.
---

# Workflow Release

Release means an annotated version tag on the current HEAD of main, pushed to the verified GitHub repository and accompanied by a published GitHub Release containing the approved YouTrack-based notes. Read the project's AGENTS.md and release conventions, and use workflow-youtrack for verified ticket access and authorized tracker operations. The project supplies the repository, release remote, tag naming convention, supported public contract, and required checks. Do not infer readiness or tagging authority from a merged PR or completed Epic.

## Establish the candidate and baseline

Verify repository identity and the actual main ref; do not substitute the current checkout's HEAD or a ticket branch. Refresh the intended remote's main and version tags without force or overwriting divergent tags. Compare local main with that remote's main. If they differ, or remote state cannot be verified, prepare the findings but resolve the gap before tagging; do not merge, reset, or push main to manufacture agreement. A dirty checkout is not release content: preserve unrelated work and run any required checks against the exact committed candidate in an appropriate isolated environment.

Resolve the GitHub host/owner/repository from the verified release remote and project mapping. Confirm that the available GitHub tools or CLI can read the repository and perform the requested publication; report missing access without exposing credentials. Check for a release already associated with the proposed tag before confirmation.

Record the full candidate SHA and release remote. Select the prior release tag in the project's version series, verify its peeled commit is an ancestor of the candidate, and inspect the full commit range and net changes. Do not select a tag by creation date or lexicographic name alone, or silently fall back from a conflicting/non-ancestor baseline. Surface ambiguous release histories. For a first release, explicitly state there is no previous tag, review the candidate's reachable history, and ask for the initial version policy when none exists. An empty release range or an already released candidate calls for a no-new-release result unless the user explicitly requests otherwise.

## Reconcile landed work with YouTrack

Use Git commits, merged PR evidence where available, and verified issue references to identify the work that actually landed between the baseline and candidate. Read the corresponding YouTrack issues, their acceptance criteria, relevant decisions, and parent context. Use ticket-writing for concise, plain-language notes.

Ticket state, release fields, or an Epic's completion are supporting context, not proof a change is in main. Exclude pending branches and unmerged PRs. Account for squash merges, multiple commits for one ticket, partial delivery, and reverts; do not list reverted capability as released or count parent and child records as separate changes. Describe the landed portion when a ticket spans releases.

Report missing/unreadable ticket references, unexplained commits, contradictory ticket state, compatibility uncertainty, and missing required verification before seeking confirmation. Complete unaffected preparation, but do not call unresolved coverage ready or silently omit it. Do not create release tickets, update fix versions, close issues, or modify YouTrack configuration without authorization covering those writes.

## Recommend major.minor.hotfix

Use three nonnegative numeric components without leading zeroes; hotfix is the project's name for SemVer's patch component. Preserve an established tag prefix such as v; if absent or ambiguous, include the proposed exact tag format in the confirmation. Do not introduce prerelease suffixes or build metadata by default.

Recommend one bump for the whole release, driven by the highest compatibility impact of the landed changes:

- Major: incompatible changes to the supported public contract. Increment major and reset minor/hotfix to zero.
- Minor: backward-compatible functionality. Increment minor and reset hotfix to zero.
- Hotfix: backward-compatible fixes. Increment hotfix only.

Explain the bump using specific changes and verified ticket links, not ticket type, commit labels, or diff size alone. For documentation-only, maintenance-only, initial, or pre-1.0 releases, follow an explicit project convention; otherwise identify the ambiguity and propose a rationale for the user to resolve. Do not pretend compatibility can be inferred when the supported contract is unknown. A version must advance beyond the prior release in the same series; never suggest reusing or rewriting a released version.

## Present and confirm

Before creating a tag, present a concrete proposal containing:

- Repository, release remote, main branch, exact candidate SHA, and previous tag/SHA or first-release status.
- Suggested version and exact tag name, with the compatibility rationale.
- Included YouTrack issue IDs/links and concise notes about delivered behavior, significant limitations, and breaking changes when applicable.
- Required check evidence for this candidate and any unresolved gaps.
- The exact publication plan: create the annotated tag at the candidate SHA, push only that tag to the named remote, and immediately publish a GitHub Release in the named repository with the presented title and notes. There is no separate draft-review step.

Wait for the user's explicit version confirmation. Initial invocation of this skill does not waive this required checkpoint. A requested different version becomes the confirmed choice once its meaning, exact tag, and candidate are clear; surface a conflict with the compatibility evidence before acting. Confirmation of this complete proposal authorizes local tag creation, pushing that exact tag, and publishing its GitHub Release with the approved notes. Execute those actions without another approval request or draft-review checkpoint. A narrower explicit instruction, such as tag-only or prepare-only, takes precedence. Confirmation does not authorize deployment, package publication, ticket mutations, or unrelated repository changes.

## Create and verify

Immediately before tagging, refresh and compare local/remote main, the candidate SHA, baseline, and exact tag availability. If main moved, reassess the new HEAD, revise the notes/version as needed, and obtain confirmation for the updated candidate. Never silently tag the old SHA or apply approval to unseen changes. This check establishes the observed main HEAD immediately before creation; ordinary Git tagging cannot lock a concurrently advancing remote branch. If movement is detected afterward, report it without moving the tag.

Create an annotated tag targeting the explicit confirmed SHA, using a temporary annotation file for the approved release notes. Follow project signing requirements if any. Do not create a version-bump commit or edit manifests, lockfiles, or changelogs unless separately assigned; those changes would require a new main candidate and confirmation. Never force, delete, or move an existing tag. On a retry, inspect an existing tag's type, target, and annotation: reuse an exactly matching completed action and report a conflict otherwise.

Verify the local tag's annotation and peeled commit against the approved candidate. Under the confirmed publication plan, publish only the exact tag ref to the verified remote, without force or --tags, and confirm the remote tag object and peeled commit. If the result is uncertain, inspect the remote before retrying. If the actual assignment explicitly limits publication, honor that boundary and report the actual local/remote state. Do not report a local tag as published, or a published tag as a deployed product.

After the remote tag is verified, publish the GitHub Release using that existing tag and the approved title/notes. Prefer available connected GitHub tools when sufficient; otherwise use the authenticated GitHub CLI. With the CLI, specify --repo, --verify-tag, --title, and --notes-file with an exact temporary body file. Do not pass --draft or replace the approved YouTrack-based notes with --generate-notes. An API/tool must likewise publish against the existing tag with draft=false. Do not upload extra assets, start Discussions, or modify repository release settings unless separately assigned.

Before creating a release, look it up by repository and exact tag. If an already published release matches the approved target and content, reuse it and verify its URL; do not create a duplicate. An existing draft, conflicting content, or uncertain prior result requires rereading and reconciling with the approved proposal, preserving human edits. Do not silently overwrite or publish an unrelated draft. Check the existing release/tag before retrying a failed or uncertain creation. If GitHub Release publication fails after the tag push, report the published tag and outstanding release page; do not delete/move the tag or redo completed actions. Resume only the incomplete authorized action.

Reread the release and verify repository, exact tag and peeled commit, title, body, published/non-draft status, normal release classification, and URL. Report a published GitHub Release only after that confirmation. Preserve any explicit project policy for latest-release labeling; do not invent a prerelease or attach new artifacts.

Return the confirmed version, exact tag, candidate SHA, previous baseline, included tickets, check evidence/gaps, actual local/remote tag status, and verified GitHub Release URL/status. Preserve partial success accurately; a failed push does not undo a local tag, and a published tag does not prove its release page exists or the product is deployed.

## References

- [Semantic Versioning](https://semver.org/) defines major/minor/patch compatibility and version immutability.
- [Git tag documentation](https://git-scm.com/docs/git-tag) describes annotated tags and explicit targets.

- [GitHub Release creation](https://cli.github.com/manual/gh_release_create) documents existing-tag verification, notes files, and published versus draft releases.
