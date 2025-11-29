Plan to simplify `cliprun` output serialization

1) Baseline current behavior
- Re-read `cliprun` and `__clip_render_to_file` sections in `cliptools.plugin.zsh` to confirm how the transcript is serialized and duplicated.
- Run a sample command (e.g., `cliprun echo hi`) to capture the existing bundle output for reference.

2) Redesign transcript formatting
- Update `cliprun` to capture the command and combined output once, and render under a single fence labeled with the invoked shell (e.g., ```zsh).
- Adjust the `cmd` rendering path in `__clip_render_to_file` to drop the repeated command/output blocks and emit just the new fence plus exit code note.
- Ensure ledger fields stay compatible or are migrated cleanly (e.g., still recording `cmd`, `transcript`, `exit`).

3) Refresh behavior contract
- Update relevant `.feature` scenarios under `features/` to assert the new fence label and the non-duplicated transcript content.
- Run `./features/runner.sh` to verify the new format and ensure clipboard rendering still works end-to-end.
