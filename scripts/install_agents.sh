#!/usr/bin/env bash
# Install selected agent definitions with optional project-specific names.
set -euo pipefail
scripts_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
source_dir="$(cd -- "$scripts_dir/../agents" && pwd -P)"
model_file="$scripts_dir/../config/agent-models.ndjson"
target=''
platform=chat-gpt
dry_run=false
force=false
prefix=''
selected=()
fail() { echo "$*" >&2; exit 2; }
usage() { echo 'Usage: scripts/install_agents.sh [--platform chat-gpt|claude] [--agent NAME ...] [--prefix PROJECT] [--dry-run] [--force] [--target DIRECTORY] [--list]'; }
canonical_dir() (
    local path="$1" parent leaf
    if [[ -d "$path" ]]; then
        cd -- "$path" && pwd -P
    else
        [[ ! -e "$path" && ! -L "$path" ]] || return 1
        parent="$(canonical_dir "$(dirname -- "$path")")" || return 1
        leaf="$(basename -- "$path")"
        case "$leaf" in
            .) echo "$parent" ;;
            ..) dirname -- "$parent" ;;
            *) echo "${parent%/}/$leaf" ;;
        esac
    fi
)
while (( $# )); do
    case "$1" in
        --dry-run) dry_run=true; shift ;;
        --force) force=true; shift ;;
        --target|--agent|--prefix|--platform)
            (( $# >= 2 )) && [[ -n "$2" && "$2" != --* ]] || fail "$1 requires a value"
            case "$1" in
                --target) target="$2" ;;
                --agent) selected+=("$2") ;;
                --prefix) prefix="$2" ;;
                --platform) platform="$2" ;;
            esac
            shift 2 ;;
        --list)
            for source in "$source_dir"/*.toml; do
                [[ -f "$source" ]] && basename -- "$source" .toml
            done
            exit 0 ;;
        --help|-h) usage; exit 0 ;;
        *) fail "Unknown argument: $1" ;;
    esac
done
case "$platform" in
    chat-gpt) extension=toml; target="${target:-${CODEX_HOME:-$HOME/.codex}/agents}" ;;
    claude) extension=md; target="${target:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents}" ;;
    *) fail "Unknown platform: $platform" ;;
esac
[[ -z "$prefix" || "$prefix" =~ ^[a-z][a-z0-9_]*$ ]] || fail 'Prefix must start with a lowercase letter and contain only lowercase letters, digits, or underscores'
if (( ${#selected[@]} == 0 )); then
    for source in "$source_dir"/*.toml; do
        [[ -f "$source" ]] && selected+=("$(basename -- "$source" .toml)")
    done
fi
(( ${#selected[@]} )) || fail 'No agent definitions found'
command -v jq >/dev/null 2>&1 || fail 'jq is required to install agent model defaults'
ordered=()
while IFS= read -r name; do ordered+=("$name"); done < <(printf '%s\n' "${selected[@]}" | LC_ALL=C sort -u)
selected=("${ordered[@]}")
target="$(canonical_dir "$target")" || fail 'Target must resolve to a directory'
home_dir="$(cd -- "$HOME" && pwd -P)"
[[ "$target" != / && "$target" != "$home_dir" ]] || fail 'Refusing root or home as an agents directory'
case "$target/" in "$source_dir/"*) fail 'Target overlaps agent sources' ;; esac
case "$source_dir/" in "$target/"*) fail 'Target overlaps agent sources' ;; esac

# Read one record per line and validate both platforms before rendering any agent.
read_model_settings() {
    jq -Rser --arg platform "$platform" '
        def agent_name:
            if type == "string" and test("\\A[a-z][a-z0-9_]*\\z") then .
            else error("Expected an agent source name")
            end;
        def identifier:
            if type == "string" and test("\\A[a-z][a-z0-9._-]*\\z") then .
            else error("Expected a model identifier")
            end;
        def effort:
            if type == "string" and test("\\A[a-z]+\\z") then .
            else error("Expected a Codex reasoning effort")
            end;
        rtrimstr("\n")
        | split("\n")
        | map(fromjson | {
            agent: (.agent | agent_name),
            claude: [(.claude.model | identifier), ""],
            "chat-gpt": [(.["chat-gpt"].model | identifier),
                         (.["chat-gpt"].reasoning_effort | effort)]
          })
        | group_by(.agent)[]
        | if length == 1 then .[0]
          else error("Duplicate model defaults for " + .[0].agent)
          end
        | ([.agent] + .[$platform]) | @tsv
    ' "$model_file"
}
[[ -f "$model_file" ]] || fail "Missing agent model defaults: $model_file"
model_settings="$(read_model_settings)" || fail "Invalid agent model defaults: $model_file"

# Render the platform metadata from the shared definition.
render() {
    local source="$1" installed_name="$2" model="$3" effort="$4"
    if [[ "$platform" == claude ]]; then
        awk -v identity="$installed_name" -v model="$model" '
            BEGIN { print "---"; print "name: " identity; print "model: " model }
            /^description = / && !body { sub(/^description = /, "description: "); print; next }
            !body && /^developer_instructions = / {
                print "---\n"
                print "Read the consuming project AGENTS.md before applying this workflow. In Claude Code, resolve installed workflow agent names by replacing underscores with hyphens. Use the configured Claude tools and connections for workflow actions.\n"
                body = 1
                next
            }
            body { if (pending) print previous; previous = $0; pending = 1 }
        ' "$source"
        return
    fi
    awk -v identity="$installed_name" -v model="$model" -v effort="$effort" '
        NR == 1 && /^name = / { print "name = \"" identity "\""; next }
        /^developer_instructions = / && !body {
            print "model = \"" model "\""
            print "model_reasoning_effort = \"" effort "\""
            body = 1
        }
        { print }
    ' "$source"
}
installed_names=()
models=()
efforts=()
for name in "${selected[@]}"; do
    [[ "$name" =~ ^[a-z][a-z0-9_]*$ && -f "$source_dir/$name.toml" ]] || fail "Unknown agent: $name"
    source="$source_dir/$name.toml"
    grep -Fqx "name = \"$name\"" "$source" || fail "Invalid agent identity: $source"
    grep -Eq '^description = ".+"$' "$source" || fail "Missing description: $source"
    grep -Fqx "developer_instructions = '''" "$source" || fail "Missing instructions: $source"
    [[ "$(tail -n 1 "$source")" == "'''" ]] || fail "Unclosed instructions: $source"
    settings="$(awk -F '\t' -v agent="$name" '$1 == agent { print $2 "\t" $3 }' <<< "$model_settings")"
    [[ -n "$settings" ]] || fail "Missing model defaults for $name in $model_file"
    IFS=$'\t' read -r model effort <<< "$settings"
    models+=("$model")
    efforts+=("$effort")
    installed_name="${prefix:+${prefix}_}$name"
    if [[ "$platform" == claude ]]; then installed_name="${installed_name//_/-}"; fi
    installed_names+=("$installed_name")
    destination="$target/$installed_name.$extension"
    [[ ! -L "$destination" ]] || fail "Refusing symlink: $destination"
    [[ ! -e "$destination" || -f "$destination" ]] || fail "Refusing non-file: $destination"
    if [[ -e "$destination" ]] && ! cmp -s <(render "$source" "$installed_name" "$model" "$effort") "$destination"; then
        [[ "$force" == true ]] || fail "Differing installed agent: $destination. Review before using --force."
    fi
done
stage=''
trap 'if [[ -n "$stage" ]]; then rm -f -- "$stage"; fi' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
for ((index=0; index<${#selected[@]}; index++)); do
    name="${selected[$index]}"
    installed_name="${installed_names[$index]}"
    model="${models[$index]}"
    effort="${efforts[$index]}"
    source="$source_dir/$name.toml"
    destination="$target/$installed_name.$extension"
    if [[ -f "$destination" ]] && cmp -s <(render "$source" "$installed_name" "$model" "$effort") "$destination"; then
        echo "unchanged $destination (model: $model${effort:+, effort: $effort})"
    elif [[ "$dry_run" == true ]]; then
        echo "would install $destination (model: $model${effort:+, effort: $effort})"
    else
        mkdir -p -- "$target"
        stage="$(mktemp "$target/.agent-workflows.XXXXXX")"
        render "$source" "$installed_name" "$model" "$effort" > "$stage"
        chmod 0644 "$stage"
        mv -f -- "$stage" "$destination"
        stage=''
        echo "installed $destination"
    fi
done
if [[ "$dry_run" == true ]]; then
    echo 'Dry run complete; no files written.'
else
    echo 'Agent installation complete.'
fi
