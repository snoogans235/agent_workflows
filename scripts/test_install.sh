#!/usr/bin/env bash
# Behavioral checks using isolated targets; no global installation or network access.
set -euo pipefail
scripts_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source_dir="$(cd -- "$scripts_dir/../skills" && pwd -P)"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/agent-workflows-test.XXXXXX")"
trap 'rm -rf -- "$scratch"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
target="$scratch/target with spaces/skills"
output="$scratch/output"
fail() { echo "FAIL: $*" >&2; exit 1; }
without_model_settings() {
    awk '
        /^developer_instructions = / { body = 1 }
        !body && /^model(_reasoning_effort)? = / { next }
        { print }
    ' "$1"
}
run() { bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$target" "$@" >"$output" 2>&1 || { cat "$output" >&2; fail 'Unexpected installer failure'; }; }
reject() {
    local code=0
    bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$target" "$@" >"$output" 2>&1 || code=$?
    [[ "$code" == 2 ]] || { cat "$output" >&2; fail "Expected rejection, received $code"; }
}
run --dry-run
[[ ! -e "$target" ]] || fail 'Preview wrote files'
run --skill workflow-commit
[[ -d "$target/workflow-commit" && ! -e "$target/workflow-youtrack" && ! -e "$target/workflow-pr" ]] || fail 'Commit selection installed unrelated skills'
echo 'PASS: commit installs independently of any tracker skill'
run --skill workflow-pr --skill workflow-pr
[[ -d "$target/workflow-pr" && ! -e "$target/workflow-youtrack" ]] || fail 'PR selection installed a tracker skill'
diff -qr "$source_dir/workflow-commit" "$target/workflow-commit" >/dev/null || fail 'Missing or different commit dependency'
diff -qr "$source_dir/workflow-pr" "$target/workflow-pr" >/dev/null || fail 'Different PR installation'
echo 'PASS: PR dependencies remain tracker-independent'
run --skill workflow-youtrack
[[ -d "$target/ticket-writing" ]] || fail 'YouTrack selection omitted ticket writing'
diff -qr "$source_dir/ticket-writing" "$target/ticket-writing" >/dev/null || fail 'Different ticket-writing installation'
echo 'PASS: YouTrack includes platform-independent ticket writing'
release_target="$scratch/release skills"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$release_target" --skill workflow-release --skill workflow-release --dry-run >"$output"
[[ ! -e "$release_target" ]] || fail 'Release preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$release_target" --skill workflow-release --skill workflow-release >"$output"
for skill in workflow-release workflow-youtrack ticket-writing; do
    diff -qr "$source_dir/$skill" "$release_target/$skill" >/dev/null || fail 'Missing or different release dependency'
done
[[ ! -e "$release_target/workflow-pr" && ! -e "$release_target/workflow-commit" ]] || fail 'Release selection installed unrelated delivery skills'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$release_target" --skill workflow-release >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 3 ]] || fail 'Release repeat install changed components'
echo 'PASS: release selection, preview, exact instructions, transitive dependencies, deduplication, and repeat installation'
writer="$scratch/writer"
install_writer() {
    CLAUDE_CONFIG_DIR="$writer/.claude" bash "$scripts_dir/install.sh" --platforms=chat-gpt,claude \
        --target "$writer/.agents/skills" --agents-target "$writer/.codex/agents" --agent technical_writer "$@" >"$output"
}
install_writer --dry-run
[[ ! -e "$writer" ]] || fail 'Writer preview wrote files'
install_writer
diff -u "$scripts_dir/../agents/technical_writer.toml" <(without_model_settings "$writer/.codex/agents/technical_writer.toml")
grep -Fqx 'name: technical-writer' "$writer/.claude/agents/technical-writer.md" || fail 'Missing Claude writer'
for directory in "$writer/.agents/skills" "$writer/.claude/skills"; do
    diff -qr "$source_dir/editorial-style" "$directory/editorial-style" || fail 'Missing editorial style'
    [[ "$(ls -1 "$directory")" == editorial-style ]] || fail 'Writer installed unrelated skills'
done
install_writer
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Writer repeat install changed components'
echo 'PASS: standalone technical writer and editorial style on both platforms'

run
skill_count=0
for skill in "$source_dir"/*; do
    diff -qr "$skill" "$target/$(basename -- "$skill")" >/dev/null || fail 'Missing dependency or different installation'
    skill_count=$((skill_count + 1))
done
run
[[ "$(grep -c '^unchanged ' "$output")" == "$skill_count" ]] || fail 'Repeat install changed skills'
echo 'PASS: preview, dependencies, duplicate selections, paths with spaces, repeat install'

printf '\nLocal edit\n' >> "$target/workflow-commit/SKILL.md"
rm -rf -- "$target/workflow-pr"
reject
[[ ! -e "$target/workflow-pr" ]] || fail 'Conflict preflight wrote another skill'
run --force --dry-run
grep -q 'Local edit' "$target/workflow-commit/SKILL.md" || fail 'Preview replaced local edits'
run --force
diff -qr "$source_dir/workflow-commit" "$target/workflow-commit" >/dev/null || fail 'Replacement differs'
[[ -d "$target/workflow-pr" ]] || fail 'Missing skill was not restored'
echo 'PASS: conflict preflight and explicit replacement'

reject --skill unknown
reject --skill ../README.md
reject --target
reject --skill
reject --target /
reject --target "$HOME"
reject --target "$source_dir/new/../skills"
reject --target "$source_dir"
echo 'PASS: invalid selection, missing values, unsafe and overlapping targets'

rm -rf -- "$target/workflow-commit"
ln -s "$source_dir/workflow-commit" "$target/workflow-commit"
reject --force
[[ -L "$target/workflow-commit" ]] || fail 'Replaced symlink'
rm -- "$target/workflow-commit"
printf 'Existing file\n' > "$target/workflow-commit"
reject --force
grep -q 'Existing file' "$target/workflow-commit" || fail 'Replaced regular file'
echo 'PASS: symlink and non-directory protection'


agent_target="$scratch/agent target"
agent_installer="$scripts_dir/install_agents.sh"
agent_source="$scripts_dir/../agents/roadmap_design.toml"
bash "$agent_installer" --target "$agent_target" --dry-run >"$output"
[[ ! -e "$agent_target" ]] || fail 'Agent preview wrote files'
bash "$agent_installer" --target "$agent_target" >"$output"
diff -u "$agent_source" <(without_model_settings "$agent_target/roadmap_design.toml") || fail 'Agent installation differs'
bash "$agent_installer" --target "$agent_target" >"$output"
grep -q '^unchanged ' "$output" || fail 'Repeat agent install changed files'
printf '\n# Local edit\n' >> "$agent_target/roadmap_design.toml"
code=0
bash "$agent_installer" --target "$agent_target" >"$output" 2>&1 || code=$?
[[ "$code" == 2 ]] || fail 'Agent conflict was not rejected'
bash "$agent_installer" --target "$agent_target" --force --dry-run >"$output"
grep -q 'Local edit' "$agent_target/roadmap_design.toml" || fail 'Agent preview overwrote edits'
bash "$agent_installer" --target "$agent_target" --force >"$output"
diff -u "$agent_source" <(without_model_settings "$agent_target/roadmap_design.toml") || fail 'Agent replacement differs'
rm -- "$agent_target/roadmap_design.toml"
ln -s "$agent_source" "$agent_target/roadmap_design.toml"
code=0
bash "$agent_installer" --target "$agent_target" --force >"$output" 2>&1 || code=$?
[[ "$code" == 2 && -L "$agent_target/roadmap_design.toml" ]] || fail 'Agent symlink was not protected'
echo 'PASS: agent preview, install, repeat install, conflict, replacement, and symlink protection'


selected_skills="$scratch/selected/skills"
selected_agents="$scratch/selected/agents"
select_install() {
    bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$selected_skills" --agents-target "$selected_agents" "$@" >"$output" 2>&1 || { cat "$output" >&2; fail 'Selected installation failed'; }
}
select_reject() {
    local status=0
    bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$selected_skills" --agents-target "$selected_agents" "$@" >"$output" 2>&1 || status=$?
    [[ "$status" == 2 ]] || { cat "$output" >&2; fail "Expected selected-install rejection, received $status"; }
}
select_install --list
grep -q '^roadmap_design$' "$output" || fail 'Inventory omitted agent'
[[ ! -e "$selected_skills" && ! -e "$selected_agents" ]] || fail 'Inventory wrote files'
select_install --agent roadmap_design --prefix workout --dry-run
[[ ! -e "$selected_skills" && ! -e "$selected_agents" ]] || fail 'Combined preview wrote files'
select_reject --prefix workout
select_reject --agent unknown --prefix workout
select_reject --agent roadmap_design --prefix '../unsafe'
select_reject --agent roadmap_design --prefix 'bad prefix'
select_reject --agent roadmap_design --prefix
[[ ! -e "$selected_skills" && ! -e "$selected_agents" ]] || fail 'Invalid input wrote files'
select_install --agent roadmap_design --agent roadmap_design --prefix workout --skill workflow-youtrack
installed_agent="$selected_agents/workout_roadmap_design.toml"
[[ -f "$installed_agent" && ! -e "$selected_agents/roadmap_design.toml" ]] || fail 'Incorrect prefixed filename'
grep -Fqx 'name = "workout_roadmap_design"' "$installed_agent" || fail 'Incorrect prefixed identity'
diff -u <(tail -n +2 "$agent_source") <(without_model_settings "$installed_agent" | tail -n +2) || fail 'Prefix changed approved agent behavior'
for skill in workflow-commit workflow-pr ticket-writing workflow-youtrack; do
    diff -qr "$source_dir/$skill" "$selected_skills/$skill" >/dev/null || fail 'Shared skill renamed or changed'
done
[[ ! -e "$selected_skills/workout_ticket-writing" ]] || fail 'Skill was prefixed'
select_install --agent roadmap_design --prefix workout --skill workflow-youtrack
[[ "$(grep -c '^unchanged ' "$output")" == 5 ]] || fail 'Prefixed repeat install changed files'
select_install --agent roadmap_design --prefix another_project
[[ -f "$selected_agents/another_project_roadmap_design.toml" && -f "$installed_agent" ]] || fail 'Project installations did not coexist'
# Preflight must preserve all other destinations if either component type conflicts.
printf '\n# Local edit\n' >> "$installed_agent"
rm -rf -- "$selected_skills/workflow-pr"
select_reject --agent roadmap_design --prefix workout
[[ ! -e "$selected_skills/workflow-pr" ]] || fail 'Agent conflict allowed skill writes'
select_install --agent roadmap_design --prefix workout --force --dry-run
grep -q 'Local edit' "$installed_agent" || fail 'Preview replaced edited agent'
select_install --agent roadmap_design --prefix workout --force
grep -q 'Local edit' "$installed_agent" && fail 'Force failed to replace agent'
printf '\nLocal edit\n' >> "$selected_skills/workflow-commit/SKILL.md"
select_reject --agent roadmap_design --prefix fresh
[[ ! -e "$selected_agents/fresh_roadmap_design.toml" ]] || fail 'Skill conflict allowed agent writes'
echo 'PASS: selections, agent-only prefixes, unchanged instructions, shared skills, project coexistence, and combined conflict preflight'

# Selecting a coder installs its shared skills, without selecting a tracker or another agent.
coder_skills="$scratch/coder/skills"
coder_agents="$scratch/coder/agents"
coder_source="$scripts_dir/../agents/typescript_backend_coder.toml"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$coder_skills" --agents-target "$coder_agents" \
    --agent typescript_backend_coder --prefix workout --dry-run >"$output"
[[ ! -e "$coder_skills" && ! -e "$coder_agents" ]] || fail 'Coder preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$coder_skills" --agents-target "$coder_agents" \
    --agent typescript_backend_coder --prefix workout >"$output"
coder_installed="$coder_agents/workout_typescript_backend_coder.toml"
grep -Fqx 'name = "workout_typescript_backend_coder"' "$coder_installed" || fail 'Incorrect coder identity'
diff -u <(tail -n +2 "$coder_source") <(without_model_settings "$coder_installed" | tail -n +2) || fail 'Coder instructions changed during installation'
[[ ! -e "$coder_agents/workout_roadmap_design.toml" && ! -e "$coder_skills/workflow-youtrack" ]] || fail 'Coder selection installed unrelated components'
for skill in ticket-writing workflow-pr workflow-commit; do
    diff -qr "$source_dir/$skill" "$coder_skills/$skill" >/dev/null || fail 'Missing or different coder dependency'
done
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$coder_skills" --agents-target "$coder_agents" \
    --agent typescript_backend_coder --prefix workout >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Repeat coder install changed files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$coder_skills" --agents-target "$coder_agents" \
    --agent typescript_backend_coder --agent roadmap_design --prefix workout >"$output"
[[ -f "$coder_installed" && -f "$coder_agents/workout_roadmap_design.toml" ]] || fail 'Multiple-agent selection failed'
echo 'PASS: coder selection, preview, prefix, intact instructions, dependencies, tracker independence, and repeat installation'

# The language-agnostic tester remains selectable without a coder or tracker.
tester_skills="$scratch/tester/skills"
tester_agents="$scratch/tester/agents"
tester_source="$scripts_dir/../agents/backend_tester.toml"
bash "$scripts_dir/install.sh" --list >"$output"
grep -Fqx 'backend_tester' "$output" || fail 'Inventory omitted backend tester'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$tester_skills" --agents-target "$tester_agents" \
    --agent backend_tester --prefix workout --dry-run >"$output"
[[ ! -e "$tester_skills" && ! -e "$tester_agents" ]] || fail 'Tester preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$tester_skills" --agents-target "$tester_agents" \
    --agent backend_tester --prefix workout >"$output"
tester_installed="$tester_agents/workout_backend_tester.toml"
grep -Fqx 'name = "workout_backend_tester"' "$tester_installed" || fail 'Incorrect tester identity'
diff -u <(tail -n +2 "$tester_source") <(without_model_settings "$tester_installed" | tail -n +2) || fail 'Tester instructions changed during installation'
[[ ! -e "$tester_agents/workout_roadmap_design.toml" && ! -e "$tester_agents/workout_typescript_backend_coder.toml" && ! -e "$tester_skills/workflow-youtrack" ]] || fail 'Tester selection installed unrelated components'
for skill in ticket-writing workflow-pr workflow-commit; do
    diff -qr "$source_dir/$skill" "$tester_skills/$skill" >/dev/null || fail 'Missing or different tester dependency'
done
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$tester_skills" --agents-target "$tester_agents" \
    --agent backend_tester --prefix workout >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Repeat tester install changed files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$tester_skills" --agents-target "$tester_agents" \
    --agent roadmap_design --agent typescript_backend_coder --agent backend_tester --prefix workout >"$output"
for agent in roadmap_design typescript_backend_coder backend_tester; do
    [[ -f "$tester_agents/workout_$agent.toml" ]] || fail 'Three-agent selection failed'
done
echo 'PASS: backend tester inventory, selection, preview, prefix, intact instructions, dependencies, tracker independence, and combined installation'

# Project installation is driven by role mappings, not incidental installed agents.
project_target="$scratch/project with spaces"
mkdir -p "$project_target"
printf '# Test project workflow\n' > "$project_target/AGENTS.md"
cat > "$project_target/.agent-workflow" <<'CONFIG'
prefix=sample
role.coordinator=workflow_coordinator
role.planner=roadmap_design
role.coder=typescript_backend_coder
role.tester=backend_tester
role.documenter=none
required_roles=coordinator,coder,tester
stages=code,test,commit,verify_ticket,publish_pr
base_branch=main
branch_policy=ticket_branch
documentation=when_required
max_repair_rounds=3
commit=explicit
publish_pr=explicit
merge=explicit
skill.workflow-youtrack=enabled
CONFIG
cp "$project_target/.agent-workflow" "$scratch/valid-project-config"
project_run() {
    bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$project_target" "$@" >"$output" 2>&1 || { cat "$output" >&2; fail 'Project installation failed'; }
}
project_reject() {
    local status=0
    bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$project_target" "$@" >"$output" 2>&1 || status=$?
    [[ "$status" == 2 ]] || { cat "$output" >&2; fail "Expected project rejection, received $status"; }
}
project_run --dry-run
[[ ! -e "$project_target/.agents" && ! -e "$project_target/.codex" ]] || fail 'Project preview wrote files'
project_reject --prefix other
project_reject --skill workflow-commit
project_reject --agents-target "$scratch/unsafe-override"
sed 's/role.tester=backend_tester/role.tester=none/' "$scratch/valid-project-config" > "$project_target/.agent-workflow"
project_reject
sed 's/role.coder=typescript_backend_coder/role.coder=unknown/' "$scratch/valid-project-config" > "$project_target/.agent-workflow"
project_reject
sed 's/stages=code,test,commit,verify_ticket,publish_pr/stages=code,documentation,publish_pr/' "$scratch/valid-project-config" > "$project_target/.agent-workflow"
project_reject
cp "$scratch/valid-project-config" "$project_target/.agent-workflow"
printf '\nprefix=duplicate\n' >> "$project_target/.agent-workflow"
project_reject
cp "$scratch/valid-project-config" "$project_target/.agent-workflow"
printf '\nbase_branch=$(touch should-not-execute)\n' >> "$project_target/.agent-workflow"
project_reject
[[ ! -e "$project_target/.agents" && ! -e "$project_target/.codex" ]] || fail 'Invalid project configuration wrote files'
cp "$scratch/valid-project-config" "$project_target/.agent-workflow"
project_run
for agent in workflow_coordinator roadmap_design typescript_backend_coder backend_tester; do
    installed="$project_target/.codex/agents/sample_$agent.toml"
    [[ -f "$installed" ]] || fail 'Project role was not installed'
    grep -Fqx "name = \"sample_$agent\"" "$installed" || fail 'Project role has incorrect identity'
    diff -u <(tail -n +2 "$scripts_dir/../agents/$agent.toml") <(without_model_settings "$installed" | tail -n +2) || fail 'Project install changed agent instructions'
done
for skill in ticket-writing workflow-commit workflow-pr workflow-youtrack; do
    diff -qr "$source_dir/$skill" "$project_target/.agents/skills/$skill" >/dev/null || fail 'Project skill differs'
done
project_run
[[ "$(grep -c '^unchanged ' "$output")" == 8 ]] || fail 'Repeat project setup changed components'
cmp -s "$scratch/valid-project-config" "$project_target/.agent-workflow" || fail 'Installer changed project configuration'
[[ "$(cat "$project_target/AGENTS.md")" == '# Test project workflow' ]] || fail 'Installer rewrote project instructions'
echo 'PASS: project role coordination, required roles, project-local targets, safe config parsing, dependency installation, and repeat setup'

coordinator_skills="$scratch/coordinator/skills"
coordinator_agents="$scratch/coordinator/agents"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$coordinator_skills" --agents-target "$coordinator_agents" \
    --agent workflow_coordinator --prefix sample >"$output"
[[ -f "$coordinator_agents/sample_workflow_coordinator.toml" ]] || fail 'Coordinator selection did not install coordinator'
[[ ! -e "$coordinator_agents/sample_backend_tester.toml" && ! -e "$coordinator_agents/sample_typescript_backend_coder.toml" && ! -e "$coordinator_skills/workflow-youtrack" ]] || fail 'Coordinator hard-coded worker or tracker dependencies'
echo 'PASS: standalone coordinator does not choose workers or tracker'

# A frontend agent exists only inside this fixture checkout, not in the product catalog.
fixture_repo="$scratch/multi-role-source"
mkdir -p "$fixture_repo"
cp -R "$scripts_dir" "$scripts_dir/../agents" "$scripts_dir/../config" "$scripts_dir/../skills" "$fixture_repo/"
jq -c 'select(.agent == "typescript_backend_coder") | .agent = "frontend_fixture_coder"' \
    "$scripts_dir/../config/agent-models.ndjson" >> "$fixture_repo/config/agent-models.ndjson"
sed 's/typescript_backend_coder/frontend_fixture_coder/g' "$fixture_repo/agents/typescript_backend_coder.toml" > "$fixture_repo/agents/frontend_fixture_coder.toml"
awk '
    { print }
    /typescript_backend_coder\) selected\+=/ { print "        frontend_fixture_coder) selected+=(ticket-writing workflow-pr) ;;" }
' "$fixture_repo/scripts/install.sh" > "$fixture_repo/scripts/install.sh.new"
mv -- "$fixture_repo/scripts/install.sh.new" "$fixture_repo/scripts/install.sh"
multi_project="$scratch/multi-role-project"
mkdir -p "$multi_project"
printf '# Multi-scope project\n' > "$multi_project/AGENTS.md"
cat > "$multi_project/.agent-workflow" <<'CONFIG'
prefix=multi
role.coordinator=workflow_coordinator
role.coder=typescript_backend_coder,frontend_fixture_coder
role.tester=backend_tester
role.documenter=none
route.coder.backend=typescript_backend_coder
route.coder.frontend=frontend_fixture_coder
required_roles=coordinator,coder,tester
stages=code,test,commit,verify_ticket,publish_pr
base_branch=main
max_repair_rounds=3
CONFIG
cp "$multi_project/.agent-workflow" "$scratch/valid-multi-config"
multi_run() {
    bash "$fixture_repo/scripts/install.sh" --platforms=chat-gpt --project "$multi_project" "$@" >"$output" 2>&1 || { cat "$output" >&2; fail 'Multi-agent project install failed'; }
}
multi_reject() {
    local status=0
    bash "$fixture_repo/scripts/install.sh" --platforms=chat-gpt --project "$multi_project" >"$output" 2>&1 || status=$?
    [[ "$status" == 2 ]] || { cat "$output" >&2; fail "Expected multi-agent rejection, received $status"; }
}
multi_run --dry-run
[[ ! -e "$multi_project/.codex" && ! -e "$multi_project/.agents" ]] || fail 'Multi-agent preview wrote files'
for invalid_list in 'typescript_backend_coder,' ',typescript_backend_coder' 'typescript_backend_coder,,frontend_fixture_coder' 'none,typescript_backend_coder' 'typescript_backend_coder,typescript_backend_coder'; do
    sed "s/role.coder=.*/role.coder=$invalid_list/" "$scratch/valid-multi-config" > "$multi_project/.agent-workflow"
    multi_reject
done
sed '/route.coder.frontend=/d' "$scratch/valid-multi-config" > "$multi_project/.agent-workflow"
multi_reject
sed 's/route.coder.frontend=.*/route.coder.frontend=backend_tester/' "$scratch/valid-multi-config" > "$multi_project/.agent-workflow"
multi_reject
sed 's/route.coder.frontend=/route.unknown.frontend=/' "$scratch/valid-multi-config" > "$multi_project/.agent-workflow"
multi_reject
cp "$scratch/valid-multi-config" "$multi_project/.agent-workflow"
printf '\nroute.coder.frontend=frontend_fixture_coder\n' >> "$multi_project/.agent-workflow"
multi_reject
# Invalid candidates still fail even when route membership is internally consistent.
sed 's/frontend_fixture_coder/not_in_catalog/g' "$scratch/valid-multi-config" > "$multi_project/.agent-workflow"
multi_reject
[[ ! -e "$multi_project/.codex" && ! -e "$multi_project/.agents" ]] || fail 'Invalid multi-agent configuration wrote files'
# Routes may precede roles. An explicit default is valid and remains a named selection.
{
    printf 'route.coder.backend=typescript_backend_coder\nroute.coder.default=frontend_fixture_coder\n'
    sed '/^route\./d' "$scratch/valid-multi-config"
} > "$multi_project/.agent-workflow"
multi_run --dry-run
cp "$scratch/valid-multi-config" "$multi_project/.agent-workflow"
multi_run
for agent in workflow_coordinator typescript_backend_coder frontend_fixture_coder backend_tester; do
    installed="$multi_project/.codex/agents/multi_$agent.toml"
    grep -Fqx "name = \"multi_$agent\"" "$installed" || fail 'Multi-agent candidate identity missing'
    diff -u <(tail -n +2 "$fixture_repo/agents/$agent.toml") <(without_model_settings "$installed" | tail -n +2) || fail 'Multi-agent instructions changed'
done
multi_run
[[ "$(grep -c '^unchanged ' "$output")" == 7 ]] || fail 'Multi-agent dependencies were not deduplicated'
cmp -s "$scratch/valid-multi-config" "$multi_project/.agent-workflow" || fail 'Multi-agent installer rewrote configuration'
echo 'PASS: multiple candidates, scope/default routes, route order, membership validation, invalid lists, missing routes, and deduplicated installation'

# Agent-context documentation remains independently selectable and project-routable.
doc_skills="$scratch/documenter/skills"
doc_agents="$scratch/documenter/agents"
doc_source="$scripts_dir/../agents/agent_documenter.toml"
bash "$scripts_dir/install.sh" --list >"$output"
grep -Fqx 'agent_documenter' "$output" || fail 'Inventory omitted agent documenter'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$doc_skills" --agents-target "$doc_agents" \
    --agent agent_documenter --prefix sample --dry-run >"$output"
[[ ! -e "$doc_skills" && ! -e "$doc_agents" ]] || fail 'Documenter preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$doc_skills" --agents-target "$doc_agents" \
    --agent agent_documenter --prefix sample >"$output"
doc_installed="$doc_agents/sample_agent_documenter.toml"
grep -Fqx 'name = "sample_agent_documenter"' "$doc_installed" || fail 'Incorrect documenter identity'
diff -u <(tail -n +2 "$doc_source") <(without_model_settings "$doc_installed" | tail -n +2) || fail 'Documenter instructions changed during installation'
[[ ! -e "$doc_agents/sample_workflow_coordinator.toml" && ! -e "$doc_skills/workflow-youtrack" ]] || fail 'Documenter selection installed unrelated components'
for skill in ticket-writing workflow-pr workflow-commit; do
    diff -qr "$source_dir/$skill" "$doc_skills/$skill" >/dev/null || fail 'Missing documenter dependency'
done
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$doc_skills" --agents-target "$doc_agents" \
    --agent agent_documenter --prefix sample >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Repeat documenter install changed files'
# Add the real agents audience route to an isolated project; keep other project roles unchanged.
sed -e 's/role.documenter=none/role.documenter=agent_documenter/' \
    -e 's/stages=code,test,commit,verify_ticket,publish_pr/stages=code,test,commit,verify_ticket,documentation,publish_pr/' \
    "$scratch/valid-project-config" > "$project_target/.agent-workflow"
printf '\nroute.documenter.agents=agent_documenter\n' >> "$project_target/.agent-workflow"
project_run
[[ -f "$project_target/.codex/agents/sample_agent_documenter.toml" ]] || fail 'Project agents-audience route did not install documenter'
project_run
[[ "$(grep -c '^unchanged ' "$output")" == 9 ]] || fail 'Repeated documentation project setup changed components'
echo 'PASS: agent documenter selection, preview, prefix, intact instructions, dependencies, tracker independence, and agents-audience project route'

# Internal guides and agent context can be selected and routed independently.
internal_skills="$scratch/internal-documenter/skills"
internal_agents="$scratch/internal-documenter/agents"
internal_source="$scripts_dir/../agents/internal_documenter.toml"
bash "$scripts_dir/install.sh" --list >"$output"
grep -Fqx 'internal_documenter' "$output" || fail 'Inventory omitted internal documenter'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$internal_skills" --agents-target "$internal_agents" \
    --agent internal_documenter --prefix sample --dry-run >"$output"
[[ ! -e "$internal_skills" && ! -e "$internal_agents" ]] || fail 'Internal documenter preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$internal_skills" --agents-target "$internal_agents" \
    --agent internal_documenter --prefix sample >"$output"
internal_installed="$internal_agents/sample_internal_documenter.toml"
grep -Fqx 'name = "sample_internal_documenter"' "$internal_installed" || fail 'Incorrect internal documenter identity'
diff -u <(tail -n +2 "$internal_source") <(without_model_settings "$internal_installed" | tail -n +2) || fail 'Internal documenter instructions changed during install'
[[ ! -e "$internal_agents/sample_agent_documenter.toml" && ! -e "$internal_skills/workflow-youtrack" ]] || fail 'Internal documenter selection installed unrelated components'
for skill in ticket-writing workflow-pr workflow-commit; do
    diff -qr "$source_dir/$skill" "$internal_skills/$skill" >/dev/null || fail 'Missing internal documenter dependency'
done
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$internal_skills" --agents-target "$internal_agents" \
    --agent internal_documenter --prefix sample >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Repeat internal documenter install changed files'
sed -e 's/role.documenter=none/role.documenter=agent_documenter,internal_documenter/' \
    -e 's/stages=code,test,commit,verify_ticket,publish_pr/stages=code,test,commit,verify_ticket,documentation,publish_pr/' \
    "$scratch/valid-project-config" > "$project_target/.agent-workflow"
printf '\nroute.documenter.agents=agent_documenter\nroute.documenter.internal=internal_documenter\n' >> "$project_target/.agent-workflow"
project_run
for agent in agent_documenter internal_documenter; do
    [[ -f "$project_target/.codex/agents/sample_$agent.toml" ]] || fail 'Project audience route did not install documenter'
done
project_run
[[ "$(grep -c '^unchanged ' "$output")" == 10 ]] || fail 'Audience documentation dependencies were not deduplicated'
echo 'PASS: internal documenter selection, prefix, unchanged instructions, dependencies, and separate agents/internal project routes'

# User guides have their own agent and audience route.
user_skills="$scratch/user-documenter/skills"
user_agents="$scratch/user-documenter/agents"
user_source="$scripts_dir/../agents/user_documenter.toml"
bash "$scripts_dir/install.sh" --list >"$output"
grep -Fqx 'user_documenter' "$output" || fail 'Inventory omitted user documenter'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$user_skills" --agents-target "$user_agents" \
    --agent user_documenter --prefix sample --dry-run >"$output"
[[ ! -e "$user_skills" && ! -e "$user_agents" ]] || fail 'User documenter preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$user_skills" --agents-target "$user_agents" \
    --agent user_documenter --prefix sample >"$output"
user_installed="$user_agents/sample_user_documenter.toml"
grep -Fqx 'name = "sample_user_documenter"' "$user_installed" || fail 'Incorrect user documenter identity'
diff -u <(tail -n +2 "$user_source") <(without_model_settings "$user_installed" | tail -n +2) || fail 'User documenter instructions changed during install'
[[ ! -e "$user_agents/sample_internal_documenter.toml" && ! -e "$user_skills/workflow-youtrack" ]] || fail 'User documenter selection installed unrelated components'
for skill in ticket-writing workflow-pr workflow-commit; do
    diff -qr "$source_dir/$skill" "$user_skills/$skill" >/dev/null || fail 'Missing user documenter dependency'
done
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$user_skills" --agents-target "$user_agents" \
    --agent user_documenter --prefix sample >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Repeat user documenter install changed files'
sed -e 's/role.documenter=none/role.documenter=agent_documenter,internal_documenter,user_documenter/' \
    -e 's/stages=code,test,commit,verify_ticket,publish_pr/stages=code,test,commit,verify_ticket,documentation,publish_pr/' \
    "$scratch/valid-project-config" > "$project_target/.agent-workflow"
printf '\nroute.documenter.agents=agent_documenter\nroute.documenter.internal=internal_documenter\nroute.documenter.users=user_documenter\n' >> "$project_target/.agent-workflow"
project_run
for agent in agent_documenter internal_documenter user_documenter; do
    [[ -f "$project_target/.codex/agents/sample_$agent.toml" ]] || fail 'Project audience route did not install documenter'
done
project_run
[[ "$(grep -c '^unchanged ' "$output")" == 11 ]] || fail 'Three documentation audiences were not deduplicated'
echo 'PASS: user documenter selection, prefix, unchanged instructions, dependencies, and all three audience routes'
# Release assessment is optional, project-routed, and pulls its explicit YouTrack skill.
release_agent_skills="$scratch/release-agent/skills"
release_agent_target="$scratch/release-agent/agents"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$release_agent_skills" --agents-target "$release_agent_target" \
    --agent release_assessor --prefix sample --dry-run >"$output"
[[ ! -e "$release_agent_skills" && ! -e "$release_agent_target" ]] || fail 'Release agent preview wrote files'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$release_agent_skills" --agents-target "$release_agent_target" \
    --agent release_assessor --prefix sample >"$output"
grep -Fqx 'name = "sample_release_assessor"' "$release_agent_target/sample_release_assessor.toml" || fail 'Release agent identity was not prefixed'
diff -u <(tail -n +2 "$scripts_dir/../agents/release_assessor.toml") \
    <(without_model_settings "$release_agent_target/sample_release_assessor.toml" | tail -n +2) || fail 'Release agent instructions changed during install'
for skill in workflow-release workflow-youtrack ticket-writing; do
    diff -qr "$source_dir/$skill" "$release_agent_skills/$skill" >/dev/null || fail 'Release agent omitted or changed dependency'
done
[[ ! -e "$release_agent_skills/workflow-pr" && ! -e "$release_agent_target/sample_workflow_coordinator.toml" ]] || fail 'Release agent installed unrelated delivery components'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --target "$release_agent_skills" --agents-target "$release_agent_target" \
    --agent release_assessor --prefix sample >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 4 ]] || fail 'Release agent repeat install changed components'
