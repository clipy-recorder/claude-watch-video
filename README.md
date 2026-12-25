<p align="center">
  <img width="120" height="120" src="assets/clipy-logo.png" alt="Clipy logo">
</p>

<h1 align="center">Claude Watch Video</h1>

<p align="center">
  <b>Let Claude watch videos.</b><br>
  Give Claude Code a YouTube video, a Loom link or a video file, ask a question, and get an answer
  with the timestamps that back it up.
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#watch-it-in-90-seconds">Video</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#faq">FAQ</a> ·
  <a href="https://github.com/clipy-recorder/clipy">Clipy on GitHub</a>
</p>

<p align="center">
  <a href="https://github.com/clipy-recorder/claude-watch-video/actions/workflows/ci.yml"><img src="https://github.com/clipy-recorder/claude-watch-video/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/clipy-recorder/clipy"><img src="https://img.shields.io/github/stars/clipy-recorder/clipy?label=Clipy%20on%20GitHub&style=social" alt="Clipy on GitHub"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License: Apache-2.0"></a>
  <img src="https://img.shields.io/badge/account-not%20needed-brightgreen" alt="No account needed">
</p>

---

```text
/watch https://www.youtube.com/watch?v=<id> what are the three setup steps?
/watch https://www.loom.com/share/<id> list every bug the speaker points out
/watch ./demo.mov summarize this
```

**Can Claude watch videos?** Not on its own: Claude Code can't open a YouTube link or play a video file. This
repo gives it a `/watch` command that can. The video becomes a timestamped transcript with key moments (and,
for video files, a screenshot of each), and Claude answers from that, citing timestamps you can check in
seconds.

- **No account, no login.** YouTube captions and Loom transcripts are fetched on your machine.
- **Video files are transcribed on your machine** with an on-device speech model.
- Works in **Claude Code**, and with **Codex, Cursor, Windsurf and OpenCode**.

