# Forests of Hell — agent guide

Godot project in `godot/`, targeting Android and Windows PC. Repository: https://github.com/cosmerearchives-creator/Android-DnD-Roguelike, branch `main`.

## Working style
- A request to add, fix, change or implement something is permission to do it. Don't ask again for each step.
- If the request is only a discussion or plan, don't implement anything.
- Read project docs only when they bear on the task at hand; there's no required reading list.
- Report honestly: say what changed, what you tested, and what you skipped or couldn't verify. Never claim untested or unbuilt work as done.

## Hard constraints
- Don't change the application ID `com.cosmerearchives.dndroguelike` or the signing identity. Never commit credentials.
- Rules default to 2014 D&D 5e. Mechanics that are accurate to 2014 5e are pre-approved; custom rules, balance changes and adaptations need the user's approval. Don't silently simplify a rule or feature.
- Stage only the files you meant to change. Leave unrelated tracked or untracked files alone.

## Assets
- Keep original user-supplied files (models, skeletons, bone maps, animations, textures) unchanged as backups. Repairing or retargeting a supplied rig is allowed; creating an entirely new skeleton needs approval.
- Keep every supplied bone, bone mapping and animation, even ones not used yet.
- Don't downscale, compress or otherwise reduce texture quality unless the user asks. Keep all material maps (normal, roughness/metallic, alpha, emission).
- If an asset is missing something it needs, report the gap and carry on with other work rather than faking a substitute.

## Working modes
The user says which mode to use. If they haven't said, use **Local**.

### Local mode — handled on the user's computer (Stormfather)
- Edit files in this checkout, and test and build on this machine.
- Don't commit or push unless the user asks.
- Test build (no upload): `powershell -File scripts/local_release.ps1 -Mode Build`.
- Release, only when the user asks for one: `python scripts/one_take_release.py launch --goal "..." --file <path> ... --message "..."` (see `docs/one-take-release-workflow.md`). This commits, pushes, builds, signs and publishes from this machine. Run `python scripts/one_take_release.py status` first so two releases don't run at once.

### Git mode — handled through GitHub
- Commit each finished change and push it to `main` on GitHub (or to the branch the user names). Commit messages should say what changed.
- Before a build, make sure the version in `version.properties` and `godot/release-version.json` (both `versionCode` and `versionName`) is higher than the latest published release; bump it if not. The workflow refuses to build a version that is already published, even for a test build.
- Builds run on GitHub Actions, not this machine: the manual **Godot Android and Windows** workflow (`.github/workflows/godot-android.yml`). Run it with `publish` off for a test build, and with `publish` on only when the user asks for a release. Pushing alone doesn't trigger a build.
- Report the commit and the workflow run link, and whether the run passed.

### Both modes
- A release counts as done only once its builds are published and verified (`PUBLISHED_VERIFIED` in Local mode, a passing publish run plus the release page in Git mode). Anything else is in progress or blocked; report it as such.
- Bump `version.properties` on gameplay releases (the Local release script does this automatically).

## Reference docs
Look these up as needed: `ROADMAP.md` (priorities), `DESIGN_DECISIONS.md` and `MASTER_DEVELOPMENT_PLAN.md` (approved decisions), `IMPLEMENTATION_STATUS.md`, `ASSET_MANIFEST.md`, `KNOWN_ISSUES.md`, `TEST_CHECKLIST.md`, `CHANGELOG.md`, `HANDOFF.md`. `docs/` holds older topic notes; don't delete them.