release_project="$scratch/release-project"
mkdir -p "$release_project"
printf '# Release assessment fixture\n' > "$release_project/AGENTS.md"
cat > "$release_project/.agent-workflow" <<'CONFIG'
prefix=sample
role.coordinator=workflow_coordinator
role.releaser=none
required_roles=coordinator
stages=check_release
CONFIG
release_status=0
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$release_project" >"$output" 2>&1 || release_status=$?
[[ "$release_status" == 2 ]] || fail 'Release check accepted missing releaser'
[[ ! -e "$release_project/.codex" && ! -e "$release_project/.agents" ]] || fail 'Missing release role rejection wrote components'
sed 's/role.releaser=none/role.releaser=release_assessor/' "$release_project/.agent-workflow" > "$scratch/release-valid-config"
cp "$scratch/release-valid-config" "$release_project/.agent-workflow"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$release_project" --dry-run >"$output"
[[ ! -e "$release_project/.codex" && ! -e "$release_project/.agents" ]] || fail 'Release project preview wrote components'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$release_project" >"$output"
[[ -f "$release_project/.codex/agents/sample_workflow_coordinator.toml" && -f "$release_project/.codex/agents/sample_release_assessor.toml" ]] || fail 'Project release role missing'
[[ ! -e "$release_project/.codex/agents/sample_typescript_backend_coder.toml" ]] || fail 'Assessment-only project installed a coder'
for skill in workflow-release workflow-youtrack ticket-writing workflow-pr workflow-commit; do
    [[ -f "$release_project/.agents/skills/$skill/SKILL.md" ]] || fail 'Release project dependency missing'