It is powered by [**Clipy**](https://github.com/clipy-recorder/clipy), the open-source, AI-native screen
recorder (Apache-2.0). This repo is the setup kit: installers, docs and tests. The `/watch` plugin itself lives
in the [Clipy repo](https://github.com/clipy-recorder/clipy/tree/main/plugins/watch).

## Watch it in 90 seconds

<a href="https://clipy.online/video/f8lshuommnk5"><img src="assets/oss-guide-video.jpg" alt="Play the 90-second guide: install the Clipy CLI, record locally, turn every take into an AREC, hand it to your AI agent, and /watch any video"></a>

[Play the guide](https://clipy.online/video/f8lshuommnk5), or let Claude watch it: hand it the
[agent-readable version](https://clipy.online/video/f8lshuommnk5.arec).

## Install

**Claude Code on macOS, Linux or WSL**

```bash
curl -fsSL https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.sh | bash
```

**Claude Code on Windows (PowerShell)**

```powershell
irm https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.ps1 | iex
```

Then **restart Claude Code**. The installer checks for Node.js 18.17+ and Claude Code, adds the Clipy plugin
marketplace and installs `/watch`. Nothing else. [Read install.sh](install.sh) or [install.ps1](install.ps1)
before you run it; re-running is safe.

<details>
<summary><b>Codex, Cursor, Windsurf or OpenCode</b></summary>

```bash
curl -fsSL https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.sh | bash -s -- --agent codex
```

```powershell
$env:CLIPY_AGENT = "codex"; irm https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.ps1 | iex
```

Use `cursor`, `windsurf` or `opencode` in place of `codex`. This installs the Clipy skill for that agent
(`npx @clipy/cli agents install codex`). Then paste a video link and ask.

Gemini CLI has its own extension:
[plugins/gemini-watch](https://github.com/clipy-recorder/clipy/tree/main/plugins/gemini-watch).

</details>

<details>
<summary><b>By hand, inside Claude Code</b></summary>

This repo is a Claude Code plugin marketplace:

```text
/plugin marketplace add clipy-recorder/claude-watch-video
/plugin install watch@claude-watch-video
```

Or from Clipy's own marketplace, which the installers use (pick one of the two, not both):

```text
/plugin marketplace add clipy-recorder/clipy
/plugin install watch@clipy
```

Either way you get the same plugin, straight from the
[Clipy repo](https://github.com/clipy-recorder/clipy/tree/main/plugins/watch).

</details>

<details>
<summary><b>Installer options</b></summary>

| install.sh | install.ps1 | What it does |
| --- | --- | --- |
| *(none)* | *(none)* | Install `/watch` in Claude Code |
| `--agent codex` | `-Agent codex` or `CLIPY_AGENT=codex` | Install for `codex`, `cursor`, `windsurf` or `opencode` instead |
| `--local-files` | `-LocalFiles` | Also download the on-device speech model now (about 140 MB) instead of on first use |
| `--dry-run` | `-DryRun` | Print every command without running it |
| `CLIPY_CLI_VERSION=0.21.0` | `$env:CLIPY_CLI_VERSION="0.21.0"` | Pin the Clipy CLI version |

</details>

## Use it

In any Claude Code session:

```text
/watch <YouTube link | Loom link | path to a video file> <your question>
```

You don't even need the command: paste a video link and ask, and Claude reaches for the watch skill by itself.
If another plugin also has a `/watch`, use the full name, `/watch:watch`.

### Things to try

| Video | Ask |
| --- | --- |
| A coding tutorial on YouTube | "Implement what this video builds, in our stack." |
| A conference talk | "Give me the five key ideas, with timestamps." |
| A teammate's Loom with feedback | "Turn this into a checklist, then do the code changes." |
| A user's bug video (`.mov` / `.mp4`) | "Reproduce this bug and find the cause." |
| A product demo from a competitor | "List every feature they show and when." |
| A long meeting recording | "What was decided, and who owns each action item?" |
| A setup walkthrough | "Turn this into a step-by-step README section." |

## How it works

```text
 YouTube link ──► captions, fetched on your machine ─┐
 Loom link    ──► transcript, fetched on your machine ┼──► recording.arec ──► Claude reads it
 video file   ──► on-device speech-to-text,           │    (Markdown: transcript,
                  key moments, one frame each ────────┘     key moments, frames)
```

Under the hood, `/watch` runs the Clipy CLI (`@clipy/cli`):

```bash
clipy context import "https://www.youtube.com/watch?v=<id>"   # YouTube or Loom
clipy context import ./demo.mov --local                        # a file on your machine
```

Each import writes a folder with **`recording.arec`**, an [AREC](https://arecformat.org) file: in effect, the
video turned into Markdown, with the timestamped transcript, the key moments and links to a screenshot of each.
Claude reads that instead of the raw video, so it is fast and cheap on tokens, and every answer can point at
a timestamp.

An abridged, illustrative example:

```markdown
# How to deploy a Next.js app

## Transcript
[00:01:12] First, create a project and connect your Git repository.
[00:02:40] Add your environment variables before the first deploy, or the build fails.
[00:04:05] Every push to main now deploys automatically.

## Key moments
- 00:01:12  Connecting the repository
- 00:02:40  Environment variables screen        frames/000000160000.jpg
```

For a real file, see the
[sample recording.arec](https://github.com/clipy-recorder/clipy/blob/main/docs/examples/sample/recording.arec)
and its [annotated walkthrough](https://github.com/clipy-recorder/clipy/blob/main/docs/arec-walkthrough.md).

### Video to Markdown, for any tool

The same command works outside an agent, so you can turn a video into Markdown for anything that reads files:

```bash
npx @clipy/cli@latest context import "https://www.youtube.com/watch?v=<id>"
```

Attach the resulting `recording.arec` in ChatGPT, Claude or Gemini, or commit it next to your docs.

## Privacy

- YouTube captions and Loom transcripts are fetched on your machine. No Clipy account, no login.
- A video file is transcribed on your machine with an on-device model. Nothing is uploaded to Clipy.
- `--sync` is optional and needs a Clipy account: it saves the transcript, the AREC and selected frames (never
  the video) to your private Clipy library, so your agents can search it later. `/watch` never adds it unless
  you ask.
- What gets downloaded: the Clipy CLI from npm when it isn't installed; on the first YouTube or Loom import,
  Clipy's copy of yt-dlp from yt-dlp's GitHub releases into `~/.clipy/bin`; on the first video-file import,
  after asking you, the speech model (about 104 MB) and its engine (about 35 MB).

Full details: [plugins/watch privacy](https://github.com/clipy-recorder/clipy/tree/main/plugins/watch#privacy).

## FAQ

**Can Claude watch YouTube videos?**
Yes, with this plugin. `/watch <YouTube link>` fetches the video's captions on your machine and Claude answers
from the timestamped transcript.

**Can Claude Code analyze a video file?**
Yes. `/watch ./video.mp4` transcribes it on your machine, picks the key moments and extracts a screenshot of
each, so Claude can read what was said and see what was on screen at those moments.

**What about a YouTube video with no captions?**
`/watch` uses the video's captions. If it has captions in another language, Claude retries with that language.
If it has none, `/watch` the video file instead, or give it a caption file (`.vtt` or `.srt`).

**Does it work in other languages?**
Yes. Ask for a caption language (Claude passes `--language es`, for example). For video files, the
`multilingual` on-device model covers many languages.

**Is it free?**
Yes. The plugin, the Clipy CLI and this repo are free and open source (Apache-2.0), and no account is needed.

**Does it work with Codex, Cursor or Gemini CLI?**
Codex, Cursor, Windsurf and OpenCode: use `--agent`. Gemini CLI: use the
[gemini-watch extension](https://github.com/clipy-recorder/clipy/tree/main/plugins/gemini-watch).

**Can Claude watch my screen too?**
Yes, with the sibling repo [claude-code-screen-recorder](https://github.com/clipy-recorder/claude-code-screen-recorder):
press Record, show Claude something while you talk, and press stop.

## Learn more

- [Can Claude watch videos?](https://clipy.online/learn/can-claude-watch-videos) What Claude takes today, and
  what works instead.
- [Let your AI agents watch videos](https://clipy.online/ai-watch-videos): the same thing for Codex, Cursor and
  chat apps.
- [Clipy for Claude Code](https://clipy.online/for/claude-code): show Claude your own screen.

Want your own recordings to work this way too, with a link you can send to anyone?
[Hosted Clipy](https://clipy.online) has a 7-day free trial, no card needed.

## Troubleshooting

```bash
npx -y @clipy/cli@latest doctor --local
```

- **`/watch` isn't there:** restart Claude Code, then check `claude plugin list` shows `watch@clipy` enabled.
- **"no speech model downloaded" for a video file:** run
  `npx @clipy/cli@latest models download english-fast` and `npx @clipy/cli@latest speech install`, or re-run
  the installer with `--local-files`.
- **"no captions" for a YouTube video:** see the FAQ above.
- **Node.js too old:** install 18.17 or later from [nodejs.org](https://nodejs.org).
- Still stuck? [Open an issue in the Clipy repo](https://github.com/clipy-recorder/clipy/issues/new/choose)
  with the output of `doctor --local`.

## Uninstall

```bash
claude plugin uninstall watch@clipy
claude plugin marketplace remove clipy     # only if you don't use other Clipy plugins
npx -y @clipy/cli@latest agents uninstall codex   # if you used --agent
```

## Contributing

Issues and pull requests are welcome here for the installers and docs. For `/watch` itself and the AREC
format, head to the [Clipy repo](https://github.com/clipy-recorder/clipy). Run the tests with
`bash tests/install.test.sh` or `pwsh -File tests/install.test.ps1`.

If this saved you from scrubbing through a video, a ⭐ on [Clipy](https://github.com/clipy-recorder/clipy)
helps others find it.

## License

Apache-2.0. See [LICENSE](LICENSE).

---

<sub>This is an independent open-source project by Clipy. It is not affiliated with, endorsed by or sponsored
by Anthropic, YouTube or Loom. Claude and Claude Code are trademarks of Anthropic, PBC.</sub>
