#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"
ADAPTERS_DIR="${REPO_ROOT}/adapters"
ASSETS_MANIFEST="${REPO_ROOT}/manifest/assets.json"
# Non-whitespace ASCII Unit Separator so Bash `read` never collapses empty fields.
SEP=$'\x1f'

HELP="Portable agent ecosystem installer for macOS and Linux (Bash, dry-run safe)

Usage:
  ./scripts/install.sh --help
  ./scripts/install.sh --dry-run --agent all --scope global
  ./scripts/install.sh --dry-run --agent all --scope local --project ./example-project
  ./scripts/install.sh --dry-run --global-agent opencode,codex --local-agent cursor,antigravity --project ./example-project

Options:
  --agent <ids|all>           Select agents for the requested scope(s).
  --scope <global|local|both> Install scope; default is both.
  --global-agent <ids|all>    Explicit global-scope agent selection.
  --local-agent <ids|all>     Explicit local-scope agent selection.
  --project <path>            Project root for local scope; default is cwd.
  --dry-run                   Print the plan only; never write or back up.
  --force                     Back up and overwrite changed existing files; unchanged files are skipped.
  --help, -h                  Show this message.

With no selection flags and an interactive terminal, a chooser is shown.
Existing changed files are skipped by default without writing backups; use
--force to back up and overwrite them. Credential-bearing service configuration
and package directories are excluded before any source read, scan, log, output,
or copy. DCM is copied directly from the canonical source tree; no package
manager or runtime download is performed."

die() {
  printf 'Installer error: %s\n' "$1" >&2
  exit 1
}

to_lower() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

join_by() {
  local sep="$1"
  shift
  local out="" item
  for item in "$@"; do
    if [[ -n "$out" ]]; then
      out="${out}${sep}${item}"
    else
      out="$item"
    fi
  done
  printf '%s' "$out"
}

# Detect JSON reader: prefer jq, fall back to python3 (standard on macOS/Linux).
JSON_TOOL=""
if command -v jq >/dev/null 2>&1; then
  JSON_TOOL="jq"
elif command -v python3 >/dev/null 2>&1; then
  JSON_TOOL="python3"
else
  die "Either 'jq' or 'python3' is required to parse JSON manifests."
fi

read_exclusions() {
  if [[ "$JSON_TOOL" == "jq" ]]; then
    jq -r '.exclusions[]?.pattern' "$ASSETS_MANIFEST"
  else
    python3 - "$ASSETS_MANIFEST" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
for entry in data.get("exclusions", []):
    pat = entry.get("pattern")
    if pat:
        print(pat)
PY
  fi
}

read_manifest_meta() {
  local manifest_path="$1"
  if [[ "$JSON_TOOL" == "jq" ]]; then
    jq -r 'if (.id and .scopes) then [.id, ((.surfaces // []) | join(", "))] | join("\u001f") else empty end' "$manifest_path"
  else
    python3 - "$manifest_path" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
if data.get("id") and data.get("scopes"):
    surfaces = ", ".join(data.get("surfaces") or [])
    print(f"{data['id']}\x1f{surfaces}")
PY
  fi
}

