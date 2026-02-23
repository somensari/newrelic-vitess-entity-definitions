#!/usr/bin/env bash
# =============================================================================
# setup-local-test.sh
# Local Vitess v23 + New Relic Infrastructure Agent setup script
#
# Usage:
#   NR_API_KEY=<key> NR_ACCOUNT_ID=<id> ./setup-local-test.sh
#   ./setup-local-test.sh --nr-api-key <key> --nr-account-id <id>
#   ./setup-local-test.sh teardown
#
# Requirements: Ubuntu 22.04 / 24.04, ~4 GB RAM, ~20 GB free disk
# =============================================================================

set -euo pipefail

# ─── Color helpers ───────────────────────────────────────────────────────────
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

ok()   { echo -e "${GREEN}[✔] $*${RESET}"; }
warn() { echo -e "${YELLOW}[⚠] $*${RESET}"; }
err()  { echo -e "${RED}[✘] $*${RESET}" >&2; }
info() { echo -e "${CYAN}[→] $*${RESET}"; }
banner() {
  echo ""
  echo -e "${BOLD}${CYAN}══════════════════════════════════════════════════════════════${RESET}"
  echo -e "${BOLD}${CYAN}  $*${RESET}"
  echo -e "${BOLD}${CYAN}══════════════════════════════════════════════════════════════${RESET}"
  echo ""
}

die() {
  err "$*"
  exit 1
}

# ─── Parse CLI args ──────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    teardown)
      COMMAND="teardown"
      shift
      ;;
    --nr-api-key)
      NR_API_KEY="${2:-}"
      shift 2
      ;;
    --nr-account-id)
      NR_ACCOUNT_ID="${2:-}"
      shift 2
      ;;
    --help|-h)
      echo "Usage: NR_API_KEY=<key> NR_ACCOUNT_ID=<id> $0"
      echo "       $0 --nr-api-key <key> --nr-account-id <id>"
      echo "       $0 teardown"
      exit 0
      ;;
    *)
      die "Unknown argument: $1  (run with --help)"
      ;;
  esac
done

COMMAND="${COMMAND:-setup}"

# ─── Teardown function ───────────────────────────────────────────────────────
do_teardown() {
  banner "TEARDOWN: Stopping Vitess & removing Flex config"

  info "Killing Vitess processes…"
  pkill -9 -f '(vtdataroot|VTDATAROOT|vitess|vtadmin|vttablet|vtgate|vtorc|vtctld)' 2>/dev/null && \
    ok "Vitess processes killed" || warn "No Vitess processes were running"

  if [[ -d "$HOME/vitess-test/vtdataroot" ]]; then
    info "Removing vtdataroot…"
    rm -rf "$HOME/vitess-test/vtdataroot"
    ok "vtdataroot removed"
  else
    warn "vtdataroot not found — skipping"
  fi

  if [[ -f /etc/newrelic-infra/integrations.d/vitess-flex.yml ]]; then
    info "[sudo] Removing Vitess Flex config…"
    sudo rm -f /etc/newrelic-infra/integrations.d/vitess-flex.yml
    ok "vitess-flex.yml removed"
  fi

  if systemctl is-active --quiet newrelic-infra 2>/dev/null; then
    info "[sudo] Restarting newrelic-infra to clear Flex config…"
    sudo systemctl restart newrelic-infra
    ok "newrelic-infra restarted"
  fi

  echo ""
  ok "Vitess torn down. New Relic Infrastructure agent is still running."
  echo ""
}

if [[ "$COMMAND" == "teardown" ]]; then
  do_teardown
  exit 0
fi

# =============================================================================
# SECTION 0: PREFLIGHT CHECKS
# =============================================================================
banner "SECTION 0: Preflight Checks"

# ── OS check ──────────────────────────────────────────────────────────────────
if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  source /etc/os-release
  if [[ "${ID:-}" != "ubuntu" ]]; then
    die "This script requires Ubuntu. Detected OS: ${ID:-unknown}"
  fi
  ok "OS: Ubuntu ${VERSION_ID:-unknown}"
else
  die "/etc/os-release not found — cannot determine OS"
fi

