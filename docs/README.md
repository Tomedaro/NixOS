# Writing these docs

AI agents read these docs more than people do. `AGENTS.md` at the repository
root is loaded into every agent session. Each file here is read only when the
task matches its row in the `AGENTS.md` "Read when" table.

## Rules

- Describe how things are now. Leave history, dated logs, verification diaries
  and old store paths out: they belong in commit messages and pull requests.
- Change a doc in the same commit as the behaviour it describes. Delete what is
  no longer true instead of marking it old.
- One topic per file, with a one-paragraph summary under the title. Add a row
  to the `AGENTS.md` "Read when" table for every new file.
- Write what the code cannot tell a reader: why a choice was made, what was
  rejected, constraints, procedures, and what must not be done. Do not restate
  option lists or file contents an agent can read directly; name the file.
- Use exact paths, commands and option names. Use relative Markdown links
  between files; `nix flake check` fails on a broken one.
- Keep `AGENTS.md` short (about 100 lines). It costs context in every session,
  so it holds only rules that apply to most tasks.
- Record what is known not to work or was not verified, as a fact about the
  current state ("Computer Use is not tested"), not as a test log.
