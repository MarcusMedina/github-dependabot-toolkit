# github-dependabot-toolkit

Three small `gh`-CLI scripts for keeping Dependabot under control across every
repo you own — not just one at a time.

```bash
list-dependabot-issues.sh MarcusMedina
enable-github-security.sh MarcusMedina
merge-dependabot-prs.sh MarcusMedina --dry-run
```

Born out of a late-night cleanup pass across ~60 repos where clicking through
GitHub's UI one repo at a time was clearly not going to happen.

## What each script does

### `list-dependabot-issues.sh <owner>`

Lists every repo (public or private, user account or org) that has open
Dependabot alerts, with a count and the worst severity present. Read-only —
makes no changes.

```
REPO                                     ALERTS  WORST SEVERITY
----                                     ------  --------------
readme-maker                                 30  critical
midnight-chimes                              30  high

Total open alerts across MarcusMedinaPro: 60
```

### `enable-github-security.sh <owner> [--dry-run]`

Turns on every free GitHub security feature, repo by repo:

- **Dependabot alerts** + **Dependabot security updates** — free on every repo, public or private
- **Secret scanning** + **push protection** + **validity checks** — free on *public* repos only
- **Code scanning (CodeQL default setup)** — free on *public* repos only, and only added
  if the repo has no analysis configured yet, so it won't fight an existing custom
  CodeQL/SAST workflow

Private repos get Dependabot; the secret/code-scanning columns show `skip
(private, needs paid GHAS)` since those require GitHub Advanced Security on
private repos.

### `merge-dependabot-prs.sh <owner> [--dry-run]`

Finds every open Dependabot PR across all your repos and merges the ones that
are actually safe to merge:

- Clean, mergeable, no failing checks → squash-merged, branch deleted
- Merge conflict → gets a `@dependabot rebase` comment instead of being forced
- Failing checks → left alone, reported as skipped

Nothing gets merged blind — it checks `gh pr checks` first.

## Installation

Needs the [GitHub CLI](https://cli.github.com/) (`gh`), authenticated
(`gh auth login`), plus `jq`.

```bash
git clone https://github.com/MarcusMedina/github-dependabot-toolkit.git
cd github-dependabot-toolkit
chmod +x *.sh
sudo cp *.sh /usr/local/bin/
```

That puts all three on your `PATH`, so you can run them from anywhere:

```bash
list-dependabot-issues.sh <your-github-username-or-org>
```

### Windows

`gh` and these scripts are Bash — on Windows, run them from **Git Bash**
(installed alongside [Git for Windows](https://git-scm.com/download/win)), not
PowerShell or cmd.

1. Install [GitHub CLI for Windows](https://cli.github.com/) and run `gh auth login`
2. Open **Git Bash**
3. Clone and run the scripts exactly as above — `chmod +x` and the scripts
   themselves work fine under Git Bash's Unix-ish environment
4. There's no real Windows equivalent of `/usr/local/bin` on `PATH` by
   default, so either:
   - run the scripts from wherever you cloned the repo (`./list-dependabot-issues.sh ...`), or
   - copy them into a folder you've already added to your Windows `PATH`, or
   - add the cloned folder itself to `PATH` (System Properties → Environment
     Variables → Path → New → path to the cloned repo)

`jq` isn't bundled with Git Bash — install it separately (e.g. via
[Chocolatey](https://chocolatey.org/): `choco install jq`, or grab a binary
from [jqlang.org](https://jqlang.org/download/) and put it somewhere on `PATH`).

## Requirements

- [`gh`](https://cli.github.com/) — authenticated (`gh auth login`)
- [`jq`](https://jqlang.org/)
- Bash (native on Linux/macOS, Git Bash on Windows)

## License

MIT

---

Made by [Marcus Ackre Medina](https://marcusmedina.pro) — teacher, mentor,
and someone who apparently cleans up Dependabot alerts for fun on a Friday
night.

- 🌐 [marcusmedina.pro](https://marcusmedina.pro)
- 👤 [github.com/MarcusMedina](https://github.com/MarcusMedina) — personal projects, demos, experiments
- 📦 [github.com/MarcusMedinaPro](https://github.com/MarcusMedinaPro) — published NuGet packages and other public work