# ── Required commands ─────────────────────────────────────────────────────────
REQUIRED_CMDS=(curl jq systemctl sudo)
for cmd in "${REQUIRED_CMDS[@]}"; do
  if ! command -v "$cmd" &>/dev/null; then
    die "Required command not found: $cmd  (install it and re-run)"
  fi
  ok "Command available: $cmd"
done

# ── NR credentials ────────────────────────────────────────────────────────────
if [[ -z "${NR_API_KEY:-}" ]]; then
  err "NR_API_KEY is not set."
  echo ""
  echo "  Export it before running:"
  echo "    export NR_API_KEY='NRAK-xxxxxxxxxxxxxxxxxxxx'"
  echo "    export NR_ACCOUNT_ID='1234567'"
  echo ""
  echo "  Or pass as flags:"
  echo "    ./setup-local-test.sh --nr-api-key NRAK-xxx --nr-account-id 1234567"
  echo ""
  exit 1
fi

if [[ -z "${NR_ACCOUNT_ID:-}" ]]; then
  err "NR_ACCOUNT_ID is not set."
  echo "  See above for usage instructions."
  exit 1
fi

ok "NR_API_KEY is set (${#NR_API_KEY} chars)"
ok "NR_ACCOUNT_ID is set: ${NR_ACCOUNT_ID}"

# ── RAM check ─────────────────────────────────────────────────────────────────
TOTAL_RAM_KB=$(grep MemTotal /proc/meminfo | awk '{print $2}')
TOTAL_RAM_GB=$(echo "scale=1; $TOTAL_RAM_KB / 1048576" | bc)
if (( TOTAL_RAM_KB < 4000000 )); then
  warn "Available RAM: ${TOTAL_RAM_GB} GB — recommended minimum is 4 GB. Proceeding anyway."
else
  ok "Available RAM: ${TOTAL_RAM_GB} GB"
fi

# ── Disk check ────────────────────────────────────────────────────────────────
FREE_DISK_KB=$(df --output=avail "$HOME" | tail -1)
FREE_DISK_GB=$(echo "scale=1; $FREE_DISK_KB / 1048576" | bc)
if (( FREE_DISK_KB < 20971520 )); then
  warn "Free disk: ${FREE_DISK_GB} GB — recommended minimum is 20 GB. Proceeding anyway."
else
  ok "Free disk: ${FREE_DISK_GB} GB"
fi

ok "Preflight checks passed"

# =============================================================================
# SECTION 1: Install System Dependencies
# =============================================================================
banner "SECTION 1: Install System Dependencies"

info "[sudo] Updating apt package lists…"
sudo apt-get update -qq

info "[sudo] Installing mysql-server, etcd-server, etcd-client, curl, jq…"
sudo apt-get install -y mysql-server etcd-server etcd-client curl jq
ok "System packages installed"

# ── Stop & disable conflicting services ──────────────────────────────────────
for svc in mysql etcd; do
  if systemctl is-active --quiet "$svc" 2>/dev/null; then
    info "[sudo] Stopping $svc service (Vitess manages its own)…"
    sudo systemctl stop "$svc"
    ok "$svc stopped"
  else
    info "$svc service is not running — skipping stop"
  fi
  if systemctl is-enabled --quiet "$svc" 2>/dev/null; then
    info "[sudo] Disabling $svc on boot…"
    sudo systemctl disable "$svc"
    ok "$svc disabled"
  fi
done

# ── Disable AppArmor for mysqld (required for Vitess) ────────────────────────
APPARMOR_MYSQLD="/etc/apparmor.d/usr.sbin.mysqld"
APPARMOR_DISABLE="/etc/apparmor.d/disable/usr.sbin.mysqld"

if [[ -f "$APPARMOR_MYSQLD" ]] && [[ ! -L "$APPARMOR_DISABLE" ]]; then
  info "[sudo] Disabling AppArmor profile for mysqld (Vitess requirement)…"
  sudo mkdir -p /etc/apparmor.d/disable
  sudo ln -sf "$APPARMOR_MYSQLD" "$APPARMOR_DISABLE"
  if command -v apparmor_parser &>/dev/null; then
    sudo apparmor_parser -R "$APPARMOR_MYSQLD" 2>/dev/null || true
  fi
  ok "AppArmor mysqld profile disabled"
elif [[ -L "$APPARMOR_DISABLE" ]]; then
  ok "AppArmor mysqld profile already disabled — skipping"