done
cmp -s "$scratch/release-valid-config" "$release_project/.agent-workflow" || fail 'Release installation rewrote project config'
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$release_project" >"$output"
[[ "$(grep -c '^unchanged ' "$output")" == 7 ]] || fail 'Release project repeat install changed components'
echo 'PASS: release assessor prefix, instructions, dependencies, repeat install, missing-role preflight, and assessment-only project setup'
sprint_project="$scratch/sprint-project"
mkdir -p "$sprint_project"
echo "# Sprint fixture" >"$sprint_project/AGENTS.md"
sed "s/^role.coder=none$/role.coder=typescript_backend_coder/" "$scripts_dir/../templates/project.agent-workflow" >"$sprint_project/.agent-workflow"
if bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --workflow sprint --dry-run >"$output" 2>&1; then fail "Sprint override accepted for ticket project"; fi
sed 's/^workflow=ticket$/workflow=sprint/' "$sprint_project/.agent-workflow" >"$scratch/sprint-with-ticket-stages"
cp "$scratch/sprint-with-ticket-stages" "$sprint_project/.agent-workflow"
if bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --dry-run >"$output" 2>&1; then fail "Sprint accepted ticket publication stage"; fi
sed 's/^stages=code,test,commit,verify_ticket,publish_pr$/stages=code,test,commit,verify_ticket/' "$scratch/sprint-with-ticket-stages" >"$sprint_project/.agent-workflow"
cp "$sprint_project/.agent-workflow" "$scratch/sprint-config"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --workflow sprint --dry-run >"$output"
grep -q 'project_sprint_coordinator.toml' "$output" || fail "Sprint preview omitted coordinator"
[[ ! -e "$sprint_project/.codex" && ! -e "$sprint_project/.agents" ]] || fail "Sprint preview wrote files"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --workflow sprint >"$output"
cmp -s "$scratch/sprint-config" "$sprint_project/.agent-workflow" || fail "Sprint selection rewrote project configuration"
grep -Fqx 'name = "project_sprint_coordinator"' "$sprint_project/.codex/agents/project_sprint_coordinator.toml" || fail "Sprint agent identity was not prefixed"
for skill in workflow-youtrack ticket-writing workflow-pr workflow-commit; do
    [[ -f "$sprint_project/.agents/skills/$skill/SKILL.md" ]] || fail "Sprint skill missing: $skill"
