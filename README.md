# Agent Workflows

Project-independent coding and writing agents with shared skills. Gnym's definitions and installations remain separate.

## Agents

| Agent | Responsibility |
| --- | --- |
| `workflow_coordinator` | Route project-selected roles through coding, independent testing, commit, acceptance reconciliation, audience-specific documentation, repair loops, and authorized PR publication. |
| `sprint_coordinator` | Drain a YouTrack sprint into a robot-named branch using isolated ticket worktrees and open a single PR to main. |
| `release_assessor` | Assess board-clear Epic milestones, always report readiness gaps with owners, and prepare confirmed tag and GitHub Releases through workflow-release. |
| `roadmap_design` | Follow roadmap sources, record accepted technical designs/decisions in shared references, and keep approved decomposition in the Epic and small Stories. |
| `typescript_backend_coder` | Implement bounded TypeScript backend tickets with runtime validation, accurate types, reliable side effects, focused checks, and an evidence-backed handoff. |
| `backend_tester` | Independently verify acceptance, edge, and negative cases; prioritize unit then feature tests and maintain readable workflows, factories, and clients in the project language. |
| `agent_documenter` | Curate focused technical context for agents: decisions, invariants, quirks, preferred approaches, and grounded references, with a small AGENTS.md entry point. |
| `internal_documenter` | Help developers and maintainers build, extend, debug, and operate the system, with common tasks first and deeper reference available when needed. |
| `user_documenter` | Help end users get started, complete common tasks, explore advanced usage, and troubleshoot supported product behavior. |
| [`technical_writer`](agents/technical_writer.toml) | Interview the author, develop an argument and ghostwrite technical essays, investigative series and analysis reports. |

The roadmap design agent owns discovery and decomposition. The TypeScript backend coder owns implementation and focused verification. The backend tester owns independent verification and test support. The coordinator manages handoffs using the consuming project's configuration. The agents-audience documenter maintains focused technical context; the internal documenter writes developer/maintainer guides. The user documenter owns end-user product guides. The roadmap agent does not dispatch implementation or create parallel planning documents in docs/.

## Shared skills

| Skill | Purpose |
| --- | --- |
| `workflow-commit` | Platform-independent ticket verification and tagged, concise commit messages. |
| `workflow-pr` | Tag-free ticket-linked titles, five description sections, and judgment-based sizing around a 300-line target. |
| `pr-review` | Review any GitHub PR with `gh`, report T1–T5 findings with exact locations, and post a review when asked. |
| `ticket-writing` | Plain-language ticket titles, descriptions, progress updates, and closure summaries for any tracker. |
| [`editorial-style`](skills/editorial-style/SKILL.md) | Voice, structure, examples and editing criteria for technical articles and LinkedIn posts. |
| `workflow-release` | Suggest a major.minor.hotfix version from landed work and YouTrack tickets, then tag main HEAD and publish its GitHub Release after user confirmation. |
| `workflow-youtrack` | Verified YouTrack ticket operations, progress records, and closure evidence. |

The delivery agents use ticket-writing and workflow-pr, plus the integration skill for the consuming project's tracker. The coder, tester, and documenter also use workflow-commit when commit work is authorized. Only YouTrack has an integration skill in this repository today. Another tracker requires its own available integration and operating instructions; missing access is reported rather than simulated.

The release skill is selected separately with --skill workflow-release (or skill.workflow-release=enabled in project configuration). It includes workflow-youtrack and its ticket-writing dependency. Selecting release_assessor includes workflow-release and its YouTrack dependencies. Existing coding/coordinator selections do not automatically include release work. Default shared-skills-only installation includes it alongside the other shared skills.