else
  info "AppArmor mysqld profile not found — skipping (may not be installed)"
fi

# =============================================================================
# SECTION 2: Install Node.js via nvm
# =============================================================================
banner "SECTION 2: Install Node.js 18 (for VTAdmin web UI)"

NVM_DIR="${NVM_DIR:-$HOME/.nvm}"

if [[ -s "$NVM_DIR/nvm.sh" ]]; then
  ok "nvm already installed at $NVM_DIR"
else
  info "Installing nvm…"
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
  ok "nvm installed"
fi

# Load nvm in current session
# shellcheck disable=SC1090
source "$NVM_DIR/nvm.sh"

if nvm ls 18 &>/dev/null | grep -q "v18"; then
  ok "Node.js 18 already installed via nvm"
else
  info "Installing Node.js 18 via nvm…"
  nvm install 18
  ok "Node.js 18 installed"
fi

nvm use 18 --silent
ok "Node.js $(node --version) active"

# =============================================================================
# SECTION 3: Download and Install Vitess v23 Binaries
# =============================================================================
banner "SECTION 3: Download & Install Vitess v23 Binaries"

VITESS_INSTALL_DIR="/usr/local/vitess"

if [[ -x "$VITESS_INSTALL_DIR/bin/vtgate" ]]; then
  ok "Vitess already installed at $VITESS_INSTALL_DIR — skipping download"
  VITESS_VERSION_INSTALLED=$(
    "$VITESS_INSTALL_DIR/bin/vtgate" --version 2>&1 | grep -oP 'v\d+\.\d+\.\d+' | head -1 || echo "unknown"
  )
  ok "Installed version: $VITESS_VERSION_INSTALLED"
else
  info "Fetching latest Vitess v23.x release from GitHub API…"

  VITESS_RELEASE_URL=$(
    curl -sf "https://api.github.com/repos/vitessio/vitess/releases" |
    jq -r '[.[] | select(.tag_name | test("^v23\\."))] | sort_by(.published_at) | last | .assets[] | select(.name | test("linux_amd64\\.tar\\.gz$")) | .browser_download_url' |
    head -1
  )

  if [[ -z "$VITESS_RELEASE_URL" ]]; then
    die "Could not find a Vitess v23 linux_amd64 release on GitHub. Check https://github.com/vitessio/vitess/releases manually."
  fi

  VITESS_TARBALL=$(basename "$VITESS_RELEASE_URL")
  DOWNLOAD_DIR=$(mktemp -d)
  trap 'rm -rf "$DOWNLOAD_DIR"' EXIT

  info "Downloading $VITESS_TARBALL…"
  curl -L --progress-bar "$VITESS_RELEASE_URL" -o "$DOWNLOAD_DIR/$VITESS_TARBALL"
  ok "Download complete"

  info "[sudo] Extracting to $VITESS_INSTALL_DIR…"
  sudo mkdir -p "$VITESS_INSTALL_DIR"
  sudo tar -xzf "$DOWNLOAD_DIR/$VITESS_TARBALL" -C "$VITESS_INSTALL_DIR" --strip-components=1
  ok "Vitess binaries extracted to $VITESS_INSTALL_DIR"
fi

# Add Vitess to PATH for this session
export PATH="$VITESS_INSTALL_DIR/bin:$PATH"
ok "Added $VITESS_INSTALL_DIR/bin to PATH"

# Persist PATH in ~/.bashrc if not already present
BASHRC_LINE="export PATH=\"$VITESS_INSTALL_DIR/bin:\$PATH\""
if ! grep -qF "$VITESS_INSTALL_DIR/bin" "$HOME/.bashrc" 2>/dev/null; then
  echo "" >> "$HOME/.bashrc"
  echo "# Vitess binaries" >> "$HOME/.bashrc"
  echo "$BASHRC_LINE" >> "$HOME/.bashrc"
  ok "PATH persisted to ~/.bashrc"
fi

ok "vtgate version: $(vtgate --version 2>&1 | head -1 || echo 'unknown')"

# =============================================================================
# SECTION 4: Start Vitess Example Cluster
# =============================================================================
banner "SECTION 4: Start Vitess Example Cluster"