done
[[ ! -e "$sprint_project/.agents/skills/workflow-release" ]] || fail "Sprint installation selected release publication"
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --workflow sprint >"$output"
if grep -q "^installed " "$output"; then fail "Sprint repeat install wrote files"; fi
echo "role.sprint=sprint_coordinator" >>"$sprint_project/.agent-workflow"
if bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --workflow ticket --dry-run >"$output" 2>&1; then fail "Ticket override accepted for sprint project"; fi
bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --dry-run >"$output"
grep -q 'project_sprint_coordinator.toml' "$output" || fail "Configured sprint role was ignored"
if bash "$scripts_dir/install.sh" --platforms=chat-gpt --workflow sprint --dry-run >"$output" 2>&1; then fail "Sprint selection accepted without a project"; fi
if bash "$scripts_dir/install.sh" --platforms=chat-gpt --project "$sprint_project" --workflow unknown --dry-run >"$output" 2>&1; then fail "Unknown workflow accepted"; fi
echo "PASS: workflow selection, sprint preview, dependencies, repeat install, and configured opt-in"

platform_project="$scratch/platform project"
mkdir -p "$platform_project"
touch "$platform_project/AGENTS.md"
cat > "$platform_project/.agent-workflow" <<'CONFIG'
prefix=demo
role.planner=roadmap_design
required_roles=planner
stages=verify_ticket
CONFIG
platform_install() {
    bash "$scripts_dir/install.sh" --project "$platform_project" "$@" >"$output"
}
missing_code=0
platform_install --dry-run 2>"$scratch/platform-error" || missing_code=$?
[[ "$missing_code" == 2 ]] || fail 'Missing platform flag accepted'
grep -Fq -- '--platforms is required' "$scratch/platform-error" || fail 'Missing platform error is unclear'
[[ ! -e "$platform_project/.claude" && ! -e "$platform_project/.codex" && ! -e "$platform_project/.agents" ]] || fail 'Missing platform selection wrote files'
bash "$scripts_dir/install.sh" --help >"$output"
platform_install --platforms=claude,chat-gpt --dry-run
grep -Fq 'demo-roadmap-design.md (model: opus)' "$output" || fail 'Claude preview omitted model defaults'
grep -Fq 'demo_roadmap_design.toml (model: gpt-6.3-astra, effort: medium)' "$output" || fail 'Codex preview omitted model defaults'
[[ ! -e "$platform_project/.claude" && ! -e "$platform_project/.codex" && ! -e "$platform_project/.agents" ]] || fail 'Multi-platform preview wrote files'
platform_install --platforms=claude
claude_agent="$platform_project/.claude/agents/demo-roadmap-design.md"
grep -Fqx 'name: demo-roadmap-design' "$claude_agent" || fail 'Claude agent name is incorrect'
grep -Fqx 'model: opus' "$claude_agent" || fail 'Claude planner model is incorrect'
grep -Fqx '# Roadmap Design Agent' "$claude_agent" || fail 'Claude agent lost its prompt'
[[ -f "$platform_project/.claude/skills/workflow-commit/SKILL.md" ]] || fail 'Claude transitive skill is missing'
[[ ! -e "$platform_project/.codex" && ! -e "$platform_project/.agents" ]] || fail 'Claude selection wrote ChatGPT files'
platform_install --platforms=claude,chat-gpt
chatgpt_agent="$platform_project/.codex/agents/demo_roadmap_design.toml"
grep -Fqx 'name = "demo_roadmap_design"' "$chatgpt_agent" || fail 'ChatGPT agent is missing or malformed'
grep -Fqx 'model = "gpt-6.3-astra"' "$chatgpt_agent" || fail 'Codex planner model is incorrect'
grep -Fqx 'model_reasoning_effort = "medium"' "$chatgpt_agent" || fail 'Codex planner effort is incorrect'
[[ -f "$platform_project/.agents/skills/workflow-commit/SKILL.md" ]] || fail 'ChatGPT transitive skill is missing'
platform_install --platforms=chat-gpt,claude
! grep -q '^installed ' "$output" || fail 'Repeated platform install changed files'
printf '\nlocal edit\n' >> "$claude_agent"
printf '\nlocal edit\n' >> "$chatgpt_agent"
platform_install --platforms=claude,chat-gpt --force
! grep -q 'local edit' "$claude_agent" "$chatgpt_agent" || fail 'Combined forced update did not update both agents'
[[ ! -e "$platform_project/.claude/agents/demo_roadmap_design.toml" ]] || fail 'Claude received a TOML agent'
invalid_code=0
platform_install --platforms=claude,unknown 2>/dev/null || invalid_code=$?
[[ "$invalid_code" == 2 ]] || fail 'Invalid platform accepted'