read_scope_root() {
  local manifest_path="$1"
  local scope="$2"
  if [[ "$JSON_TOOL" == "jq" ]]; then
    jq -r --arg sc "$scope" '
      .scopes[$sc].root // empty |
      if .variable then ["variable", .variable, ((.fallback // []) | join("/"))] | join("\u001f")
      elif .homeRelative then ["homeRelative", (.homeRelative | join("/")), ""] | join("\u001f")
      elif has("projectRelative") then ["projectRelative", (.projectRelative | tostring), ""] | join("\u001f")
      else ["unsupported", "", ""] | join("\u001f")
      end
    ' "$manifest_path"
  else
    python3 - "$manifest_path" "$scope" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
sc = (data.get("scopes") or {}).get(sys.argv[2]) or {}
root = sc.get("root")
if not root:
    sys.exit(0)
if root.get("variable"):
    fb = "/".join(root.get("fallback") or [])
    print(f"variable\x1f{root['variable']}\x1f{fb}")
elif root.get("homeRelative"):
    hr = "/".join(root["homeRelative"])
    print(f"homeRelative\x1f{hr}\x1f")
elif "projectRelative" in root:
    print(f"projectRelative\x1f{root['projectRelative']}\x1f")
else:
    print("unsupported\x1f\x1f")
PY
  fi
}

read_scope_components() {
  local manifest_path="$1"
  local scope="$2"
  if [[ "$JSON_TOOL" == "jq" ]]; then
    jq -r --arg sc "$scope" '
      .scopes[$sc].components[]? |
      [
        (.id // ""),
        (if (.source | type) == "array" then (.source | join("|")) else (.source | tostring) end),
        (.destination // ""),
        (.transform // "copy"),
        (.trigger // "")
      ] | join("\u001f")
    ' "$manifest_path"
  else
    python3 - "$manifest_path" "$scope" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
sc = (data.get("scopes") or {}).get(sys.argv[2]) or {}
for c in sc.get("components") or []:
    src = c.get("source")
    if isinstance(src, list):
        src_s = "|".join(str(x) for x in src)
    else:
        src_s = str(src or "")
    print("\x1f".join([
        str(c.get("id") or ""),
        src_s,
        str(c.get("destination") or ""),
        str(c.get("transform") or "copy"),
        str(c.get("trigger") or ""),
    ]))
PY
  fi
}

# Normalize a path without requiring the target to exist yet.
normalize_path() {
  local raw="$1"
  if [[ "$raw" != /* ]]; then
    raw="${PWD}/${raw}"
  fi
  awk -v p="$raw" 'BEGIN {
    n = split(p, parts, "/")
    out_n = 0
    for (i = 1; i <= n; i++) {
      seg = parts[i]
      if (seg == "" || seg == ".") continue
      if (seg == "..") {
        if (out_n > 0) out_n--
      } else {
        out[++out_n] = seg
      }
    }
    res = ""
    for (i = 1; i <= out_n; i++) res = res "/" out[i]
    if (res == "") res = "/"
    print res
  }'
}

assert_inside() {
  local parent child label allow_equal
  parent="$(normalize_path "$1")"
  child="$(normalize_path "$2")"
  label="$3"
  allow_equal="${4:-0}"
  if [[ "$child" == "$parent" ]]; then
    if [[ "$allow_equal" == "1" ]]; then
      return 0
    fi
    die "${label} escapes its allowed root."
  fi
  if [[ "$parent" == "/" ]]; then
    return 0
  fi
  case "$child" in
    "${parent}/"*) return 0 ;;
    *) die "${label} escapes its allowed root." ;;
  esac
}

EXCLUSION_PATTERNS=()
EXCLUDED_LOG=()

is_excluded() {
  local normalized pat
  if [[ ${#EXCLUSION_PATTERNS[@]} -eq 0 ]]; then
    return 1
  fi
  normalized="$(to_lower "${1//\\//}")"
  for pat in "${EXCLUSION_PATTERNS[@]}"; do
    if printf '%s\n' "$normalized" | grep -iEq -- "$pat" 2>/dev/null; then
      return 0
    fi
  done
  return 1
}

resolve_root() {
  local kind="$1" val1="$2" val2="$3" project_root="$4"
  RESOLVED_PATH=""
  RESOLVED_LABEL=""
  if [[ "$kind" == "variable" ]]; then
    local env_val=""
    env_val="${!val1-}"
    if [[ -n "$(trim "$env_val")" ]]; then
      RESOLVED_PATH="$(normalize_path "$env_val")"
      RESOLVED_LABEL="<${val1}>"
      return 0
    fi
    if [[ "$val1" == "OPENCODE_CONFIG_HOME" && -n "$(trim "${XDG_CONFIG_HOME:-}")" ]]; then
      RESOLVED_PATH="$(normalize_path "${XDG_CONFIG_HOME}/opencode")"
      RESOLVED_LABEL="<XDG_CONFIG_HOME>/opencode"
      return 0
    fi
    local fb="${val2}"
    fb="${fb/#HOME/$HOME}"
    RESOLVED_PATH="$(normalize_path "$fb")"
    RESOLVED_LABEL="<${val1}>"
    return 0
  elif [[ "$kind" == "homeRelative" ]]; then
    RESOLVED_PATH="$(normalize_path "${HOME}/${val1}")"
    RESOLVED_LABEL="<HOME>/${val1}"
    return 0
  elif [[ "$kind" == "projectRelative" ]]; then
    if [[ -z "$val1" || "$val1" == "." ]]; then
      RESOLVED_PATH="$(normalize_path "$project_root")"
      RESOLVED_LABEL="<PROJECT_ROOT>"
    else
      RESOLVED_PATH="$(normalize_path "${project_root}/${val1}")"
      RESOLVED_LABEL="<PROJECT_ROOT>/${val1}"
    fi
    return 0
  fi
  die "Adapter root descriptor is unsupported."
}

# Collect files under a logical source into out_file (abs SEP rel SEP base).
collect_source_files() {
  local logical_source="$1" out_file="$2"
  if is_excluded "$logical_source"; then
    EXCLUDED_LOG+=("$logical_source")
    return 0
  fi
  local source_path
  source_path="$(normalize_path "${REPO_ROOT}/${logical_source}")"
  assert_inside "$REPO_ROOT" "$source_path" "Source ${logical_source}" 0
  if [[ ! -e "$source_path" ]]; then
    die "Source path not found: ${logical_source}"
  fi
  if [[ -f "$source_path" ]]; then
    printf '%s%s%s%s%s\n' "$source_path" "$SEP" "" "$SEP" "$logical_source" >> "$out_file"
    return 0
  fi
  if [[ ! -d "$source_path" ]]; then
    return 0
  fi

  local abs rel full_logical base_name
  while IFS= read -r abs; do
    base_name="$(basename "$abs")"
    [[ "$base_name" == ".gitkeep" ]] && continue
    rel="${abs#"${source_path}/"}"
    full_logical="${logical_source}/${rel}"
    if is_excluded "$full_logical"; then
      EXCLUDED_LOG+=("$full_logical")
      continue
    fi
    printf '%s%s%s%s%s\n' "$abs" "$SEP" "$rel" "$SEP" "$logical_source" >> "$out_file"
  done < <(find "$source_path" -type f | LC_ALL=C sort)
}

render_combined_instructions() {
  local sources_pipe="$1" style="$2" trigger="$3" out_file="$4"
  [[ -n "$sources_pipe" ]] || return 1
  local tmp_list
  tmp_list="$(mktemp)"
  local IFS_SAVED="$IFS"
  IFS='|'
  local src_arr=()
  read -r -a src_arr <<< "$sources_pipe"
  IFS="$IFS_SAVED"

  if [[ ${#src_arr[@]} -eq 0 ]]; then
    rm -f "$tmp_list"
    return 1
  fi

  local body_file
  body_file="$(mktemp)"
  local count=0
  local src abs rel base
  for src in "${src_arr[@]}"; do
    : > "$tmp_list"
    collect_source_files "$src" "$tmp_list"
    while IFS="$SEP" read -r abs rel base; do
      local check_name="${rel:-$abs}"
      case "$(to_lower "$check_name")" in
        *.md) ;;
        *) continue ;;
      esac
      if [[ "$count" -gt 0 ]]; then
        printf '\n\n' >> "$body_file"
      fi
      # Normalize CRLF and trim leading/trailing blank lines cleanly.
      awk '{ sub(/\r$/, ""); lines[NR] = $0 } END {
        s = 1; while (s <= NR && lines[s] ~ /^[[:space:]]*$/) s++
        e = NR; while (e >= s && lines[e] ~ /^[[:space:]]*$/) e--
        for (i = s; i <= e; i++) {
          printf "%s", lines[i]
          if (i < e) printf "\n"
        }
      }' "$abs" >> "$body_file"
      count=$((count + 1))
    done < "$tmp_list"
  done
  rm -f "$tmp_list"

  if [[ "$count" -eq 0 ]]; then
    rm -f "$body_file"
    return 1
  fi

  if [[ "$style" == "cursor" ]]; then
    {
      printf -- '---\ndescription: Portable agent ecosystem instructions\nalwaysApply: true\n---\n\n'
      cat "$body_file"
      printf '\n'
    } > "$out_file"
  elif [[ "$style" == "antigravity" ]]; then
    local rule_trigger="${trigger:-always_on}"
    {
      printf -- '---\ntrigger: %s\ndescription: Portable agent ecosystem instructions\n---\n\n' "$rule_trigger"
      cat "$body_file"
      printf '\n'
    } > "$out_file"
  else
    {
      printf '# Portable Agent Ecosystem Instructions\n\n'
      cat "$body_file"
      printf '\n'
    } > "$out_file"
  fi
  rm -f "$body_file"
  return 0
}

render_opencode_config() {
  local src_path="$1" out_file="$2" oc_home="$3" proj_root="$4"
  awk -v oc="$oc_home" -v hm="$HOME" -v pr="$proj_root" '
    function rep(str, old, nw,    idx, res) {
      res = ""
      while ((idx = index(str, old)) > 0) {
        res = res substr(str, 1, idx - 1) nw
        str = substr(str, idx + length(old))
      }
      return res str
    }
    {
      sub(/\r$/, "")
      line = rep($0, "{{OPENCODE_CONFIG_HOME}}", oc)
      line = rep(line, "{{HOME}}", hm)
      line = rep(line, "{{PROJECT_ROOT}}", pr)
      print line
    }
  ' "$src_path" > "$out_file"
}

render_skill_name() {
  local src_path="$1" rel_path="$2" out_file="$3"
  local file_lower
  file_lower="$(to_lower "$(basename "${rel_path:-$src_path}")")"
  if [[ "$file_lower" != "skill.md" ]]; then
    cp "$src_path" "$out_file"
    return 0
  fi
  local skill_dir
  skill_dir="$(basename "$(dirname "$rel_path")")"
  if [[ -z "$skill_dir" || "$skill_dir" == "." ]]; then
    die "Skill has no parent directory: ${rel_path}"
  fi
  awk -v skill_id="$skill_dir" '
    BEGIN { state = 0; replaced = 0 }
    { sub(/\r$/, "") }
    NR == 1 && /^---[[:space:]]*$/ { state = 1; print; next }
    state == 1 && /^---[[:space:]]*$/ { state = 2; print; next }
    state == 1 && /^[ \t]*name:[ \t]*/ && !replaced {
      match($0, /^[ \t]*name:[ \t]*/)
      print substr($0, 1, RLENGTH) skill_id
      replaced = 1
      next
    }
    { print }
    END {
      if (state < 2) exit 2
      if (!replaced) exit 3
    }
  ' "$src_path" > "$out_file" || {
    local rc=$?
    rm -f "$out_file"
    if [[ "$rc" -eq 2 ]]; then
      die "Skill frontmatter is missing: ${rel_path}"
    else
      die "Skill name field is missing: ${rel_path}"
    fi
  }
}

render_portable_agent() {
  local src_path="$1" rel_path="$2" out_file="$3"
  local base_name agent_id
  base_name="$(basename "${rel_path:-$src_path}")"
  agent_id="${base_name%.md}"
  awk -v agent_id="$agent_id" '
    BEGIN { state = 0; desc = ""; started_body = 0 }
    { sub(/\r$/, "") }
    NR == 1 && /^---[[:space:]]*$/ { state = 1; next }
    state == 1 && /^---[[:space:]]*$/ {
      state = 2
      if (desc == "") desc = agent_id " agent"
      print "---"
      print "name: " agent_id
      print "description: " desc
      print "---"
      print ""
      next
    }
    state == 1 {
      if ($0 ~ /^[ \t]*description:[ \t]*/) {
        sub(/^[ \t]*description:[ \t]*/, "", $0)
        sub(/[[:space:]]+$/, "", $0)
        desc = $0
      }
      next
    }
    state == 2 {
      if (!started_body && $0 ~ /^[[:space:]]*$/) next
      started_body = 1
      print
      next
    }
    { print }
  ' "$src_path" > "$out_file"
}

render_copilot_prompt() {
  local src_path="$1" out_file="$2"
  awk '
    BEGIN { state = 0; kept_n = 0; started_body = 0 }
    { sub(/\r$/, "") }
    NR == 1 && /^---[[:space:]]*$/ { state = 1; next }
    state == 1 && /^---[[:space:]]*$/ {
      state = 2
      if (kept_n > 0) {
        print "---"
        for (i = 1; i <= kept_n; i++) print kept[i]
        print "---"
        print ""
      }
      next
    }
    state == 1 {
      if ($0 !~ /^[ \t]*agent:/) {
        kept[++kept_n] = $0
      }
      next
    }
    state == 2 {
      if (!started_body && $0 ~ /^[[:space:]]*$/) next
      started_body = 1
      print
      next
    }
    { print }
  ' "$src_path" > "$out_file"
}

backup_existing() {
  local path="$1"
  local stamp candidate counter
  stamp="$(date -u '+%Y-%m-%dT%H-%M-%SZ')"
  candidate="${path}.agent-ecosystem.bak-${stamp}"
  counter=1
  while [[ -e "$candidate" ]]; do
    candidate="${path}.agent-ecosystem.bak-${stamp}-${counter}"
    counter=$((counter + 1))
  done
  cp -p "$path" "$candidate"
}

# Parse CLI arguments
OPT_AGENT=""
OPT_HAS_AGENT=0
OPT_SCOPE="both"
OPT_SCOPE_EXPLICIT=0
OPT_GLOBAL_AGENT=""
OPT_HAS_GLOBAL=0
OPT_LOCAL_AGENT=""
OPT_HAS_LOCAL=0
OPT_PROJECT=""
OPT_DRY_RUN=0
OPT_FORCE=0
OPT_HELP=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --help|-h)
      OPT_HELP=1
      shift
      ;;
    --dry-run)
      OPT_DRY_RUN=1
      shift
      ;;
    --force)
      OPT_FORCE=1
      shift
      ;;
    --agent|--scope|--global-agent|--local-agent|--project)
      if [[ $# -lt 2 || "$2" == --* ]]; then
        die "$1 requires a value."
      fi
      case "$1" in
        --agent) OPT_AGENT="$2"; OPT_HAS_AGENT=1 ;;
        --scope) OPT_SCOPE="$(to_lower "$2")"; OPT_SCOPE_EXPLICIT=1 ;;
        --global-agent) OPT_GLOBAL_AGENT="$2"; OPT_HAS_GLOBAL=1 ;;
        --local-agent) OPT_LOCAL_AGENT="$2"; OPT_HAS_LOCAL=1 ;;
        --project) OPT_PROJECT="$2" ;;
      esac
      shift 2
      ;;
    *)
      die "Unknown option: $1"
      ;;
  esac