VITESS_EXAMPLES_SRC="$VITESS_INSTALL_DIR/examples/compose"
# The local examples directory is at examples/local in the Vitess source tree.
# The binary release bundles examples at examples/local or examples/compose.
# We try examples/local first, then examples/compose.
if [[ -d "$VITESS_INSTALL_DIR/examples/local" ]]; then
  VITESS_EXAMPLES_SRC="$VITESS_INSTALL_DIR/examples/local"
elif [[ -d "$VITESS_INSTALL_DIR/examples/compose" ]]; then
  VITESS_EXAMPLES_SRC="$VITESS_INSTALL_DIR/examples/compose"
else
  # Some releases put examples at the root
  VITESS_EXAMPLES_SRC="$VITESS_INSTALL_DIR/examples"
fi

VITESS_TEST_DIR="$HOME/vitess-test"

if [[ ! -d "$VITESS_TEST_DIR" ]]; then
  info "Copying Vitess examples to $VITESS_TEST_DIR…"
  cp -r "$VITESS_EXAMPLES_SRC" "$VITESS_TEST_DIR"
  ok "Examples copied"
else
  ok "Vitess test dir already exists: $VITESS_TEST_DIR — skipping copy"
fi

# ── Check if cluster is already running ──────────────────────────────────────
VTGATE_STATUS_URL="http://localhost:15001/debug/status"
if curl -sf "$VTGATE_STATUS_URL" &>/dev/null; then
  ok "vtgate is already running at $VTGATE_STATUS_URL — skipping cluster start"
