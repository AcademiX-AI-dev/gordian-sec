# gordian-sec
gordian-sec
# gordian-sec

> *"Cut through the corporate spin. In systems engineering, things are binary: 1 or 0."*

**gordian-sec** is a 100% POSIX/Bash CLI cybersecurity and vulnerability simulator built for Linux engineers, sysadmins, and security practitioners — **not cyberpoliticians**.

Inspired by Alexander the Great's Gordian Knot, it eliminates bloated runtimes, Python dependencies, and "boardroom PR" dilemmas, leaving pure technical artifacts, logs, binaries, progress tracking, and deterministic SHA-256 verification.

## Features
- **Zero Python / Zero Bloat:** Pure Bash + standard UNIX utilities (`grep`, `awk`, `sed`, `sha256sum`).
- **Deterministic Grading & Score Tracking:** Answers are verified against SHA-256 hashes and tracked locally via `./gordian.sh score` — no broken multiple-choice shuffle bugs.
- **Interactive Scenario Wizard:** Create new CVE/CWE labs directly from the terminal with `./gordian.sh new`.
- **OpenCode Ready:** Includes `AGENTS.md` to turn OpenCode CLI into a technical incident engine that can generate new CVE/CWE scenarios on demand.

## Quick Start
```bash
cd ~/gordian-sec
./gordian.sh list
./gordian.sh load 01
./gordian.sh check 01 1 "185.220.101.42"
./gordian.sh score
./gordian.sh new
```

## Credits & Attribution
- **Concept, Philosophy & Project Lead:** Developer of **AcademiX GNU/Linux** (originator of the *"cyberpolitician"* term and the anti-bloat, UNIX-first design vision).
- **CLI Engine Architecture & Bash Implementation:** Co-designed and generated with **Google AI (Gemini)**.
