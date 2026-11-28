# mantis-safe-skills

A free gift for the communities I learn in. No catch, nothing to buy.
If the installer fails for you, open an issue on this repository and I'll fix it for everyone.

Google published an open-source security toolkit called Mantis
([github.com/google/mantis](https://github.com/google/mantis), Apache-2.0). Its skills
teach an AI coding agent to review a codebase the way a security researcher would:
map the architecture, build a threat model, look for real flaws, and argue against its
own findings.

Mantis can also write exploit code and run it to prove a bug is real. Google's own
README says to do that only in isolated environments, never on a machine with sensitive
data. Most of us run Claude Code on the same laptop where our clients' files live.

So this package installs only the part that reads and reasons, into your own Claude Code.
The longer story of why and how: [Run Google Mantis safely](https://jacobolopezcortijo.com/en/blog/run-google-mantis-safely).
Spanish version: [LEEME.md](LEEME.md).

This is a community package. It is not made or endorsed by Google or Anthropic.

## What gets installed

Eight of Google's 19 skills, downloaded from Google's repository at one fixed version
(commit `f21cd11`), each file checked against a SHA-256 hash before anything is copied:

architecture, threat-model, plan, researcher, dedupe, review, critic, chain

Plus one skill I wrote, `mantis-safe-summary`. It lists what the review found, sorted by
how serious the researcher thought each one was and what the critic said about it, under
a heading that says UNVERIFIED, NOT REPRODUCED in large letters, because nothing in it
has been proven.

## What is left out, and why

| Skill | Why it is not installed |
|---|---|
| reproduce, patch, meta-agent | they write and run exploit or patch code |
| history, structural-index, summarize | they run scripts against your code or call an AI API from a script |
| advise, reflect, pipeline-adapter | they need Google's full harness to do anything |
| calibrate, report | without reproduce they rate every finding LOW and the report drops it, so you always get an empty report |

I measured that last one before cutting it: Google's scoring rules cap every finding that
was not reproduced at LOW, and the report leaves out anything unreproduced or LOW.

If you want all of it, read [FULL-MODE.md](FULL-MODE.md) first.

## Install

Download this repository (green "Code" button, then "Download ZIP") and unzip it.

Windows, in PowerShell inside the unzipped folder:

```
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

macOS, Linux or WSL, in a terminal inside the unzipped folder:

```
bash install.sh
```

The installer never overwrites a folder you already have. If a file does not match its
hash, it stops and installs nothing. To remove everything it added:
`install.ps1 -Uninstall` or `bash install.sh --uninstall`. It only deletes folders it
installed and you have not changed.

## Use it

1. Open the project you want to review, ideally a copy or a clean git checkout.
2. Add `workspace/` to your `.gitignore`. The skills write all their notes there.
3. Create an empty file `workspace/learnings.jsonl` (the architecture skill needs it).
4. In a new Claude Code session, ask for the steps in order:
   architecture, threat-model, plan, researcher, dedupe, review, critic,
   then mantis-safe-summary.
5. Read `workspace/report/safe-summary-latest.md`.

What it costs: I ran it end to end on a real web project of 339 files. It took about
25 minutes and about 400,000 tokens. Check your plan's limits before you start on
something bigger.

Two honest warnings:

- A few of these skills ask Claude to write a small Python helper to merge JSON files.
  That code is written by the AI, not taken from your project. Claude Code asks you
  before running any command. Read each one before you say yes.
- The findings are hypotheses. Some will be wrong. Check them with someone who knows
  the code before you act on them, and never send them to anyone as facts.

## If something goes wrong

If the installer fails for you, open an issue on this repository, or write to me, even if
you never hire me for anything. I'll answer you myself and fix it for everyone.

One thing I won't do is judge your findings. Whether a finding is real is a question for a
security specialist who knows your code.

Talk soon, Jacobo López-Cortijo ([jacobolopezcortijo.com](https://jacobolopezcortijo.com))

## Credits and license

The eight Mantis skills belong to Google and are under Apache-2.0. This package does not
copy or change them; the installer downloads them from Google. See [NOTICE](NOTICE).
My own files (installers, manifest, mantis-safe-summary, docs) are also under
Apache-2.0, see [LICENSE](LICENSE).