else
  info "Starting Vitess initial cluster (101_initial_cluster.sh)…"
  info "This may take 1–3 minutes and will start etcd, vtctld, vttablets, vtgate, vtorc, vtadmin."

  INITIAL_CLUSTER_SCRIPT="$VITESS_TEST_DIR/101_initial_cluster.sh"

  if [[ ! -f "$INITIAL_CLUSTER_SCRIPT" ]]; then
    # Some distributions place scripts directly in the examples dir
    INITIAL_CLUSTER_SCRIPT=$(find "$VITESS_TEST_DIR" -name "101_initial_cluster.sh" 2>/dev/null | head -1)
    if [[ -z "$INITIAL_CLUSTER_SCRIPT" ]]; then
      die "Could not find 101_initial_cluster.sh under $VITESS_TEST_DIR. Contents: $(ls "$VITESS_TEST_DIR")"
    fi
  fi

  # Ensure scripts are executable
  chmod +x "$VITESS_TEST_DIR"/*.sh 2>/dev/null || true

  # Source nvm so Node is available for vtadmin
  # shellcheck disable=SC1090
  source "$NVM_DIR/nvm.sh" 2>/dev/null || true
  nvm use 18 --silent 2>/dev/null || true

  export VTROOT="$VITESS_INSTALL_DIR"
  export VTDATAROOT="$VITESS_TEST_DIR/vtdataroot"
  export PATH="$VTROOT/bin:$PATH"

  mkdir -p "$VTDATAROOT"

  pushd "$(dirname "$INITIAL_CLUSTER_SCRIPT")" > /dev/null
    bash "$(basename "$INITIAL_CLUSTER_SCRIPT")"
  popd > /dev/null

  # ── Poll for vtgate to be up ──────────────────────────────────────────────
  info "Waiting for vtgate to be reachable at $VTGATE_STATUS_URL …"
  MAX_WAIT=120
  ELAPSED=0
  INTERVAL=5

  while ! curl -sf "$VTGATE_STATUS_URL" &>/dev/null; do
    if (( ELAPSED >= MAX_WAIT )); then
      err "vtgate did not become reachable within ${MAX_WAIT}s."
      err "Check logs in $VITESS_TEST_DIR/vtdataroot/tmp/ for errors."
      exit 1
    fi
    echo -n "."
    sleep "$INTERVAL"
    ELAPSED=$(( ELAPSED + INTERVAL ))
  done
  echo ""
  ok "vtgate is up after ${ELAPSED}s"
fi

# ── Print endpoints ───────────────────────────────────────────────────────────
echo ""
info "Vitess Endpoints:"
echo "  VTAdmin UI     : http://localhost:14201"
echo "  VTOrc UI       : http://localhost:16000"
echo "  vtgate metrics : http://localhost:15001/metrics"
echo "  vttablet-100   : http://localhost:15100/metrics"
echo "  vttablet-101   : http://localhost:15101/metrics"
echo "  vttablet-102   : http://localhost:15102/metrics"
echo ""

# NOTE: Port assumptions
# The Vitess local examples (examples/local/) use these HTTP ports by default:
#   vtgate:   15001 (http), 15991 (grpc)
#   vttablet: 15100, 15101, 15102 (http); 16100, 16101, 16102 (grpc)
#   vtctld:   15000 (http), 15999 (grpc)
#   vtadmin:  14201 (http)
#   vtorc:    16000 (http)
# These match the upstream examples/local/env.sh as of v19+.

# =============================================================================
# SECTION 5: Install New Relic Infrastructure Agent
# =============================================================================
banner "SECTION 5: Install New Relic Infrastructure Agent"

NR_INFRA_CONFIG="/etc/newrelic-infra/newrelic-infra.yml"

if [[ -f "$NR_INFRA_CONFIG" ]]; then
  ok "New Relic Infrastructure agent already installed ($NR_INFRA_CONFIG exists) — skipping"
else
  info "Installing New Relic CLI…"
  echo ""
  echo -e "${YELLOW}  NOTE: The New Relic installer may prompt for confirmation.${RESET}"
  echo -e "${YELLOW}  Answer 'y' when asked to proceed.${RESET}"
  echo ""

  curl -Ls https://download.newrelic.com/install/newrelic-cli/scripts/install.sh | bash
  ok "New Relic CLI installed"

  info "[sudo] Running New Relic infrastructure agent installer…"
  sudo NEW_RELIC_API_KEY="$NR_API_KEY" \
       NEW_RELIC_ACCOUNT_ID="$NR_ACCOUNT_ID" \
       /usr/local/bin/newrelic install -n infrastructure-agent-installer

  ok "New Relic Infrastructure agent installed"
fi

# Verify service is running
if systemctl is-active --quiet newrelic-infra 2>/dev/null; then
  ok "newrelic-infra service is active"
else
  warn "newrelic-infra service is not active — attempting to start it…"
  sudo systemctl enable --now newrelic-infra || true
fi

# =============================================================================
# SECTION 6: Configure Flex Integration for Vitess Metrics
# =============================================================================
banner "SECTION 6: Configure Flex Integration for Vitess Metrics"

FLEX_CONFIG_DIR="/etc/newrelic-infra/integrations.d"
FLEX_CONFIG_FILE="$FLEX_CONFIG_DIR/vitess-flex.yml"

info "[sudo] Ensuring integrations.d directory exists…"
sudo mkdir -p "$FLEX_CONFIG_DIR"

info "[sudo] Writing Vitess Flex config to $FLEX_CONFIG_FILE …"

sudo tee "$FLEX_CONFIG_FILE" > /dev/null <<'FLEX_EOF'
# Vitess Flex Integration for New Relic Infrastructure
# Scrapes Prometheus metrics from vtgate and vttablet HTTP endpoints.
#
# Assumptions (default Vitess local example ports):
#   vtgate:   http://localhost:15001/metrics
#   vttablet: http://localhost:15100/metrics (zone1-0000000100)
#             http://localhost:15101/metrics (zone1-0000000101)
#             http://localhost:15102/metrics (zone1-0000000102)

integrations:
  - name: nri-flex
    config:
      name: VitessMetrics
      apis:
        # ── vtgate ─────────────────────────────────────────────────────────
        - event_type: VitessVtgateSample
          url: http://localhost:15001/metrics
          prometheus:
            enable: true
          extra_attributes:
            cluster.name: local-test
            component: vtgate

        # ── vttablet zone1-0000000100 ───────────────────────────────────
        - event_type: VitessVttabletSample
          url: http://localhost:15100/metrics
          prometheus:
            enable: true
          extra_attributes:
            cluster.name: local-test
            component: vttablet
            tablet.alias: zone1-0000000100
            keyspace: commerce

        # ── vttablet zone1-0000000101 ───────────────────────────────────
        - event_type: VitessVttabletSample
          url: http://localhost:15101/metrics
          prometheus:
            enable: true
          extra_attributes:
            cluster.name: local-test
            component: vttablet
            tablet.alias: zone1-0000000101
            keyspace: commerce

        # ── vttablet zone1-0000000102 ───────────────────────────────────
        - event_type: VitessVttabletSample
          url: http://localhost:15102/metrics
          prometheus:
            enable: true
          extra_attributes:
            cluster.name: local-test
            component: vttablet
            tablet.alias: zone1-0000000102
            keyspace: commerce
FLEX_EOF

ok "Flex config written to $FLEX_CONFIG_FILE"

# =============================================================================
# SECTION 7: Restart NR Agent and Validate
# =============================================================================
banner "SECTION 7: Restart New Relic Agent & Validate"

info "[sudo] Restarting newrelic-infra to pick up Flex config…"
sudo systemctl restart newrelic-infra
ok "newrelic-infra restarted"

info "Waiting 30 seconds for agent to initialize and begin scraping…"
sleep 30

# ── Optional: hit NR GraphQL API to check for agent check-in ─────────────────
NR_API_ENDPOINT="https://api.newrelic.com/graphql"
info "Checking New Relic API for recent agent activity…"
NR_RESPONSE=$(
  curl -sf \
    -H "API-Key: $NR_API_KEY" \
    -H "Content-Type: application/json" \
    --data-raw "{\"query\":\"{actor{account(id:$NR_ACCOUNT_ID){nrql(query:\\\"FROM SystemSample SELECT count(*) SINCE 2 minutes ago\\\"){results}}}}}\"}" \
    "$NR_API_ENDPOINT" 2>/dev/null || echo ""
)

if echo "$NR_RESPONSE" | jq -e '.data.actor.account.nrql.results[0]["count(*)"]' &>/dev/null; then
  SYSTEM_SAMPLES=$(echo "$NR_RESPONSE" | jq -r '.data.actor.account.nrql.results[0]["count(*)"]')
  ok "New Relic agent is reporting — ${SYSTEM_SAMPLES} SystemSamples in last 2 minutes"
else
  warn "Could not confirm agent check-in via API (may just need more time)."
  warn "Check https://one.newrelic.com → Infrastructure → your host."
fi

echo ""
info "NRQL queries to verify Vitess metrics (run after ~5 minutes):"
echo ""
echo -e "  ${CYAN}FROM VitessVtgateSample SELECT count(*) SINCE 5 minutes ago${RESET}"
echo -e "  ${CYAN}FROM VitessVttabletSample SELECT count(*) SINCE 5 minutes ago${RESET}"
echo ""
echo "  Paste these at: https://one.newrelic.com → Query Your Data → NRQL"
echo ""

# =============================================================================
# SECTION 8: Summary
# =============================================================================
banner "SECTION 8: Setup Complete — Summary"

echo -e "${BOLD}Vitess Endpoints:${RESET}"
echo "  VTAdmin UI       → http://localhost:14201"
echo "  VTOrc UI         → http://localhost:16000"
echo "  vtctld UI        → http://localhost:15000"
echo "  vtgate metrics   → http://localhost:15001/metrics"
echo "  vttablet-100     → http://localhost:15100/metrics"
echo "  vttablet-101     → http://localhost:15101/metrics"
echo "  vttablet-102     → http://localhost:15102/metrics"
echo ""

echo -e "${BOLD}Running Vitess processes:${RESET}"
ps aux | grep -E '(vtgate|vttablet|vtctld|vtorc|vtadmin|etcd)' | grep -v grep | \
  awk '{printf "  %-20s PID=%s\n", $11, $2}' || echo "  (none found — check manually with: ps aux | grep vt)"
echo ""

echo -e "${BOLD}New Relic:${RESET}"
echo "  NR One           → https://one.newrelic.com"
echo "  Account ID       → $NR_ACCOUNT_ID"
echo "  Flex config      → $FLEX_CONFIG_FILE"
echo "  Agent status     → sudo systemctl status newrelic-infra"
echo "  Agent logs       → sudo tail -f /var/log/newrelic-infra/newrelic-infra.log"
echo ""

echo -e "${BOLD}Verify metrics (NRQL):${RESET}"
echo "  FROM VitessVtgateSample SELECT count(*) SINCE 5 minutes ago"
echo "  FROM VitessVttabletSample SELECT count(*) SINCE 5 minutes ago"
echo ""

echo -e "${BOLD}Teardown:${RESET}"
echo "  $(realpath "$0") teardown"
echo ""

ok "All done! 🚀"