conflict_project="$scratch/platform conflict"
mkdir -p "$conflict_project/.claude/agents"
cp "$platform_project/AGENTS.md" "$platform_project/.agent-workflow" "$conflict_project/"
printf 'local Claude agent\n' > "$conflict_project/.claude/agents/demo-roadmap-design.md"
conflict_code=0
bash "$scripts_dir/install.sh" --project "$conflict_project" --platforms=claude,chat-gpt >"$output" 2>&1 || conflict_code=$?
[[ "$conflict_code" == 2 && ! -e "$conflict_project/.codex" && ! -e "$conflict_project/.agents" ]] || fail 'Claude conflict did not abort ChatGPT installation'
grep -Fqx 'local Claude agent' "$conflict_project/.claude/agents/demo-roadmap-design.md" || fail 'Claude conflict changed the local agent'
echo 'PASS: platform selection, native agent formats, shared skills, idempotence, forced updates, and cross-platform preflight'

all_claude_agents="$scratch/all-claude-agents"
all_codex_agents="$scratch/all-codex-agents"
model_matrix="$scripts_dir/../config/agent-models.ndjson"
bash "$agent_installer" --platform claude --target "$all_claude_agents" >"$output"
bash "$agent_installer" --platform chat-gpt --target "$all_codex_agents" >"$output"
while IFS=$'\t' read -r name claude_model codex_model effort; do
    [[ -f "$scripts_dir/../agents/$name.toml" ]] || fail "Model matrix contains an unknown agent: $name"
    grep -Fqx "model: $claude_model" "$all_claude_agents/${name//_/-}.md" || fail "Incorrect Claude model for $name"
    grep -Fqx "model = \"$codex_model\"" "$all_codex_agents/$name.toml" || fail "Incorrect Codex model for $name"
    grep -Fqx "model_reasoning_effort = \"$effort\"" "$all_codex_agents/$name.toml" || fail "Incorrect Codex effort for $name"