A release is a versioned annotated tag on the verified HEAD of main, pushed to GitHub with a published GitHub Release page containing the approved YouTrack-based notes. The skill reconciles landed changes since the previous tag with YouTrack, suggests a major.minor.hotfix version, and presents the exact candidate, ticket-linked notes, and verification evidence for user confirmation. The proposal identifies the exact candidate, GitHub repository, tag, title, notes, and publication actions. Confirming it authorizes tag creation, pushing that exact tag, and immediate GitHub Release publication with no separate draft-review step. If main advances, the revised candidate needs confirmation. This does not deploy the product, publish a package, or change ticket state. The skill verifies the existing remote tag before creating its release page, reuses matching completed actions, and reports partial failures without moving tags. See [GitHub Release creation](https://cli.github.com/manual/gh_release_create). Versioning follows [SemVer compatibility rules](https://semver.org/); tagging uses [Git annotated tags](https://git-scm.com/docs/git-tag).

## Writing an article

Selecting `technical_writer` installs only the writer and `editorial-style`. Preview a project-local Codex install from this repository, replacing `/path/to/blog` with your project directory. Remove `--dry-run` to install.

```bash
bash scripts/install.sh --platforms=chat-gpt --agent technical_writer \
  --target /path/to/blog/.agents/skills --agents-target /path/to/blog/.codex/agents --dry-run
```

> Have technical_writer interview me about the opening essay in my MCP framework series. Use my notes and experiment plan. Help me explain why I suspect there's a gap and what would change my mind.

The writer asks one question at a time. Review the outline and then the opening before it drafts the rest. Supply the underlying research and data. The writer checks specific claims and flags gaps for follow-up.

## Documentation locations

| Location | Content and audience |
| --- | --- |
| Root AGENTS.md | Essential agent instructions and short task-oriented references |
| Root README.md | Project introduction and links to audience entry points |
| docs/agents/ | Focused agent context, quirks, preferences, and navigation |
| docs/internal/ | Developer/maintainer setup, common tasks, extension, debugging, and operations |
| docs/users/ | End-user getting started, task guides, advanced use, and troubleshooting |
| docs/reference/ | Authoritative shared designs, decisions, architecture, contracts, data models, and invariants |

Create these locations and indexes only when content needs them. Preserve useful existing layouts until a scoped move is assigned. Shared facts live once in reference material, linked from audience guides. Give each shared-reference change a single file owner to avoid competing edits or explanations.

The roadmap agent writes accepted technical designs/decisions to docs/reference/, keeping their planned-versus-implemented status explicit. Its proposed breakdown, coverage, execution status, and approval of ticket decomposition remain in the Epic and Stories. It does not create duplicate planning documents or write the audience guides. Documentation agents update references within their assigned scope and maintain the links readers need.

## Project-owned workflow

The shared coordinator supplies delivery behavior; the consuming project selects the agents and policies. Its .agent-workflow file is the shared input to installation and runtime coordination, while AGENTS.md explains project-specific rules. An installed agent is not automatically selected, and a selected file is not proof the active chat can spawn it.

To set up a new project, copy [templates/project.agent-workflow](templates/project.agent-workflow) to PROJECT/.agent-workflow, select its coder and other roles, and provide AGENTS.md. The template deliberately leaves the coder unset so the project must choose one. Use a source agent name or a comma-separated candidate list in each role mapping; the installer adds the project prefix to every selected agent. Use none for an unconfigured optional role. required_roles must map to actual selections, and code/test/documentation/check_release stages require their corresponding coder/tester/documenter/releaser roles. Tracker integrations remain explicit skill selections, such as skill.workflow-youtrack=enabled.

```sh
bash scripts/install.sh --platforms=chat-gpt --project /path/to/project --dry-run
bash scripts/install.sh --platforms=chat-gpt --project /path/to/project
```

To install or refresh the same selection for both Claude Code and ChatGPT
(Codex), pass both platforms in one call:

```sh
bash scripts/install.sh --project /path/to/project --platforms=claude,chat-gpt --dry-run
bash scripts/install.sh --project /path/to/project --platforms=claude,chat-gpt
```

Choose `--platforms=claude` or `--platforms=chat-gpt` for a single platform.
The platform flag is required for installs and dry runs. Claude Code receives Markdown agents under
`.claude/agents/` and skills under `.claude/skills/`. Its installed agent names
use hyphens, so `demo_roadmap_design` becomes `demo-roadmap-design`. Codex
continues to receive TOML agents under `.codex/agents/` and skills under
`.agents/skills/`. The same `.agent-workflow` selects roles for both.

For personal installs, Claude Code uses `~/.claude/` or `CLAUDE_CONFIG_DIR`.
The `--target` and `--agents-target` overrides apply to Codex. Review
conflicts before using `--force` to replace edited installations. Platform
selection leaves previously installed files on other platforms in place.
The installer copies agent definitions and skills. Configure connections such
as YouTrack in each client as needed.

Project mode installs agents into PROJECT/.codex/agents and skills into PROJECT/.agents/skills. It reads configuration as data, never executes it, and does not rewrite AGENTS.md or create tracker settings. It rejects duplicate/unknown keys, missing required roles, unsupported stages, and manual selection/target overrides combined with --project. Existing manual installation remains available below. Re-running setup does not prune old installations; obsolete definitions may remain available but are not selected by the project mappings.

### Multiple agents per role

A role can have multiple candidates, with explicit routes by project-defined scope:

```ini
role.coder=typescript_backend_coder,typescript_frontend_coder
route.coder.backend=typescript_backend_coder
route.coder.frontend=typescript_frontend_coder
```

This is an illustrative backend/frontend mapping: a frontend agent has not been defined in this repository yet. All selected agents must exist in the catalog before installation succeeds. Define and register the frontend agent before enabling this example. No frontend behavior is supplied by the backend coder.

Use route.ROLE.SCOPE for each candidate in a multi-agent role. Every candidate needs at least one route; routes must select a member of that role. Route declarations can precede or follow role declarations. Duplicate members, empty list entries, mixing none with agents, duplicate route keys, and missing or invalid routes are rejected before destination writes. An agent selected by multiple roles is installed once, and skill dependencies are also deduplicated. Existing single-agent mappings remain valid without routes.

AGENTS.md defines how ticket scope, explicit assignments, and source boundaries correspond to scope labels. The coordinator chooses an eligible explicitly assigned agent or the matching route, never the first candidate by list order. A route.ROLE.default is an optional fallback for unscoped work only when no narrower scope can be established; an explicitly named but unmapped scope remains a gap. Coder and tester routes are independent selections and must both fit the assignment.

For a ticket spanning backend and frontend, the coordinator bounds each assignment, establishes shared interfaces, file ownership, dependencies, an integration owner, and independent evidence for the combined result. Multiple candidates do not automatically imply parallel execution; the project/assignment must authorize it and ownership must permit it. Ambiguous routing returns for clarification. Configuration validation checks declarations; the coordinator performs routing at runtime rather than a deterministic script choosing workers.

Supported stages are code, test, commit, verify_ticket, documentation, publish_pr, and check_release. The default sequence is code -> test -> commit -> verify_ticket -> publish_pr. The coordinator checks acceptance evidence for the committed candidate, returning defects to the responsible role and refreshing affected evidence after repairs. max_repair_rounds bounds repair attempts. Conditional required documentation must receive an explicit owner when no suitable audience agent is selected. Route agents-audience context to agent_documenter, internal guides to internal_documenter, and end-user guides to user_documenter.

With documentation=when_required, the default flow assesses documentation and finishes required updates after ticket verification, immediately before PR publication: code -> test -> commit -> verify ticket -> documentation -> publish PR. This is a publication-readiness check even when documentation is not a separately listed stage. Projects that want an explicit stage can use stages=code,test,commit,verify_ticket,documentation,publish_pr after selecting a suitable documenter role. Documentation changes receive an authorized follow-up commit and affected checks before publication. The coordinator respects project stage choices and surfaces conflicts with required coverage rather than silently rewriting the workflow.

Documentation impact is assessed separately for agents, internal, and users; these audience scopes are independent of backend/frontend scopes. Only impacted audiences receive assignments, and an explained no-update result is valid. Shared reference and navigation files have one assigned owner. Required updates travel with the implementation PR, with affected checks refreshed for the final candidate. Missing required audience ownership blocks readiness. After merge, documentation-site publication and release availability checks are separate project-assigned actions; merging does not prove deployment.

The template's commit/publish_pr/merge=explicit settings require authorization from the actual developer assignment or standing instructions. They do not imply another confirmation when authorization already exists. Branch policy and gates belong to the project. The default endpoint is a verified published PR, not merging or ticket closure. Installation performs setup only; it does not execute delivery or provide a deterministic workflow runner.

[Coordinator delivery loop diagram](diagrams/workflow-coordinator.mmd) · [Agent Workflows FigJam](https://www.figma.com/board/tffxiiTKRGoeBG1FHmMxKW)

### Sprint delivery

Each project has one delivery workflow in `.agent-workflow`. Existing configurations without a `workflow` key use ticket delivery. To switch a configured project to sprint delivery, set these keys, retaining any explicit documentation stage.

```ini
workflow=sprint
stages=code,test,commit,verify_ticket
```

The sprint coordinator owns the PR to main and hands off tickets for implementation, independent testing, and documentation. The workflow coordinator remains installed to support those internal handoffs. Move per-ticket `publish_pr` and `check_release` out of the sprint project's stage list. The installer checks the designated workflow, and the optional flag verifies that it matches your intent.

```sh
bash scripts/install.sh --platforms=chat-gpt --project /path/to/project --workflow sprint --dry-run
bash scripts/install.sh --platforms=chat-gpt --project /path/to/project --workflow sprint
```

Omitting the flag uses the project designation. To switch back, set `workflow=ticket`, restore the ticket stages, and remove any explicit `role.sprint` selection. Reinstall after changing the designation. The installer preserves existing files and reports differing agent definitions for review before replacement with `--force`.

In the project’s `AGENTS.md`, specify the YouTrack board, runnable states, dependency and tracker transition rules, and combined acceptance checks. The sprint agent installs workflow-pr and workflow-youtrack with their dependencies.

Invoke the installed sprint coordinator with the exact board and sprint you created in YouTrack. Authorize the worktree and branch creation, ticket commits and local integration, tracker writes, and final push and PR you want the run to perform. The session needs the selected agents and verified access to read sprint membership and place the cleanup issue on that sprint. YouTrack supports a board assignment command when automatic assignment is unavailable. See [YouTrack board commands](https://www.jetbrains.com/help/youtrack/cloud/command-reference.html#boards).

Start a fresh session in the product project after installation. Replace `project` with its configured prefix in this first-run prompt.

> Run `project_sprint_coordinator` for YouTrack board [board link] and sprint [exact sprint name or link]. Use Tik-Tok as the delivery alias. Create the sprint and ticket branches and worktrees, commit and integrate verified ticket changes into the sprint branch, make the project’s authorized tracker updates and add the cleanup issue to the same sprint. Push the sprint branch and open its PR to main after the combined checks pass. Stop if a significant blocker prevents further work.

The coordinator picks a robot alias such as Tik-Tok and creates `sprint/tik-tok` from remote main. It takes the next ready ticket in board order, runs the existing code, test, and documentation workflow in a dedicated worktree, and integrates the verified result locally. It refreshes the queue after each ticket and continues while independent work is runnable. When delivery is accounted for, it adds `Tik-Tok cleanup` to the same sprint, runs combined checks, and routes necessary fixes through the same workflow before opening the single PR to main. An unresolved blocker or an unverifiable queue stops the affected run.

When a ticket has a requirement gap, the coordinator asks the configured planner for one focused review. The planner uses the sprint goal, parent issue, and approved references to return a sourced clarification or a decision for the developer. The coordinator records the outcome on the ticket when authorized and continues independent work while a decision is pending.

The sprint loop runs in the active session. Its handoff carries the sprint goal and source, sprint ID, branch and current head, and outstanding decisions. Resume an interrupted run with the same sprint and branch so it can reconcile prior Git and YouTrack evidence. After PR review and authorized merge, use the existing release workflow to verify main and confirm the exact version candidate.

### Release milestone checks

Select the optional release role and append a check_release stage to the project's chosen delivery sequence:

```ini
role.releaser=release_assessor
stages=code,test,commit,verify_ticket,publish_pr,check_release
```

Conditional documentation still completes before PR publication; projects using an explicit documentation stage keep it before publish_pr. Define the exact YouTrack board, membership/backlog/sprint semantics, open/resolved states, Epic ancestry rules, and release checks in the consuming project's AGENTS.md. These mappings remain project-owned, not hard-coded in the shared agent or installer. Existing projects must explicitly opt in and refresh their installations.

The coordinator checks for open descendants of the assigned ticket's Epic on that board, including nested Tasks. Open children prevent dispatch; a complete zero result invokes the configured release assessor. Unknown scope, incomplete visibility/pagination, and failed queries are gaps rather than zero. The Epic's own state is not the trigger. The assessor independently verifies integration on main, documentation, and checks; closed tickets and published PRs alone do not prove readiness. A tag covers all landed work since the previous release, not just the triggering Epic.

The assessor always reports blockers with owners and next actions. Neither it nor the coordinator starts remediation from that report. A ready assessment uses workflow-release to propose the version and wait for confirmation of the exact candidate. Repeated checks reuse unchanged assessments/proposals when their evidence can be verified. No tracker mutations, merge, tag, or publication permission is implied by an eligible milestone.

This is an agent instruction workflow, not a background listener. If the coordinator stops at PR publication while tickets are open, a later invocation after merge/state transitions must rerun check_release. A project can ask the coordinator to run only check_release against a supplied Epic/board with stages=check_release and required_roles=coordinator,releaser for an assessment-only setup. GitHub/YouTrack event automation that invokes such a check is a separate project integration.

## Installation

List available agents and skills:

```sh
bash scripts/install.sh --list
```

Select an agent, give its installation a project prefix, and optionally include a tracker skill:

```sh
bash scripts/install.sh --platforms=chat-gpt --agent roadmap_design --prefix workout --skill workflow-youtrack --dry-run
bash scripts/install.sh --platforms=chat-gpt --agent roadmap_design --prefix workout --skill workflow-youtrack
```

This installs `workout_roadmap_design.toml` with `name = "workout_roadmap_design"` and the roadmap designer's configured Codex model. A prefix labels the installation and leaves the approved instructions and shared skill names intact. Prefixes start with a lowercase letter and contain lowercase letters, digits, or underscores. Omit --prefix to install the original agent name. Multiple project prefixes can coexist.

Repeat --agent or --skill to select components. The ticket delivery/planning/documentation agents include ticket-writing and workflow-pr, which includes workflow-commit. The release_assessor instead includes workflow-release, workflow-youtrack, and ticket-writing. YouTrack remains optional for the other agents. With no selections, install.sh retains its shared-skills-only behavior. Selecting a delivery/planning/documentation agent does not automatically install a tracker integration; the release assessor explicitly requires YouTrack.

For a TypeScript backend coder, select `--agent typescript_backend_coder`; for the language-agnostic tester, select `--agent backend_tester`. Repeat --agent to select any combination with the desired prefix. Selection does not dispatch agents or define their execution sequence.

Both agent and skill conflicts are checked before either destination is changed. Identical installations are left alone; differing installations require --force after reviewing the differences. Preview with --dry-run. Runtime failures may still leave earlier reported installations complete; this is not an all-or-nothing transaction.

Install selected skills alone:

```sh
bash scripts/install.sh --platforms=chat-gpt --skill workflow-commit
```

For definitions alone, without installing skill dependencies:

```sh
bash scripts/install_agents.sh --agent roadmap_design --prefix workout --dry-run
```

Both scripts respect CODEX_HOME (default ~/.codex). The main installer accepts --target DIRECTORY for skills and --agents-target DIRECTORY for agents. The definitions-only installer uses --target DIRECTORY for agents. Preview and --list do not create destination directories. The repository source files and existing unprefixed installations are preserved.

### Agent model defaults

[The model matrix](config/agent-models.ndjson) holds one JSON object per line. The `agent` field uses the unprefixed source name. The `claude` entry sets the model in Markdown frontmatter, and the `chat-gpt` entry sets the model and reasoning effort in Codex TOML.

```json
{"agent":"typescript_backend_coder","claude":{"model":"sonnet"},"chat-gpt":{"model":"gpt-6.2-sol","reasoning_effort":"medium"}}
```

Agent installation and its dry run require `jq` to read and validate the matrix. Skills-only installs, help, and listing do not require it. Use `--dry-run` to see the selected models. Existing agent files with different settings follow the normal conflict checks. Review the differences before replacing them with `--force`.

Codex definitions use the standalone TOML format described in the [official OpenAI documentation](https://learn.chatgpt.com/docs/agent-configuration/subagents). Permissions and connected tools follow the parent session. The roadmap agent's repository read-only behavior is an instruction boundary.

For definitions-only selection, --agent workflow_coordinator installs the generic coordinator without choosing its worker roles. Use project mode when the installer should coordinate those selections with the project.

## Use

From a configured product project, ask:

> Have workout_workflow_coordinator deliver [verified ticket] using this project's role mappings and workflow. Follow the actual assignment's delivery permissions and report the stage reached and evidence.

For a planning assignment instead:

> Have workout_roadmap_design review the roadmap at [path or link], follow its supporting references, inspect the code and existing tickets, and propose an Epic and small Story breakdown for my review. Use [tracker project] for ticket records.

Specify authorized roadmap capture when an Epic needs to be created or updated. Detailed Stories follow approval of the proposed breakdown. The agent reports missing evidence, unresolved decisions, and blocked work rather than inventing requirements or readiness.

For an implementation assignment after the project has configured its delivery workflow:

> Have workout_typescript_backend_coder implement [verified ticket], follow the project instructions and linked acceptance criteria, run focused checks, and return evidence for independent testing. Follow the project's existing delivery permissions.

The coder's engineering baseline covers strict types, runtime validation, clear module boundaries, explicit asynchronous and side-effect behavior, and focused tests. The project selects the framework, database, branching policy, and publication permissions. Project installation and assignment remain separate actions.

For an independent testing assignment:

> Have workout_backend_tester evaluate [verified ticket] against [implementation candidate]. Cover acceptance criteria, relevant edge and negative cases, prioritize unit then feature coverage, and return reproducible defects and verification evidence. Follow the project's existing delivery permissions.

The tester follows the project's language, framework, and commands. Tests mirror source structure, use behavioral scenario names, and keep assertions visible. Local helpers stay in their test file; shared workflows, factories, and clients are extracted when used across files. Vocabulary: stub for in-memory fixtures, persist for stored fixtures, call for client access, get for reads, and expect for assertions using the native framework. External clients are normally mocked outside acceptance tests; feature tests connect real internal layers where practical. Production defects return to the coder. Test and helper changes remain distinct from product fixes and overall acceptance.

For agent-context documentation:

> Have sample_agent_documenter review [verified change or accepted decision] and update the minimum agent-facing technical context. Keep AGENTS.md small, reuse canonical references, verify source links, and report the documentation disposition and remaining gaps.

Projects can select this audience with:

```ini
role.documenter=agent_documenter
route.documenter.agents=agent_documenter
```

The agent chooses no update, touch-up, extension, or new capability coverage based on impact and existing documentation. It preserves accepted decisions, invariants, quirks/workarounds, and preferred approaches without turning tickets or transcripts into an ever-growing reference dump. It verifies facts and navigation and records the outcome in the ticket. Project source locations and publication permissions remain project-owned. Selecting this role does not automatically add a documentation stage or install it into existing projects.

Clear topic headings, scoped facts, canonical source links, and freshness/status distinctions can support later retrieval-augmented generation. This repository does not implement embeddings, indexing, or a RAG service; those are separate work.

For internal documentation:

> Have sample_internal_documenter review [verified change] and update the developer/maintainer guidance. Lead with the simplest useful setup or common task, add advanced material only where needed, and link shared contracts in docs/reference/. Verify safe examples and report untested claims or gaps.

To select both documentation audiences:

```ini
role.documenter=agent_documenter,internal_documenter
route.documenter.agents=agent_documenter
route.documenter.internal=internal_documenter
```

The project defines scope classification and required documentation stages. The internal agent owns guides under docs/internal/ and assigned shared references, with a quick-start -> common-tasks -> advanced-use -> deep-reference reading progression. This does not require four files or new boilerplate for every change. Consequential warnings appear before the action they affect. Code comments/docstrings are included only when assigned or required by project policy. End-user documentation is owned by user_documenter.

For end-user documentation:

> Have sample_user_documenter review [verified user-facing change] and update docs/users/. Start with the shortest useful path and common tasks, then advanced usage and troubleshooting. Match the actual supported interface, verify safe examples, and report any unverified claims.

To select all three documentation audiences:

```ini
role.documenter=agent_documenter,internal_documenter,user_documenter
route.documenter.agents=agent_documenter
route.documenter.internal=internal_documenter
route.documenter.users=user_documenter
```

The user documenter explains goals, prerequisites, steps, expected results, limitations, and recovery without requiring readers to know the implementation. It follows the same impact-based documentation depth, reuses shared facts in docs/reference/, and does not imply a GUI for a CLI/API/conversational product. Selecting an audience does not itself require a docs change or authorize publishing anything.

## Repository contributions

Use Bash for repository scripts. Run `bash scripts/test_install.sh` for isolated skill and agent installer checks. Validate skill frontmatter and relative links when editing skills; validate TOML when editing agents.

This repository has no assigned YouTrack project; commits here use `<TAG>: <Summary>` until that changes. Repository setup does not imply a commit, global installation, or remote publication.
