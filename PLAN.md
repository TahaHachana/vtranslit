# Plan: a V transliteration module, coached through a kanban.rs board

## Context

V has no transliteration module (turning `Crème Brûlée` into `Creme Brulee`), which
blocks stage 5 of Shipwright's V track. You want to build one yourself as a
practice project, learning the way Shipwright teaches: task cards with a goal,
steps, hints and a "done when", where **you write the code and I coach**. I write
the cards, review your work and run the checks before a card is done. Tasks live
in [kanban.rs](https://kanban.rs) (local, file-based, with an MCP server), and the
board file is committed in the new repo.

Facts that shape the plan (from kanban.rs docs, and checked on this machine):
- Neither `kanban` nor `kanban-mcp` is installed. V 0.5.2 is (`/usr/local/bin/v`).
- `kanban-mcp <board.json>` is a stdio MCP server. Claude Code loads it from a
  project `.mcp.json`. Its tools include `tool_create_board`, `tool_create_column`,
  `tool_create_card`, `tool_update_card`, `tool_move_card`, `tool_set_card_parent`
  and `tool_create_sprint`.
- Cards have a markdown description, a priority, points, a status, a due date, and
  parent/child links. There are no labels, comments or checklists, so the
  checklist goes in the description and subtasks become child cards.

## Step 0: tooling (you run these; they install software)

1. `cargo install kanban-cli`, then check for `kanban-mcp`:
   - `cargo install --list | grep -A4 '^kanban'`: the binaries the crate installed
   - `command -v kanban-mcp && kanban-mcp --help`

   If it's missing:
   `cargo install --git https://github.com/kanban-rs/kanban kanban-mcp`, then repeat
   both checks.
2. Create the repo `~/Documents/src/vtranslit` with `git init -b main`
   and `mkdir .kanban`.
3. I write `.mcp.json` there:
   `{"mcpServers":{"kanban":{"command":"kanban-mcp","args":[".kanban/board.json"]}}}`.
4. Start Claude Code **in that repo** and approve the project MCP server. The tools
   only appear in a new session. I confirm with `tool_list_boards`.

## Where things run

| On the host | In the dev container (Podman) |
|-------------|-------------------------------|
| Claude Code, `kanban-mcp`, the `kanban` TUI, `gh` and `git push` (SSH, already logged in) | V (latest master), gcc, git, all coding, tests, `v fmt`/`v vet` |

- The repo is bind-mounted, so the container and the host see the same files,
  including `.kanban/board.json`. No MCP inside the container.
- No `gh` in the container: GitHub work isn't part of the build toolchain, and a
  token stored in the container would be lost on every rebuild.
- `.devcontainer/devcontainer.json`: the `mcr.microsoft.com/devcontainers/base:trixie`
  image and a `postCreateCommand` script (`post_create.sh`) that builds V from
  **master** (`git clone --depth 1 https://github.com/vlang/v`, `make`, symlink).
  V isn't pinned: each rebuild takes the latest master, and each review records
  the `v version` it ran on. (Pinning an old tag was tried and dropped: `make`
  always bootstraps from the latest `vlang/vc`, which can't build older tags.)
- You work with `devcontainer up --workspace-folder . --docker-path podman`
  and `devcontainer exec --workspace-folder . --docker-path podman bash`.
- In review, I run the "done when" commands **inside the container** with
  `devcontainer exec … v test .`, so I check exactly your environment.
- Writing the dev container is itself an M0 card (you write it, like Shipwright
  stage 1). Until it exists, only step 0 runs on the host.

## Board design (I create it through MCP)

- Board `vtranslit`, card prefix `VT`, so cards are VT-1, VT-2…
- Columns: **Backlog → Ready → In progress → Review → Done**. WIP limit of 1 on
  In progress.
- **Sprints = milestones** (below). Only the current one is active.
- Card description template (markdown):
  - **Goal** and **Why it matters**
  - **Steps**: a checklist
  - **Hints**: from a nudge to a near-answer, kept short
  - **Done when**: exact commands and expected output (`v test .`, `v vet .`,
    `v fmt -verify .`)
- Bigger cards get child cards (`tool_set_card_parent`).

## The loop

1. I move the next card to Ready and tell you its ID.
2. You move it to In progress (TUI `kanban .kanban/board.json`, or ask me), do it,
   commit, then move it to Review and tell me.
3. I review: I read the diff and run the "done when" commands. Then I either move it
   to Done with short feedback, or back to In progress with specific notes.
4. I never write the module's code unless you ask for a specific bit.

## Milestones (sprints) and their cards

- **M0 Setup**: install tools, repo, board, then the **dev container** with V
  from master (done when: `devcontainer exec … v version` prints a V version).
  Then, inside it: `v init`, `v.mod`, MIT/BSD license, `.editorconfig`, and a
  first commit pushed to GitHub.
- **M0.5 Specification** (before any code): `SPEC.md` plus `spec/vectors.json`,
  in the style of Shipwright's `src/spec/slug.md`. I write a draft card with the
  open questions, **you make the decisions**, and I review the result for gaps
  and contradictions. Contents:
  - **Scope**: the exact code point ranges each version covers (v0.1:
    U+0080–U+017F).
  - **Mapping rules**: one rune can become several letters (`ß`→`ss`, `Æ`→`AE`);
    case follows the source (`Æ`→`AE`, `æ`→`ae`); language-neutral, so `ä`→`a`,
    not German `ae`, with the reason documented.
  - **Combining marks**: decomposed input (`e` + U+0301) gives `e`, the same as
    `é`.
  - **Unknown runes**: `rune_to_ascii` returns none. `to_ascii` drops them, or
    replaces them with a caller-chosen string (decide which is the default).
  - **ASCII passes through unchanged**, and the output is always ASCII.
  - **API**: names, signatures, error behaviour.
  - **Stability**: which changes are breaking. Changing an existing mapping is a
    major version; adding new ranges is a minor version.
  - **Vectors**: a JSON format (`name`, `input`, `expected`, optional `options`)
    that the tests load, so the spec and the tests can't drift apart.
  - Done when: every rule has at least one vector, including the Shipwright slug
    cases (`Crème Brûlée`, `Straße`, `Ærøskøbing`, `Łódź`).
- **M1 API and Latin-1**: design `translit.to_ascii(s string) string` and
  `translit.rune_to_ascii(r rune) ?string`, as `SPEC.md` defines them. Build the U+00C0–U+00FF table
  (`ß→ss`, `Æ→AE`, `ø→o`…). Unknown runes return none, and the caller decides.
  Add `_test.v` table tests.
- **M2 Latin Extended-A and the slug vectors**: U+0100–U+017F (`Ł→L`, `ł→l`, `ő→o`…).
  A test runs every `unicode: true` case from Shipwright's `src/spec/vectors.json`
  through a tiny slugify inside the test. Add a property-style test: the output is
  always ASCII.
- **M3 Quality and docs**: `v fmt`, `v vet`, `-prod` build, `v doc` comments,
  README with usage, CHANGELOG, CI with `vlang/setup-v@v1.7` (Linux, macOS,
  Windows).
- **M4 Release v0.1.0**: tag, publish on VPM, use it from a scratch project by git
  and by VPM name. That unblocks Shipwright's V track stage 5.
- **M5 Greek** and **M6 Cyrillic** (optional): ISO 843 and a chosen Cyrillic
  scheme (decide and document which one), v0.2 / v0.3 releases.

Only M0's cards are fully written at the start. I write each next milestone's
cards when the current one ends, so they reflect what you learned. Later
milestones begin as one-line Backlog cards.

## Files I will create or touch

- `~/Documents/src/vtranslit/.mcp.json` (after you approve the plan)
- `~/Documents/src/vtranslit/.kanban/board.json` (written by kanban-mcp, committed)
- Nothing in `shipwright` changes now. Its V track picks up the module later.

## Verification

- After M0: `devcontainer up` succeeds with Podman, and `v version` works inside it.
- After step 0: `tool_list_boards` works in the new session, and the board shows
  in `kanban .kanban/board.json` (TUI) with the columns and the M0 cards.
- Per card: the "done when" commands pass on your commit, and I run them myself
  in review.
- End of M2: the Unicode slug vectors pass. End of M4: a fresh project imports the
  module from VPM and transliterates `Crème Brûlée` to `Creme Brulee`.
