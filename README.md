<p>
<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="assets/hero-dark-still.webp">
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/hero-light-still.webp">
  <source media="(prefers-color-scheme: dark)" type="image/avif" srcset="assets/hero-dark.avif">
  <source type="image/avif" srcset="assets/hero-light.avif">
  <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark-still.webp">
  <img src="assets/hero-light-still.webp" width="100%" alt="Agents forget. Files don't. The first line turns to dust and blows away. The second one stays.">
</picture>
</p>

Every coding agent starts the day with amnesia.<br>
This is the Claude Code setup that remembers for it.

[Install](#install) &nbsp;·&nbsp; [What's inside](#whats-inside) &nbsp;·&nbsp; [How it works](docs/how-it-works.md)


<br>

<h3><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-quiet-dark.svg"><img src="assets/t-quiet-light.svg" alt="The bug that says nothing"></picture></h3>

<p>
<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/quiet-still.webp">
  <source type="image/avif" srcset="assets/quiet.avif">
  <img src="assets/quiet-still.webp" width="100%" alt="One line changes in engine.js. Five other files needed the same change. They go dark one by one, and nothing reports it. A tag is written above the line, and threads of light run to the five files on its list.">
</picture>
</p>

Say you add a unit to a game and forget its picture. It shows up as nothing. No error, no red test, and weeks later someone asks why the new thing looks broken.

With [PACS](pacs), the agent leaves a note on the line that causes it, and the note leads to a list of the other places that have to change. The list is only what we know so far, so the agent still has to go and look.

Those are real files, cut to fit, from a game where [two AIs go to war](https://github.com/pietro-works/AIWars).

<br>

<h3><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-gate-dark.svg"><img src="assets/t-gate-light.svg" alt="Read first, then touch"></picture></h3>

<p>
<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/gate-still.webp">
  <source type="image/avif" srcset="assets/gate.avif">
  <img src="assets/gate-still.webp" width="100%" alt="A cursor tries to edit a file and hits glass. It reads AGENTS.md from top to bottom, the glass opens and the edit lands. The session is summarized and the glass closes again.">
</picture>
</p>

Notes are useless if nobody reads them. They're listed in the project's `AGENTS.md`, and an agent that hasn't read it to the end gets its edit blocked. When a long session is squeezed into a summary, the gate closes again. A summary of the notes is not the notes.

[What it doesn't catch](docs/how-it-works.md#known-limits)

<br>

<h3><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-why-dark.svg"><img src="assets/t-why-light.svg" alt="Write down why"></picture></h3>

<p>
<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="assets/log-dark-still.webp">
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/log-light-still.webp">
  <source media="(prefers-color-scheme: dark)" type="image/avif" srcset="assets/log-dark.avif">
  <source type="image/avif" srcset="assets/log-light.avif">
  <source media="(prefers-color-scheme: dark)" srcset="assets/log-dark-still.webp">
  <img src="assets/log-light-still.webp" width="100%" alt="One line from my change log slides past and stops at each part. README.md, what changed. Too long to read, why. 3,310 to 398 words, before and after. Install still works, what has to stay true. Install and gate tests, how it was checked. Pass, did it work.">
</picture>
</p>

Git knows what changed. It rarely knows why, or what had to stay true. So the rule is [one line per change](components/change-log.md) that says both, plus how it was tested. "Not run" is an allowed answer. Leaving it blank isn't.

<br>

<h3><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-break-dark.svg"><img src="assets/t-break-light.svg" alt="Break your own fix"></picture></h3>

Before I see a fix, the agent has to [try to break it](components/adversarial-analysis.md). *A fix built on an unverified assumption is a guess wearing a confidence costume.*

<br>

<h3><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-human-dark.svg"><img src="assets/t-human-light.svg" alt="Say it like a person"></picture></h3>

<p>
<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="assets/human-dark-still.webp">
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/human-light-still.webp">
  <source media="(prefers-color-scheme: dark)" type="image/avif" srcset="assets/human-dark.avif">
  <source type="image/avif" srcset="assets/human-light.avif">
  <source media="(prefers-color-scheme: dark)" srcset="assets/human-dark-still.webp">
  <img src="assets/human-light-still.webp" width="100%" alt="A sentence full of stock phrases loses them one by one. What is left closes up into: We fixed the login.">
</picture>
</p>

Anything the public reads goes through [HUMANIZE.md](https://humanize.md), including this page.

<br>

<h3 id="whats-inside"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-inside-dark.svg"><img src="assets/t-inside-light.svg" alt="What's inside"></picture></h3>

<table>
<tr><td><a href="instructions"><code>instructions/</code></a></td><td>The rules my agents start every session with</td></tr>
<tr><td><a href="components"><code>components/</code></a></td><td>Most of those rules as separate files, if you only want one</td></tr>
<tr><td><a href="pacs"><code>pacs/</code></a></td><td>The notes, the gate, and a check for notes that went stale</td></tr>
<tr><td><a href="clog"><code>clog/</code></a></td><td>Writes the one line per change</td></tr>
</table>

<br>

<h3 id="install"><picture><source media="(prefers-color-scheme: dark)" srcset="assets/t-install-dark.svg"><img src="assets/t-install-light.svg" alt="Install"></picture></h3>

You need `bash`, `python3`, `jq`, `rg` and `yq`.

```bash
git clone https://github.com/pietro-works/Workflow.git && cd Workflow
./install.sh
```

That only prints the plan. If you like it:

```bash
./install.sh --apply
```

You get the gate, the `pacs` and `clog` commands, and the notes rule added to your `~/.claude/CLAUDE.md`. If you don't have that file, create an empty one first. Your own hooks stay, and everything it edits gets a backup.

Then run `pacs init` in a project and start a new Claude Code session. The gate wakes up with the first note. Only the gate is enforced. The other rules are plain text, so copy the ones you like.

[How it works](docs/how-it-works.md) &nbsp;·&nbsp; [How to remove it](docs/how-it-works.md#uninstall) &nbsp;·&nbsp; [MIT licensed](LICENSE)

<br>

<div align="center">
<a href="https://pietro.works"><img src="assets/pietro.webp" width="80" height="80" alt="Pietro Impagliazzo"></a>
<br>
<a href="https://pietro.works">Pietro Impagliazzo</a>
<br>
<sub><a href="mailto:amazing@pietro.works">amazing@pietro.works</a> &nbsp;·&nbsp; <a href="https://www.linkedin.com/in/pietro-works/">LinkedIn</a></sub>
<br>
<sub>Wrocław, Poland &nbsp;·&nbsp; <a href="https://pietro.works/cv/">CV</a> &nbsp;·&nbsp; <a href="https://pietro.works/in/design-automation/">Design automation</a></sub>
</div>