done

if [[ "$OPT_HELP" -eq 1 ]]; then
  printf '%s\n' "$HELP"
  exit 0
fi

case "$OPT_SCOPE" in
  global|local|both) ;;
  *) die "--scope must be global, local, or both." ;;
esac

if [[ "$OPT_HAS_AGENT" -eq 1 && ( "$OPT_HAS_GLOBAL" -eq 1 || "$OPT_HAS_LOCAL" -eq 1 ) ]]; then
  die "Do not combine --agent with --global-agent or --local-agent."
fi

while IFS= read -r pat; do
  if [[ -n "$pat" ]]; then
    EXCLUSION_PATTERNS+=("$pat")
  fi
done < <(read_exclusions)

# Load adapters
ADAPTER_IDS=()
ADAPTER_PATHS=()
ADAPTER_SURFACES=()

for dir in "${ADAPTERS_DIR}"/*; do
  [[ -d "$dir" ]] || continue
  mpath="${dir}/manifest.json"
  [[ -f "$mpath" ]] || continue
  meta="$(read_manifest_meta "$mpath" 2>/dev/null || true)"
  [[ -n "$meta" ]] || continue
  IFS="$SEP" read -r mid msurf <<< "$meta"
  ADAPTER_IDS+=("$mid")
  ADAPTER_PATHS+=("$mpath")
  ADAPTER_SURFACES+=("$msurf")
done

find_adapter_index() {
  local target="$1" i
  for ((i = 0; i < ${#ADAPTER_IDS[@]}; i++)); do
    if [[ "${ADAPTER_IDS[$i]}" == "$target" ]]; then
      printf '%d' "$i"
      return 0
    fi
  done
  return 1
}

expand_selection() {
  local csv="$1" label="$2"
  [[ -n "$(trim "$csv")" ]] || return 0
  local IFS_SAVED="$IFS"
  IFS=','
  local raw=()
  read -r -a raw <<< "$csv"
  IFS="$IFS_SAVED"
  if [[ ${#raw[@]} -eq 0 ]]; then
    return 0
  fi

  local out=() item clean
  for item in "${raw[@]}"; do
    clean="$(to_lower "$(trim "$item")")"
    [[ -z "$clean" ]] && continue
    if [[ "$clean" == "all" ]]; then
      if [[ ${#ADAPTER_IDS[@]} -gt 0 ]]; then
        printf '%s\n' "${ADAPTER_IDS[@]}"
      fi
      return 0
    fi
    if ! find_adapter_index "$clean" >/dev/null 2>&1; then
      die "Unknown ${label}: ${clean}"
    fi
    out+=("$clean")
  done
  if [[ ${#out[@]} -gt 0 ]]; then
    printf '%s\n' "${out[@]}"
  fi
}

INTERACTIVE_AGENTS=""
INTERACTIVE_SCOPE="$OPT_SCOPE"
if [[ "$OPT_HAS_AGENT" -eq 0 && "$OPT_HAS_GLOBAL" -eq 0 && "$OPT_HAS_LOCAL" -eq 0 ]]; then
  if [[ ! -t 0 ]]; then
    die "No agent selection was supplied and the terminal is not interactive. Use --agent, --global-agent, or --local-agent."
  fi
  avail_csv="$(join_by ", " "${ADAPTER_IDS[@]}")"
  printf 'Agents (%s or all): ' "$avail_csv"
  IFS= read -r INTERACTIVE_AGENTS
  if [[ "$OPT_SCOPE_EXPLICIT" -eq 0 ]]; then
    printf 'Scope (global/local/both): '
    IFS= read -r raw_sc
    INTERACTIVE_SCOPE="$(to_lower "$(trim "$raw_sc")")"
    case "$INTERACTIVE_SCOPE" in
      global|local|both) ;;
      *) die "Interactive scope must be global, local, or both." ;;
    esac
  fi
fi

GLOBAL_SELECTED=()
LOCAL_SELECTED=()

if [[ "$OPT_HAS_GLOBAL" -eq 1 ]]; then
  expanded_global="$(expand_selection "$OPT_GLOBAL_AGENT" "global agent")"
  if [[ -n "$expanded_global" ]]; then
    while IFS= read -r id; do [[ -n "$id" ]] && GLOBAL_SELECTED+=("$id"); done <<< "$expanded_global"
  fi
fi
if [[ "$OPT_HAS_LOCAL" -eq 1 ]]; then
  expanded_local="$(expand_selection "$OPT_LOCAL_AGENT" "local agent")"
  if [[ -n "$expanded_local" ]]; then
    while IFS= read -r id; do [[ -n "$id" ]] && LOCAL_SELECTED+=("$id"); done <<< "$expanded_local"
  fi
fi
if [[ "$OPT_HAS_GLOBAL" -eq 0 && "$OPT_HAS_LOCAL" -eq 0 ]]; then
  sel_input="$OPT_AGENT"
  [[ "$OPT_HAS_AGENT" -eq 0 ]] && sel_input="$INTERACTIVE_AGENTS"
  expanded_sel="$(expand_selection "$sel_input" "agent")"
  selected=()
  if [[ -n "$expanded_sel" ]]; then
    while IFS= read -r id; do [[ -n "$id" ]] && selected+=("$id"); done <<< "$expanded_sel"
  fi
  if [[ "$INTERACTIVE_SCOPE" == "global" || "$INTERACTIVE_SCOPE" == "both" ]]; then
    if [[ ${#selected[@]} -gt 0 ]]; then GLOBAL_SELECTED=("${selected[@]}"); fi
  fi
  if [[ "$INTERACTIVE_SCOPE" == "local" || "$INTERACTIVE_SCOPE" == "both" ]]; then
    if [[ ${#selected[@]} -gt 0 ]]; then LOCAL_SELECTED=("${selected[@]}"); fi
  fi
fi

if [[ ${#GLOBAL_SELECTED[@]} -eq 0 && ${#LOCAL_SELECTED[@]} -eq 0 ]]; then
  die "No agents were selected."
fi

PROJECT_ROOT="$(normalize_path "${OPT_PROJECT:-$PWD}")"
resolve_root "variable" "OPENCODE_CONFIG_HOME" "HOME/.config/opencode" "$PROJECT_ROOT"
OPENCODE_HOME="$RESOLVED_PATH"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

PLAN_FILE="${STAGE_DIR}/plan.dat"
SEEN_FILE="${STAGE_DIR}/seen.txt"
SURFACE_AGENTS=()
: > "$PLAN_FILE"
: > "$SEEN_FILE"
STAGE_COUNTER=0

record_surface_agent() {
  local id="$1" existing
  if [[ ${#SURFACE_AGENTS[@]} -gt 0 ]]; then
    for existing in "${SURFACE_AGENTS[@]}"; do
      [[ "$existing" == "$id" ]] && return 0
    done
  fi
  SURFACE_AGENTS+=("$id")
}

add_plan_entry() {
  local agent_id="$1" scope="$2" transform="$3" logical_src="$4" dest="$5" root_path="$6" root_label="$7" payload_kind="$8" payload_path="$9"
  local dedup_key="${scope}|$(to_lower "$dest")"
  if grep -Fqx -- "$dedup_key" "$SEEN_FILE" 2>/dev/null; then
    return 0
  fi
  printf '%s\n' "$dedup_key" >> "$SEEN_FILE"

  if [[ -d "$dest" ]]; then
    die "Destination exists as a directory: ${dest}"
  fi

  local exists=0 unchanged=0 action="create"
  if [[ -f "$dest" ]]; then
    exists=1
    if cmp -s "$dest" "$payload_path" 2>/dev/null; then
      unchanged=1
    fi
  fi
  if [[ "$unchanged" -eq 1 ]]; then
    action="unchanged"
  elif [[ "$exists" -eq 1 ]]; then
    if [[ "$OPT_FORCE" -eq 1 ]]; then
      action="backup+overwrite"
    else
      action="skip"
    fi
  fi

  local dest_rel
  if [[ "$root_path" == "/" ]]; then
    dest_rel="${dest#/}"
  else
    dest_rel="${dest#"${root_path}/"}"
  fi
  local label="${root_label}/${dest_rel}"
  printf '%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s%s\n' \
    "$agent_id" "$SEP" "$scope" "$SEP" "$transform" "$SEP" "$logical_src" "$SEP" "$dest" "$SEP" "$label" "$SEP" "$payload_kind" "$SEP" "$payload_path" "$SEP" "$exists" "$SEP" "$action" >> "$PLAN_FILE"
}

process_scope() {
  local scope="$1"
  shift
  local agent_id
  for agent_id in "$@"; do
    local idx mpath root_line rkind rv1 rv2
    idx="$(find_adapter_index "$agent_id")"
    mpath="${ADAPTER_PATHS[$idx]}"
    root_line="$(read_scope_root "$mpath" "$scope")"
    [[ -n "$root_line" ]] || continue
    record_surface_agent "$agent_id"
    IFS="$SEP" read -r rkind rv1 rv2 <<< "$root_line"
    resolve_root "$rkind" "$rv1" "$rv2" "$PROJECT_ROOT"
    local root_path="$RESOLVED_PATH"
    local root_label="$RESOLVED_LABEL"

    local cid csrc_pipe cdest ctransform ctrigger
    while IFS="$SEP" read -r cid csrc_pipe cdest ctransform ctrigger; do
      [[ -n "$csrc_pipe" ]] || continue
      if is_excluded "$cdest"; then
        EXCLUDED_LOG+=("$cdest")
        continue
      fi

      local IFS_SAVED="$IFS"
      IFS='|'
      local raw_sources=()
      read -r -a raw_sources <<< "$csrc_pipe"
      IFS="$IFS_SAVED"
      [[ ${#raw_sources[@]} -gt 0 ]] || continue

      local allowed_sources=() s
      for s in "${raw_sources[@]}"; do
        if is_excluded "$s"; then
          EXCLUDED_LOG+=("$s")
        else
          allowed_sources+=("$s")
        fi
      done
      [[ ${#allowed_sources[@]} -gt 0 ]] || continue
      local allowed_pipe
      allowed_pipe="$(join_by "|" "${allowed_sources[@]}")"

      local dest_base
      dest_base="$(normalize_path "${root_path}/${cdest}")"
      assert_inside "$root_path" "$dest_base" "${agent_id} ${scope} destination" 1

      if [[ "$ctransform" == "agents-md" || "$ctransform" == "cursor-rule" || "$ctransform" == "antigravity-rule" ]]; then
        assert_inside "$root_path" "$dest_base" "${agent_id} ${scope} destination" 0
        local style="plain"
        [[ "$ctransform" == "cursor-rule" ]] && style="cursor"
        [[ "$ctransform" == "antigravity-rule" ]] && style="antigravity"
        STAGE_COUNTER=$((STAGE_COUNTER + 1))
        local staged="${STAGE_DIR}/item-${STAGE_COUNTER}"
        if render_combined_instructions "$allowed_pipe" "$style" "$ctrigger" "$staged"; then
          local joined_src
          joined_src="$(join_by " + " "${allowed_sources[@]}")"
          add_plan_entry "$agent_id" "$scope" "$ctransform" "$joined_src" "$dest_base" "$root_path" "$root_label" "staged" "$staged"
        fi
      else
        local list_file="${STAGE_DIR}/list.dat"
        : > "$list_file"
        for s in "${allowed_sources[@]}"; do
          collect_source_files "$s" "$list_file"
        done

        local abs rel base target logical_src rel_out
        while IFS="$SEP" read -r abs rel base; do
          rel_out="$rel"
          if [[ "$ctransform" == "copilot-agent" && -n "$rel_out" ]]; then
            rel_out="${rel_out%.md}.agent.md"
          elif [[ "$ctransform" == "copilot-prompt" && -n "$rel_out" ]]; then
            rel_out="${rel_out%.md}.prompt.md"
          fi
          if [[ -n "$rel_out" ]]; then
            target="$(normalize_path "${dest_base}/${rel_out}")"
          else
            target="$dest_base"
          fi
          assert_inside "$root_path" "$target" "${agent_id} ${scope} destination" 0
          logical_src="${base}${rel:+/${rel}}"

          if [[ "$ctransform" == "opencode-config" ]]; then
            STAGE_COUNTER=$((STAGE_COUNTER + 1))
            local staged="${STAGE_DIR}/item-${STAGE_COUNTER}"
            render_opencode_config "$abs" "$staged" "$OPENCODE_HOME" "$PROJECT_ROOT"
            add_plan_entry "$agent_id" "$scope" "$ctransform" "$logical_src" "$target" "$root_path" "$root_label" "staged" "$staged"
          elif [[ "$ctransform" == "skill-name" ]]; then
            STAGE_COUNTER=$((STAGE_COUNTER + 1))
            local staged="${STAGE_DIR}/item-${STAGE_COUNTER}"
            render_skill_name "$abs" "$rel" "$staged"
            add_plan_entry "$agent_id" "$scope" "$ctransform" "$logical_src" "$target" "$root_path" "$root_label" "staged" "$staged"
          elif [[ "$ctransform" == "agent-file" || "$ctransform" == "copilot-agent" ]]; then
            STAGE_COUNTER=$((STAGE_COUNTER + 1))
            local staged="${STAGE_DIR}/item-${STAGE_COUNTER}"
            render_portable_agent "$abs" "$rel" "$staged"
            add_plan_entry "$agent_id" "$scope" "$ctransform" "$logical_src" "$target" "$root_path" "$root_label" "staged" "$staged"
          elif [[ "$ctransform" == "copilot-prompt" ]]; then
            STAGE_COUNTER=$((STAGE_COUNTER + 1))
            local staged="${STAGE_DIR}/item-${STAGE_COUNTER}"
            render_copilot_prompt "$abs" "$staged"
            add_plan_entry "$agent_id" "$scope" "$ctransform" "$logical_src" "$target" "$root_path" "$root_label" "staged" "$staged"
          else
            add_plan_entry "$agent_id" "$scope" "$ctransform" "$logical_src" "$target" "$root_path" "$root_label" "copy" "$abs"
          fi
        done < "$list_file"
      fi
    done < <(read_scope_components "$mpath" "$scope")
  done
}

if [[ ${#GLOBAL_SELECTED[@]} -gt 0 ]]; then
  process_scope "global" "${GLOBAL_SELECTED[@]}"
fi
if [[ ${#LOCAL_SELECTED[@]} -gt 0 ]]; then
  process_scope "local" "${LOCAL_SELECTED[@]}"
fi

PREFIX="[install]"
[[ "$OPT_DRY_RUN" -eq 1 ]] && PREFIX="[dry-run]"

if [[ ${#SURFACE_AGENTS[@]} -gt 0 ]]; then
  surface_parts=()
  for sa in "${SURFACE_AGENTS[@]}"; do
    idx="$(find_adapter_index "$sa")"
    surface_parts+=("${sa} (${ADAPTER_SURFACES[$idx]})")
  done
  printf '%s surfaces: %s\n' "$PREFIX" "$(join_by "; " "${surface_parts[@]}")"
fi

PLAN_COUNT=0
while IFS="$SEP" read -r p_agent p_scope p_transform p_lsrc p_dest p_label p_kind p_payload p_exists p_action; do
  printf '%s %s/%s: %s -> %s (%s, %s)\n' "$PREFIX" "$p_agent" "$p_scope" "$p_lsrc" "$p_label" "$p_transform" "$p_action"
  PLAN_COUNT=$((PLAN_COUNT + 1))
done < "$PLAN_FILE"

if [[ ${#EXCLUDED_LOG[@]} -gt 0 ]]; then
  excl_csv="$(join_by ", " "${EXCLUDED_LOG[@]}")"
  printf '%s excluded (never read): %d path(s): %s\n' "$PREFIX" "${#EXCLUDED_LOG[@]}" "$excl_csv"
fi
printf '%s %d planned destination(s).\n' "$PREFIX" "$PLAN_COUNT"

if [[ "$OPT_DRY_RUN" -eq 1 ]]; then
  printf '[dry-run] No files were written or backed up.\n'
  exit 0
fi

while IFS="$SEP" read -r p_agent p_scope p_transform p_lsrc p_dest p_label p_kind p_payload p_exists p_action; do
  if is_excluded "$p_lsrc"; then continue; fi
  if [[ "$p_action" == "unchanged" || "$p_action" == "skip" ]]; then continue; fi
  if [[ "$p_exists" -eq 1 ]]; then
    backup_existing "$p_dest"
  fi
  mkdir -p "$(dirname "$p_dest")"
  tmp_target="${p_dest}.installer.tmp-$$"
  if ! cp "$p_payload" "$tmp_target" || ! mv -f "$tmp_target" "$p_dest"; then
    rm -f "$tmp_target"
    die "Failed to write destination: ${p_dest}"
  fi
done < "$PLAN_FILE"

printf '[install] Completed with skip-by-default and backup-before-overwrite rules applied.\n'
