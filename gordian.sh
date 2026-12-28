#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCENARIOS_DIR="$BASE_DIR/scenarios"
WORKSPACE_DIR="$BASE_DIR/workspace"
SCORE_FILE="$BASE_DIR/.gordian_score"

mkdir -p "$SCENARIOS_DIR" "$WORKSPACE_DIR"
touch "$SCORE_FILE"

usage() {
    cat <<USAGE
gordian-sec — Pure Bash CLI Cybersecurity Lab Engine (Zero Spin, 100% Technical)

Usage:
  ./gordian.sh list                     List all available CVE/CWE scenarios
  ./gordian.sh load <id>                Load scenario artifacts into ./workspace/
  ./gordian.sh check <id> <step> <ans>  Verify technical answer against SHA-256 hash
  ./gordian.sh score                    Display solved steps and scenario completion stats
  ./gordian.sh new                      Interactive CLI wizard to create a new CVE/CWE lab
  ./gordian.sh clean                    Wipe ./workspace/
USAGE
}

find_scenario() {
    local id="$1"
    local match
    match=$(find "$SCENARIOS_DIR" -maxdepth 1 -type f -name "${id}*.sh" | head -n 1)
    if [[ -z "$match" ]]; then
        echo "[!] Scenario '$id' not found." >&2
        exit 1
    fi
    echo "$match"
}

cmd_list() {
    echo "=== GORDIAN-SEC SCENARIO CATALOG ==="
    for file in "$SCENARIOS_DIR"/*.sh; do
        [[ -e "$file" ]] || { echo "No scenarios found."; exit 0; }
        local fname title cwe status
        fname=$(basename "$file" .sh)
        title=$(grep -m1 '^# TITLE:' "$file" | sed 's/^# TITLE:[[:space:]]*//')
        cwe=$(grep -m1 '^# CWE:' "$file" | sed 's/^# CWE:[[:space:]]*//')
        local prefix="${fname%%-*}"
        local solved_count
        solved_count=$(grep -c "^${prefix}:" "$SCORE_FILE" || true)
        status="[${solved_count} solved]"
        printf "  %-10s | %-32s | %-10s | %s\n" "$status" "$fname" "$cwe" "$title"
    done
}

cmd_load() {
    local id="${1:-}"
    [[ -z "$id" ]] && { usage; exit 1; }
    local script
    script=$(find_scenario "$id")

    rm -rf "${WORKSPACE_DIR:?}/"*
    source "$script"
    setup_workspace "$WORKSPACE_DIR"

    echo "[+] Loaded scenario into: $WORKSPACE_DIR"
    echo "------------------------------------------------------------"
    cat "$WORKSPACE_DIR/BRIEF.md"
    echo "------------------------------------------------------------"
}

cmd_check() {
    local id="${1:-}"
    local step="${2:-}"
    local answer="${3:-}"
    [[ -z "$id" || -z "$step" || -z "$answer" ]] && { usage; exit 1; }

    local script
    script=$(find_scenario "$id")
    source "$script"

    local clean_ans
    clean_ans=$(printf '%s' "$answer" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    local user_hash
    user_hash=$(printf '%s' "$clean_ans" | sha256sum | awk '{print $1}')

    local expected_hash
    expected_hash=$(get_expected_hash "$step")

    if [[ -z "$expected_hash" ]]; then
        echo "[!] Invalid step '$step' for scenario '$id'."
        exit 1
    fi

    if [[ "$user_hash" == "$expected_hash" ]]; then
        local record="${id}:${step}"
        if ! grep -qx "$record" "$SCORE_FILE"; then
            echo "$record" >> "$SCORE_FILE"
        fi
        local total_pts
        total_pts=$(wc -l < "$SCORE_FILE" | tr -d ' ')
        echo "[PASS] Step $step verified. Exact technical match. (Total Score: $total_pts pts)"
        exit 0
    else
        echo "[FAIL] Step $step mismatch. Re-inspect the artifacts in ./workspace/."
        exit 1
    fi
}

cmd_score() {
    local total_pts
    total_pts=$(wc -l < "$SCORE_FILE" | tr -d ' ')
    local total_scenarios
    total_scenarios=$(find "$SCENARIOS_DIR" -maxdepth 1 -type f -name "*.sh" | wc -l | tr -d ' ')

    echo "=== GORDIAN-SEC PROGRESS & SCORE ==="
    echo "  Total Verified Flags / Steps : $total_pts"
    echo "  Available Scenarios          : $total_scenarios"
    echo "--------------------------------------"
    if [[ "$total_pts" -eq 0 ]]; then
        echo "  No steps solved yet. Run './gordian.sh load 01' to begin."
    else
        echo "  Solved Entries (Scenario:Step):"
        sed 's/^/    - /' "$SCORE_FILE"
    fi
}

cmd_new() {
    echo "=== GORDIAN-SEC INTERACTIVE SCENARIO GENERATOR ==="
    read -r -p "Scenario ID (e.g., 04): " sc_id
    read -r -p "Slug (e.g., cve-2016-5195-dirtycow): " sc_slug
    read -r -p "Title (e.g., Dirty COW Kernel Race Condition): " sc_title
    read -r -p "CWE (e.g., CWE-362): " sc_cwe
    read -r -p "Artifact filename (e.g., kernel_audit.log): " art_file

    echo "Enter artifact content (finish with a single line containing END):"
    local art_content=""
    while IFS= read -r line; do
        [[ "$line" == "END" ]] && break
        art_content+="$line"$'\n'
    done

    read -r -p "How many tasks/steps? (1-5): " num_steps
    local tasks_md=""
    local hash_cases=""

    for ((i=1; i<=num_steps; i++)); do
        read -r -p "Step $i question/task: " q_text
        read -r -p "Step $i exact expected answer: " a_text
        local a_hash
        a_hash=$(printf '%s' "$a_text" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sha256sum | awk '{print $1}')
        tasks_md+="  Step $i: $q_text"$'\n'
        hash_cases+="        $i) echo \"$a_hash\" ;;"$'\n'
    done

    local out_file="$SCENARIOS_DIR/${sc_id}-${sc_slug}.sh"

    cat <<SCENARIO > "$out_file"
#!/usr/bin/env bash
# TITLE: $sc_title
# CWE: $sc_cwe

setup_workspace() {
    local ws="\$1"

    cat <<'BRIEF' > "\$ws/BRIEF.md"
# INCIDENT $sc_id: $sc_title
Artifacts in ./workspace/:
  - $art_file

Tasks (verify with: ./gordian.sh check $sc_id <step> "<answer>"):
$tasks_md
BRIEF

    cat <<'ARTIFACT' > "\$ws/$art_file"
$art_content
ARTIFACT
}

get_expected_hash() {
    case "\$1" in
$hash_cases
        *) echo "" ;;
    esac
}
SCENARIO

    chmod +x "$out_file"
    echo "[+] Scenario generated successfully: $out_file"
}

cmd_clean() {
    rm -rf "${WORKSPACE_DIR:?}/"*
    echo "[+] Workspace cleaned."
}

case "${1:-}" in
    list)  cmd_list ;;
    load)  cmd_load "${2:-}" ;;
    check) cmd_check "${2:-}" "${3:-}" "${4:-}" ;;
    score) cmd_score ;;
    new)   cmd_new ;;
    clean) cmd_clean ;;
    *)     usage; exit 1 ;;
esac
