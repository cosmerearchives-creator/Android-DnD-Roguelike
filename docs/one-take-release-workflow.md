# Forests of Hell: persistent one-take releases

**Installed on Stormfather.** Existing secure publisher `scripts/local_release.ps1` remains authoritative for validation, asset provenance and reuse, signed Android and Windows builds, packaged-game tests, GitHub upload and hosted manifest verification. The coordinator in `scripts/one_take_release.py` makes the surrounding workflow durable across chats and remote-terminal interruptions.

## Normal implementation workflow

1. Check `python scripts/one_take_release.py status` **before starting new changes**. If an earlier update is not `PUBLISHED_VERIFIED`, resolve it first.
2. Implement the requested changes and add appropriate acceptance tests. Keep the requested changes and their goals explicit.
3. Invoke the single detached command on Stormfather, using one `--file` for **every intended changed path**, and as many `--goal` flags as needed:

   ```powershell
   python scripts/one_take_release.py launch --goal "Mobile first person" --goal "Vae faces player" --file godot/world_player_camera.gd --file godot/story_cinematic.gd --message "Complete camera and cinematic changes"
   ```

   For a **versioned, already committed and pushed** source candidate with no outstanding tracked modifications:

   ```powershell
   python scripts/one_take_release.py launch --goal "Release approved gameplay changes"
   ```

   For direct terminal output, substitute `run` for `launch`. The detached Windows process is independent of the Remote Desktop Commander terminal connection; it is not an autonomous assistant that will send later updates.
4. Check `python scripts/one_take_release.py status` until the release reaches `PUBLISHED_VERIFIED` or reports a specific `BLOCKED` condition. Share links only once verified. Do not treat a detached PID, a successful commit, or a completed local build as a release.

## Stages and persistent records

- `IMPLEMENTATION_RECORDED` – goals registered; version can advance if the previously published version would otherwise be reused.
- `COMMITTING` / `PUSHING` / `SOURCE_PUSHED` – only explicit paths are staged, then the exact `main` SHA is verified on GitHub. Unrelated tracked changes block publication; unrelated untracked scratch files are never automatically added.
- `VALIDATING` / `BUILDING` / `SIGNING` – the existing local release pipeline runs; each stage result is mirrored from the pipeline output.
- `PUBLISHING` / `VERIFYING_PUBLICATION` – GitHub upload plus independent checks against the local candidate, hosted files and downloaded SHA-verified update manifests.
- `PUBLISHED_VERIFIED` – only successful terminal state.
- `BLOCKED` – explicit failure saved with the last successful stage and logs; re-run to resume after correcting the cause.

Status: `dist/local-first/release-workflow/active.json`. Historical copies: `dist/local-first/release-workflow/history/v<version>.json`. Output logs: `dist/local-first/release-workflow/logs/` and `detached-launch.log`. They are deliberately stored under the existing untracked `dist/` tree; **signing secrets must never enter release tracker records**.

Only one coordinator process can run at once using an OS file lock. The coordinator also refuses to start when an independent local release builder is already active. It cannot abandon one incomplete version to work on another. `status` can be read from a new conversation or after a tool timeout.

## Recovery and limitations

- Run `python scripts/one_take_release.py status` and inspect `detail`, `last_pipeline_step`, and `log_path`.
- If a hosted release exists, rerunning `run` verifies its commit, hosted asset sizes and downloaded manifest SHA-256 digests rather than creating another release. For an already published release made outside the tracker, use `python scripts/one_take_release.py verify --goal "..."` to register and verify it.
- If a complete immutable local build candidate exists with a matching git SHA and **all asset SHA-256 checks pass**, the coordinator resumes directly at GitHub publication using the original publisher; no re-export is necessary. Otherwise it safely reruns local validations/builds. The exact resume point depends on what finished before the interruption.
- A remote desktop connection dropping does not terminate the detached Windows release process, but shutting down Stormfather or terminating the process does. `BLOCKED` can require intervention for missing credentials, failed asset gates, Git conflicts or test failures.
- This is infrastructure for **future** updates, not proof that any specific Android device has tested the release. Hardware touch, visual and updater verification remain separately reported.

## Operational safety

Preserve the production keystore and existing private DPAPI credentials. Do not commit signing secrets, use `git add -A`, silently discard untracked files, or publish when tracked source is dirty outside the named files. Never mark a build as complete from a GitHub push or a Python process exit alone.