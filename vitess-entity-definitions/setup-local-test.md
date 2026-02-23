# Local Vitess + New Relic Setup Guide

A step-by-step guide for `setup-local-test.sh` — what it does, why, and how to tear it down.

---

## Table of Contents

1. [What This Does](#what-this-does)
2. [Prerequisites](#prerequisites)
3. [Quick Start](#quick-start)
4. [Script Sections Explained](#script-sections-explained)
5. [Endpoints Reference](#endpoints-reference)
6. [Verifying Metrics in New Relic](#verifying-metrics-in-new-relic)
7. [Troubleshooting](#troubleshooting)
8. [Teardown](#teardown)
9. [Assumptions & Known Limitations](#assumptions--known-limitations)

---

## What This Does

This script:

1. **Installs and configures a local Vitess v23 cluster** using the official upstream example scripts (`101_initial_cluster.sh`). You get a full topology: etcd, vtctld, three vttablets, vtgate, VTOrc, and VTAdmin.
2. **Installs the New Relic Infrastructure agent** on the machine.
3. **Configures a Flex integration** that scrapes Prometheus metrics from vtgate and all three vttablets, shipping them to New Relic as custom events (`VitessVtgateSample`, `VitessVttabletSample`).
4. **Validates** the setup end-to-end and prints NRQL queries you can paste into New Relic Query Builder.

The script is **idempotent** — you can safely run it multiple times. Each section checks whether its work is already done and skips accordingly.

---

## Prerequisites

| Requirement | Details |
|-------------|---------|
| OS | Ubuntu 22.04 or 24.04 (x86_64) |
| RAM | ≥ 4 GB (6+ GB recommended) |
| Disk | ≥ 20 GB free |
| Network | Outbound HTTPS to GitHub, apt repos, New Relic APIs |
| Privileges | `sudo` access (for apt installs, AppArmor, NR agent) |
| New Relic account | Free tier works; need API key + Account ID |

### Commands that must be installed

The script checks for `curl`, `jq`, `systemctl`, and `sudo`. These are pre-installed on most Ubuntu installs. If any are missing:

```bash
sudo apt-get install -y curl jq
```

### New Relic credentials

You need:
- **NR_API_KEY** — a [User API key](https://docs.newrelic.com/docs/apis/intro-apis/new-relic-api-keys/#user-key) (starts with `NRAK-`)
- **NR_ACCOUNT_ID** — your numeric account ID (visible in the NR One URL or under Account Settings)

---

## Quick Start

```bash
# Clone or download the script
cd /path/to/vitess-entity-definitions

# Make it executable
chmod +x setup-local-test.sh

# Run with credentials
export NR_API_KEY="NRAK-xxxxxxxxxxxxxxxxxxxxxxxxxxxx"
export NR_ACCOUNT_ID="1234567"
./setup-local-test.sh
```

Or pass credentials as flags:

```bash
./setup-local-test.sh \
  --nr-api-key  "NRAK-xxxxxxxxxxxxxxxxxxxxxxxxxxxx" \
  --nr-account-id "1234567"
```

Total runtime: **5–15 minutes** depending on download speeds.

---

## Script Sections Explained

### Section 0 — Preflight Checks

**What it does:**
- Confirms OS is Ubuntu (reads `/etc/os-release`)
- Verifies required commands are available
- Checks `NR_API_KEY` and `NR_ACCOUNT_ID` are provided
- Warns (but does not fail) if RAM < 4 GB or disk < 20 GB

**Why:** Fail fast with clear messages rather than halfway through a 10-minute install.

---

### Section 1 — Install System Dependencies

**What it does:**
```bash
sudo apt-get install -y mysql-server etcd-server etcd-client curl jq
```

Then:
- **Stops and disables** the system `mysql` and `etcd` services — Vitess launches its own managed instances and they conflict with system-level ones.
- **Disables AppArmor** for `mysqld` by creating a symlink in `/etc/apparmor.d/disable/`. This is required because Vitess starts `mysqld` processes with custom flags and data directories that AppArmor restricts by default.

**Why AppArmor matters:** Without disabling it, Vitess's `mysqlctl` will fail silently or with cryptic `permission denied` errors when trying to initialize MySQL instances in `/tmp` or custom paths.

---

### Section 2 — Install Node.js 18 via nvm

**What it does:**
- Installs [nvm](https://github.com/nvm-sh/nvm) (Node Version Manager) if not already present
- Installs Node.js 18 via nvm
- Activates it for the current session

**Why:** VTAdmin (the Vitess web admin UI) requires Node.js to build its frontend. The `101_initial_cluster.sh` script attempts to build it automatically.

**Note:** nvm is installed to `~/.nvm` and sourced at session start. After the script runs, add this to your `~/.bashrc` or `~/.zshrc` if not already present:
```bash
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"
```

---

### Section 3 — Download and Install Vitess v23 Binaries

**What it does:**
1. Queries the [GitHub Releases API](https://api.github.com/repos/vitessio/vitess/releases) to find the latest `v23.x` release with a `linux_amd64.tar.gz` asset
2. Downloads it to a temp directory
3. Extracts to `/usr/local/vitess` (requires `sudo`)
4. Adds `/usr/local/vitess/bin` to `PATH` for the current session and appends to `~/.bashrc`

**Skip condition:** If `/usr/local/vitess/bin/vtgate` already exists, the download is skipped entirely.

**After install, key binaries available:**

| Binary | Purpose |
|--------|---------|
| `vtgate` | Query routing / MySQL protocol endpoint |
| `vttablet` | Per-MySQL-instance agent |
| `vtctld` | Topology management daemon |
| `vtctldclient` | CLI client for vtctld |
| `vtorc` | Automated failover orchestrator |
| `vtadmin` | Web-based admin UI backend |
| `mysqlctl` | MySQL lifecycle management for Vitess |

---

### Section 4 — Start Vitess Example Cluster

**What it does:**
1. Copies the bundled `examples/local/` directory from the Vitess install to `~/vitess-test`
2. Runs `101_initial_cluster.sh` which:
   - Starts **etcd** (topology store)
   - Starts **vtctld** (management)
   - Initializes and starts **3 MySQL instances + vttablets** (1 primary + 2 replicas)
   - Creates the `commerce` keyspace and `corder`/`customer` tables
   - Starts **vtgate** (query router on port 15306 for MySQL, 15001 for HTTP)
   - Starts **VTOrc** (orchestrator on port 16000)
   - Starts **VTAdmin** (admin UI on port 14201)
3. Polls `http://localhost:15001/debug/status` until vtgate responds (timeout: 120s)

**Skip condition:** If vtgate is already responding at `http://localhost:15001/debug/status`, the start is skipped.

**Environment variables set:**
- `VTROOT=/usr/local/vitess`
- `VTDATAROOT=~/vitess-test/vtdataroot`

---

### Section 5 — Install New Relic Infrastructure Agent

**What it does:**
1. Downloads and runs the [New Relic CLI installer script](https://download.newrelic.com/install/newrelic-cli/scripts/install.sh)
2. Invokes `newrelic install -n infrastructure-agent-installer` with your credentials

**Skip condition:** If `/etc/newrelic-infra/newrelic-infra.yml` already exists, the install is skipped.

**⚠️ Interactive note:** The `newrelic install` command may prompt for confirmation during installation. Watch the terminal and press **`y`** when asked. If you're automating this in CI/CD, consider pre-installing the agent separately with `--assume-yes` flags.

**What gets installed:**
- `/usr/bin/newrelic-infra` — the agent binary
- `/etc/newrelic-infra/newrelic-infra.yml` — main config with your license key
- `newrelic-infra.service` — systemd unit (auto-started)

---

### Section 6 — Configure Flex Integration for Vitess Metrics

**What it does:**
Creates `/etc/newrelic-infra/integrations.d/vitess-flex.yml` with a Flex configuration that scrapes Prometheus metrics from:

| Endpoint | Event Type | tablet.alias |
|----------|-----------|-------------|
| `http://localhost:15001/metrics` | `VitessVtgateSample` | — |
| `http://localhost:15100/metrics` | `VitessVttabletSample` | `zone1-0000000100` |
| `http://localhost:15101/metrics` | `VitessVttabletSample` | `zone1-0000000101` |
| `http://localhost:15102/metrics` | `VitessVttabletSample` | `zone1-0000000102` |

All events include `cluster.name: local-test` and `component` attributes. Vttablet events also include `keyspace: commerce`.

**How Flex Prometheus scraping works:**
`nri-flex` with `prometheus: enable: true` fetches the metrics endpoint, parses the Prometheus text format, and converts each metric family into attributes on the event. So `vitess_query_counts{keyspace="commerce", ...} 42` becomes an attribute `vitess_query_counts` (with label filters) on a `VitessVttabletSample` event.

**Config location:** `/etc/newrelic-infra/integrations.d/vitess-flex.yml`

---

### Section 7 — Restart Agent & Validate

**What it does:**
1. Restarts `newrelic-infra` to load the new Flex config
2. Waits 30 seconds
3. Queries the NR GraphQL API (`FROM SystemSample SELECT count(*) SINCE 2 minutes ago`) to confirm the agent is phoning home
4. Prints NRQL queries for you to verify Vitess events

---

### Section 8 — Summary

Prints a full summary of:
- All Vitess HTTP endpoints
- Running Vitess process PIDs
- NR One link, account ID, config files
- The teardown command

---

## Endpoints Reference

| Service | HTTP | gRPC | Purpose |
|---------|------|------|---------|
| vtgate | 15001 | 15991 | MySQL proxy + metrics |
| vtgate MySQL | 15306 | — | MySQL protocol endpoint |
| vtctld | 15000 | 15999 | Topology management |
| vttablet-100 | 15100 | 16100 | Primary tablet |
| vttablet-101 | 15101 | 16101 | Replica tablet |
| vttablet-102 | 15102 | 16102 | Replica tablet |
| VTOrc | 16000 | — | Orchestrator UI |
| VTAdmin | 14201 | 14200 | Admin web UI |
| etcd | 2379 | — | Topology store |

---

## Verifying Metrics in New Relic

### 1. Check agent health

```bash
sudo systemctl status newrelic-infra
sudo tail -50 /var/log/newrelic-infra/newrelic-infra.log
```

Look for lines like:
```
msg="Starting integration" name=nri-flex
msg="Sending data" integration=nri-flex events=4
```

### 2. Verify in NR Query Builder

Go to [New Relic One → Query Your Data](https://one.newrelic.com/data-exploration) and run:

```sql
-- Check vtgate metrics arrived
FROM VitessVtgateSample SELECT count(*) SINCE 5 minutes ago

-- Check vttablet metrics arrived
FROM VitessVttabletSample SELECT count(*) SINCE 5 minutes ago

-- Inspect what attributes are available
FROM VitessVttabletSample SELECT * LIMIT 1

-- Sample a specific metric
FROM VitessVtgateSample
SELECT latest(vitess_query_counts)
FACET component
SINCE 10 minutes ago
```

### 3. Expected timing

- Flex runs every **30 seconds** by default
- Allow **3–5 minutes** after the agent restart before querying
- If no data after 5 minutes, check the agent log for Flex errors

---

## Troubleshooting

### vtgate won't start

```bash
# Check the log
cat ~/vitess-test/vtdataroot/tmp/vtgate.INFO

# Common causes:
# - etcd not running: check ps aux | grep etcd
# - Port conflicts: sudo lsof -i :15001
```

### MySQL instances fail to initialize

```bash
# Check mysqlctl logs
ls ~/vitess-test/vtdataroot/tmp/
cat ~/vitess-test/vtdataroot/tmp/mysqlctl-*.INFO
```

Most likely cause: AppArmor not disabled. Re-run Section 1 or manually:
```bash
sudo ln -sf /etc/apparmor.d/usr.sbin.mysqld /etc/apparmor.d/disable/
sudo apparmor_parser -R /etc/apparmor.d/usr.sbin.mysqld
```

### No Vitess metrics in New Relic

1. Confirm vtgate metrics endpoint is reachable:
   ```bash
   curl -s http://localhost:15001/metrics | head -20
   ```
2. Check Flex config syntax:
   ```bash
   sudo cat /etc/newrelic-infra/integrations.d/vitess-flex.yml
   ```
3. Check agent log for Flex errors:
   ```bash
   sudo grep -i flex /var/log/newrelic-infra/newrelic-infra.log | tail -20
   ```
4. Restart and watch live:
   ```bash
   sudo systemctl restart newrelic-infra
   sudo journalctl -u newrelic-infra -f
   ```

### nvm not found after script runs

Source nvm manually or in a new shell:
```bash
source ~/.nvm/nvm.sh
nvm use 18
```

### Vitess binary download fails

If the GitHub API rate-limits you, download manually:
1. Go to https://github.com/vitessio/vitess/releases
2. Find the latest `v23.x` release
3. Download `vitess-*.linux_amd64.tar.gz`
4. Extract to `/usr/local/vitess`:
   ```bash
   sudo mkdir -p /usr/local/vitess
   sudo tar -xzf vitess-*.linux_amd64.tar.gz -C /usr/local/vitess --strip-components=1
   ```

---

## Teardown

To stop all Vitess processes and remove the Flex config (NR agent keeps running):

```bash
./setup-local-test.sh teardown
```

What teardown does:
1. `pkill -9` all Vitess-related processes (vtgate, vttablet, vtctld, vtorc, vtadmin, etcd started by Vitess)
2. Removes `~/vitess-test/vtdataroot` (MySQL data, logs, topology)
3. Removes `/etc/newrelic-infra/integrations.d/vitess-flex.yml`
4. Restarts `newrelic-infra` to stop scraping

**What teardown does NOT do:**
- Does NOT uninstall Vitess binaries from `/usr/local/vitess`
- Does NOT uninstall the New Relic agent
- Does NOT remove `~/vitess-test` (only `vtdataroot` inside it)
- Does NOT stop the system `mysql` or `etcd` services (they were already stopped in Section 1)

To fully clean up Vitess binaries:
```bash
sudo rm -rf /usr/local/vitess
```

To uninstall New Relic Infrastructure agent:
```bash
sudo apt-get remove newrelic-infra
```

---

## Assumptions & Known Limitations

| Assumption | Detail |
|------------|--------|
| **Vitess example ports** | The script assumes default ports from `examples/local/env.sh` (vtgate=15001, vttablet=15100/15101/15102). These have been stable since Vitess v19 but may change in future releases. |
| **3 vttablets** | The `101_initial_cluster.sh` example starts exactly 3 tablets with UIDs 100, 101, 102 in cell `zone1`. The Flex config matches these. |
| **Single keyspace** | The example creates one keyspace (`commerce`) with a single unsharded shard. |
| **NR Flex Prometheus** | Uses `nri-flex` with `prometheus.enable: true`. This requires `nri-flex` to be installed as part of the infrastructure agent (it is bundled since agent v1.10+). |
| **Interactive NR installer** | The `newrelic install` command may ask for confirmation. Unattended installs should use the agent's official apt method instead. |
| **Ubuntu only** | The script checks for Ubuntu and exits on other distros. The Vitess example scripts also assume Linux. |
| **Not production-ready** | This is a local development/testing setup. It uses no TLS, no auth, and the `vtdataroot` is in the home directory. Do not use in production. |
