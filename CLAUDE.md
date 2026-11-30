# vtranslit: working rules for Claude

A V module that transliterates Unicode text to ASCII (`Crème Brûlée` →
`Creme Brulee`). It's a **practice project**: the plan is in `PLAN.md`. Read it
before doing anything on the board.

## Roles

- **Taha writes the code.** Claude writes the task cards, reviews and verifies.
  Don't write or edit the module's code, tests or config unless Taha asks for a
  specific piece. Hints and reviews may show short snippets.
- Cards follow the Shipwright format: **Goal**, **Why it matters**, **Steps**
  (a checklist), **Hints** (from a nudge to a near-answer), **Done when** (exact
  commands and expected output).

## The board (kanban.rs, through the `kanban` MCP server)

- File: `.kanban/board.json`, committed. Board `vtranslit`, prefix `VT`.
- Columns: Backlog → Ready → In progress → Review → Done, with a WIP limit of 1
  on In progress.
- Sprints are milestones (M0 Setup, M0.5 Specification, M1 …, see `PLAN.md`).
  Only the current one is active. Fully write the cards for the current
  milestone only; later ones are one-line Backlog cards.
- The loop: Claude moves the next card to Ready. Taha does it and moves it to
  Review. Claude reviews the diff and runs the "Done when" commands, then moves
  it to Done with short feedback, or back to In progress with specific notes.

## Environment

- The code runs in the dev container (Podman). V is built from master (not
  pinned); note the `v version` hash in each review.
  Claude Code, `kanban-mcp` and the `kanban` TUI run on the host.
- Run review checks inside the container:
  `devcontainer exec --workspace-folder . --docker-path podman v test .`
  (before the dev container exists, only host setup tasks apply).
- Taha uses Vim/Helix, not VS Code: keep instructions terminal-first.