done < <(jq -r '[.agent, .claude.model, ."chat-gpt".model, ."chat-gpt".reasoning_effort] | @tsv' "$model_matrix")
grep -Fqx 'model: sonnet' "$all_claude_agents/typescript-backend-coder.md" || fail 'Claude coder must default to Sonnet'
grep -Fqx 'model = "gpt-6.2-sol"' "$all_codex_agents/typescript_backend_coder.toml" || fail 'Codex coder must default to Sol'

invalid_model_project="$scratch/invalid-model-project"
mkdir -p "$invalid_model_project"
cp "$platform_project/AGENTS.md" "$platform_project/.agent-workflow" "$invalid_model_project/"
fixture_matrix="$fixture_repo/config/agent-models.ndjson"
matrix_without_planner="$(jq -c 'select(.agent != "roadmap_design")' "$fixture_matrix")"
planner_record="$(jq -c 'select(.agent == "roadmap_design")' "$fixture_matrix")"
check_model_rejection() {
    local status=0
    bash "$fixture_repo/scripts/install.sh" --project "$invalid_model_project" --platforms=chat-gpt,claude >"$output" 2>&1 || status=$?
    [[ "$status" == 2 ]] || { cat "$output" >&2; fail 'Invalid model defaults were accepted'; }
    grep -Fq 'agent-models.ndjson' "$output" || fail 'Model error did not identify the matrix'
    [[ ! -e "$invalid_model_project/.codex" && ! -e "$invalid_model_project/.claude" && ! -e "$invalid_model_project/.agents" ]] || fail 'Invalid model defaults allowed partial installation'
}
rm -- "$fixture_matrix"
check_model_rejection
printf '%s\n' "$matrix_without_planner" >"$fixture_matrix"
check_model_rejection
for invalid_record in \
    '{bad json' \
    '{"agent":"roadmap_design","claude":{"model":null},"chat-gpt":{"model":"gpt-6.3-astra","reasoning_effort":"medium"}}' \
    '{"agent":"roadmap_design","claude":{"model":"opus"},"chat-gpt":{"model":"gpt-6.3-astra"}}' \
    "$planner_record"$'\n'"$planner_record"; do
    printf '%s\n' "$matrix_without_planner" "$invalid_record" >"$fixture_matrix"
    check_model_rejection
done
echo 'PASS: model defaults for all agents and preflight rejection of missing or malformed NDJSON'
echo 'All installer checks passed.'
