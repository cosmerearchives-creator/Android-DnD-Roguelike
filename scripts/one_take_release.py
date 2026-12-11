#!/usr/bin/env python3
"""Durable, single-command Forests of Hell release coordinator for Stormfather.

Workflow state is outside Git under dist/local-first/release-workflow/. Run `launch`
for an OS-detached process, `run` for a foreground process, `status` for a resume
point and `verify` to adopt a release made by the legacy publisher.

The existing local_release.ps1 remains the authority for tests, packing, secure
signing and publication. No secrets are read or stored by this coordinator.
"""
from __future__ import annotations

import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import hidden_windows  # noqa: F401  (hides helper console windows)
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "dist" / "local-first" / "release-workflow"
STATE = WORK / "active.json"
LOCK = WORK / "run.lock"
BASE_CMD = ["git", "-C", str(ROOT)]


def now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def save_json(path: Path, document: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=path.parent,
                                     prefix=path.name + ".", suffix=".tmp",
                                     delete=False) as temporary:
        json.dump(document, temporary, indent=2, ensure_ascii=False)
        temporary.write("\n")
        temporary.flush()
        os.fsync(temporary.fileno())
        tmp = Path(temporary.name)
    os.replace(tmp, path)


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}


@contextmanager
def exclusive():
    WORK.mkdir(parents=True, exist_ok=True)
    with LOCK.open("a+b") as handle:
        handle.seek(0, 2)
        if handle.tell() == 0:
            handle.write(b" ")
            handle.flush()
        handle.seek(0)
        if os.name == "nt":
            import msvcrt
            try:
                msvcrt.locking(handle.fileno(), msvcrt.LK_NBLCK, 1)
            except OSError as e:
                raise RuntimeError("A one-take release is already running; inspect status instead") from e
        else:
            import fcntl
            try:
                fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError as e:
                raise RuntimeError("A one-take release is already running; inspect status instead") from e
        try:
            yield
        finally:
            handle.seek(0)
            if os.name == "nt":
                msvcrt.locking(handle.fileno(), msvcrt.LK_UNLCK, 1)
            else:
                fcntl.flock(handle, fcntl.LOCK_UN)


def update(state: dict, stage: str, detail: str = "", *, event: bool = True) -> None:
    state["stage"] = stage
    state["updated_at"] = now()
    if detail:
        state["detail"] = detail[:2000]
    if event:
        state.setdefault("history", []).append({"at": now(), "stage": stage,
                                                  "detail": detail[:500]})
        state["history"] = state["history"][-200:]
    save_json(STATE, state)
    save_json(WORK / "history" / (state["tag"] + ".json"), state)
    print("RELEASE_WORKFLOW", stage, detail, flush=True)


def checked(args: list[str], *, cwd=ROOT) -> str:
    result = subprocess.run(args, cwd=cwd, text=True, capture_output=True,
                            encoding="utf-8", errors="replace")
    if result.returncode:
        raise RuntimeError("Command failed: " + args[0] + " " + " ".join(args[1:4]) +
                           " :: " + (result.stderr or result.stdout)[-900:])
    return result.stdout.strip()


def remote_main_sha(attempts: int = 4, timeout: int = 60) -> str:
    # A stalled HTTPS connection to GitHub must neither hang the release nor
    # end it on one transient failure: time-box each try and back off.
    last = ""
    for attempt in range(attempts):
        try:
            result = subprocess.run(["git", "ls-remote", "origin", "refs/heads/main"], cwd=ROOT,
                                    text=True, capture_output=True, encoding="utf-8",
                                    errors="replace", timeout=timeout)
            if result.returncode == 0 and result.stdout.split():
                return result.stdout.split()[0]
            last = (result.stderr or result.stdout).strip()[-300:]
        except subprocess.TimeoutExpired:
            last = f"timed out after {timeout}s"
        if attempt < attempts - 1:
            time.sleep(2 ** (attempt + 1))
    raise RuntimeError(f"Could not read GitHub main after {attempts} tries: {last}")


def version() -> tuple[str, int]:
    props = dict(x.strip().split("=", 1) for x in
                 (ROOT / "version.properties").read_text(encoding="utf-8").splitlines()
                 if "=" in x and not x.lstrip().startswith("#"))
    name, code = props["versionName"], int(props["versionCode"])
    data = load_json(ROOT / "godot" / "release-version.json")
    if data.get("versionName") != name or data.get("versionCode") != code:
        raise RuntimeError("Game and Android version metadata disagree")
    if not re.fullmatch(r"\d+\.\d+\.\d+", name):
        raise RuntimeError("Malformed versionName")
    return name, code


def remote_release(tag: str) -> dict | None:
    command = ["gh", "release", "view", tag, "--json",
               "assets,isDraft,isPrerelease,url,targetCommitish"]
    result = subprocess.run(command, cwd=ROOT, text=True, capture_output=True,
                            encoding="utf-8", errors="replace")
    if result.returncode:
        if "release not found" in (result.stderr + result.stdout).lower():
            return None
        raise RuntimeError("Cannot inspect GitHub release: " + result.stderr[-500:])
    return json.loads(result.stdout)


def latest_name() -> str:
    data = json.loads(checked(["gh", "release", "list", "--limit", "10",
                               "--json", "tagName,isDraft,isPrerelease"]))
    versions = [x["tagName"][1:] for x in data if not x["isDraft"] and
                not x["isPrerelease"] and re.fullmatch(r"v\d+\.\d+\.\d+", x["tagName"])]
    if not versions:
        raise RuntimeError("No stable baseline release found; refusing to guess next version")
    return max(versions, key=version_key)


def version_key(name: str) -> tuple[int, int, int]:
    return tuple(int(s) for s in name.split("."))


def raise_version_if_needed() -> bool:
    name, code = version()
    latest = latest_name()
    if version_key(name) > version_key(latest):
        return False
    a, b, c = version_key(latest)
    new = f"{a}.{b}.{c + 1}"
    props = ROOT / "version.properties"
    contents = props.read_text(encoding="utf-8")
    contents = re.sub(r"(?m)^versionName=.*$", f"versionName={new}", contents)
    contents = re.sub(r"(?m)^versionCode=.*$", f"versionCode={code + 1}", contents)
    props.write_text(contents, encoding="utf-8")
    save_json(ROOT / "godot" / "release-version.json",
              {"versionCode": code + 1, "versionName": new})
    return True


def git(*args) -> str:
    return checked([*BASE_CMD, *args])


def verify_hosted(state: dict) -> str:
    tag = state["tag"]
    remote = remote_release(tag)
    if remote is None:
        raise RuntimeError("GitHub release does not exist: " + tag)
    if remote["isDraft"] or remote["isPrerelease"]:
        raise RuntimeError("GitHub release exists but is not published stable")
    # Verify the immutable release commit, not an unrelated later tooling/doc commit.
    head = state.get("head")
    if not head:
        raise RuntimeError("Release tracker lacks a source commit")
    target = remote.get("targetCommitish", "")
    if target != head:
        # GitHub can return a branch name on externally created releases.
        if target != "main":
            raise RuntimeError("GitHub release points to a different commit: " + target)
        raise RuntimeError("Release target is a branch rather than the verified commit")
    candidate = ROOT / "dist" / "local-first" / tag / "local-build-verification.json"
    if not candidate.is_file():
        raise RuntimeError("Local verified candidate record missing: " + str(candidate))
    metadata = load_json(candidate)
    if metadata.get("head") != head or metadata.get("versionName") != state["version"]:
        raise RuntimeError("Local candidate version/commit does not match published release")
    hosted = {a["name"]: a for a in remote["assets"]}
    for asset, spec in metadata["assets"].items():
        if asset not in hosted or hosted[asset]["size"] != spec["bytes"]:
            raise RuntimeError("Hosted asset missing or size mismatch: " + asset)
    with tempfile.TemporaryDirectory(prefix="foh-remote-verify-") as folder:
        checked(["gh", "release", "download", tag, "-p", "update.json",
                 "-p", "windows-update.json", "-D", folder])
        for filename in ("update.json", "windows-update.json"):
            digest = file_sha256(Path(folder) / filename)
            if digest != metadata["assets"][filename]["sha256"]:
                raise RuntimeError("Hosted manifest SHA mismatch: " + filename)
    return remote["url"]


def file_sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(4 * 1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verified_candidate(state: dict) -> tuple[Path, dict] | None:
    """Safe rerun boundary: a complete, immutable prior locally verified build."""
    path = ROOT / "dist" / "local-first" / state["tag"]
    meta_file = path / "local-build-verification.json"
    if not meta_file.is_file():
        return None
    meta = load_json(meta_file)
    if meta.get("head") != state.get("head") or meta.get("versionName") != state["version"]:
        return None
    for name, expected in meta.get("assets", {}).items():
        file = path / name
        if not file.is_file() or file.stat().st_size != expected["bytes"]:
            return None
        actual = file_sha256(file)
        if actual != expected["sha256"]:
            return None
    if not meta.get("assets"):
        return None
    return path, meta


def publish_existing_candidate(state: dict, candidate: Path, metadata: dict) -> None:
    """Use original publisher and original artifact gates without rebuilding."""
    sys.path.insert(0, str(ROOT / "scripts"))
    import local_release
    logdir = WORK / "logs" / (state["tag"] + "-resume")
    logdir.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    local_release.publish(state["version"], candidate, metadata,
                          list(metadata["assets"]), env, logdir)


def preflight_explicit_paths(files: list[str]) -> None:
    if git("branch", "--show-current") != "main":
        raise RuntimeError("Publishing requires main branch")
    local = git("rev-parse", "HEAD")
    remote = remote_main_sha()
    if local != remote:
        raise RuntimeError("Local main differs from GitHub main; reconcile before modifying versions")
    modified = set(git("diff", "--name-only").splitlines())
    modified |= set(git("diff", "--cached", "--name-only").splitlines())
    omitted = modified - set(files)
    if omitted:
        raise RuntimeError("Unrelated tracked edits exist (not in --file): " + ", ".join(sorted(omitted)))


# Match the actual Python publisher script *and its --mode argument*. The
# coordinator may legitimately pass --file scripts/local_release.py to commit
# changes to that script; the old substring test incorrectly detected itself.
RELEASE_BUILDER_CMD = re.compile(
    r'(?i)(?:^|\s|[\\/])scripts[\\/]local_release\.py"?\s+--mode\s+(?:build|publish)(?:\s|$)'
)

def is_release_builder_command(command_line: str) -> bool:
    return bool(RELEASE_BUILDER_CMD.search(command_line))

def existing_build_active() -> bool:
    if os.name != "nt":
        return False
    command = ("Get-CimInstance Win32_Process | Where-Object {"
               "$_.Name -like 'python*'"
               "} | Select-Object -ExpandProperty CommandLine")
    result = subprocess.run(["powershell", "-NoProfile", "-Command", command],
                            capture_output=True, text=True)
    if result.returncode:
        raise RuntimeError("Could not determine whether another publisher is already running")
    return any(is_release_builder_command(line) for line in result.stdout.splitlines())


def ensure_git_safe(files: list[str], message: str) -> str:
    if git("branch", "--show-current") != "main":
        raise RuntimeError("Publishing requires main branch")
    head = git("rev-parse", "HEAD")
    remote = remote_main_sha()
    if head != remote:
        raise RuntimeError("Local main and GitHub main differ; reconcile before releasing")
    dirty = git("status", "--porcelain", "--untracked-files=no")
    if dirty and not files:
        raise RuntimeError("Tracked changes exist; supply explicit --file entries (never git add -A)")
    if files:
        if not message:
            raise RuntimeError("--message is required when committing source changes")
        for file in files:
            target = (ROOT / file).resolve()
            if not target.is_relative_to(ROOT.resolve()):
                raise RuntimeError("Explicit staged path escapes repository: " + file)
            if target.exists():
                git("add", "--", file)
            else:
                # A deleted file: `git add` fails once its deletion is already
                # staged, while `git rm --cached --ignore-unmatch` stages the
                # deletion either way (and is a no-op if it is already staged).
                git("rm", "--cached", "--quiet", "--ignore-unmatch", "--", file)
        staged = git("diff", "--cached", "--name-only")
        if not staged:
            raise RuntimeError("Requested files have no staged source changes")
        if git("status", "--porcelain", "--untracked-files=no").strip() != "":
            # Allow staged paths, but prevent unrelated tracked modifications from entering a build.
            leftover = git("diff", "--name-only")
            if leftover:
                raise RuntimeError("Unstaged tracked changes remain; resolve before publishing: " + leftover)
        git("commit", "-m", message)
        head = git("rev-parse", "HEAD")
    return head


def parse_pipeline(state: dict, line: str) -> None:
    if not line.startswith("LOCAL_RELEASE "):
        return
    parts = line.strip().split(" ")
    if len(parts) < 3:
        return
    flag, name = parts[1], parts[2]
    if flag in ("BEGIN", "PASS", "FAILED", "ERROR"):
        stage = "VALIDATING"
        if any(p in name.lower() for p in ("export", "pack", "windows", "android")):
            stage = "BUILDING"
        if any(p in name.lower() for p in ("sign-", "certificate", "apk-version")):
            stage = "SIGNING"
        if "github-release" in name:
            stage = "PUBLISHING"
        if "hosted" in name or "verify-hosted" in name:
            stage = "VERIFYING_PUBLICATION"
        if flag in ("FAILED", "ERROR"):
            stage = "BLOCKED"
        state["last_pipeline_step"] = {"name": name, "result": flag, "at": now()}
        update(state, stage, f"{flag} {name}", event=flag != "BEGIN")
    elif flag == "PUBLISHED_VERIFIED":
        update(state, "VERIFYING_PUBLICATION", "Publisher reported hosted assets verified")


def prepare_state(goals: list[str]) -> dict:
    name, code = version()
    tag = "v" + name
    old = load_json(STATE)
    if old and old.get("tag") != tag and old.get("stage") != "PUBLISHED_VERIFIED":
        raise RuntimeError("Previous release is unfinished: " + old.get("tag", "unknown") +
                           " (run status/verify first; do not abandon it)")
    if old.get("tag") == tag:
        state = old
        for goal in goals:
            if goal not in state.setdefault("goals", []):
                state["goals"].append(goal)
        state["version_code"] = code
        return state
    return {"schema": 1, "tag": tag, "version": name, "version_code": code,
            "goals": goals, "created_at": now(), "history": [],
            "attempt": 0, "stage": "REGISTERED"}


def do_verify(goals: list[str]) -> None:
    with exclusive():
        state = prepare_state(goals)
        if not state.get("head"):
            hosted = remote_release(state["tag"])
            if hosted is None:
                raise RuntimeError("No hosted release exists to adopt: " + state["tag"])
            state["head"] = hosted["targetCommitish"]
        update(state, "VERIFYING_PUBLICATION", "Checking hosted release and local candidate")
        try:
            url = verify_hosted(state)
        except Exception as error:
            update(state, "BLOCKED", str(error))
            raise
        state["release_url"] = url
        update(state, "PUBLISHED_VERIFIED", url)


def do_run(args) -> None:
    with exclusive():
        if os.name != "nt":
            raise RuntimeError("Publishing must be run on Stormfather (Windows)")
        if existing_build_active():
            raise RuntimeError("Another local release builder is running; do not start a duplicate")
        preflight_explicit_paths(args.file)
        dirty = git("status", "--porcelain", "--untracked-files=no")
        if args.file and args.auto_version:
            # Never increment for an unmodified source-only verification.
            changed = raise_version_if_needed()
            if changed:
                args.file.extend(["version.properties", "godot/release-version.json"])
        state = prepare_state(args.goal)
        state["attempt"] += 1
        state["pid"] = os.getpid()
        update(state, "IMPLEMENTATION_RECORDED", "Tracked requested changes; beginning release attempt")
        try:
            if remote_release(state["tag"]) is not None and not dirty and not args.file:
                state["head"] = state.get("head") or git("rev-parse", "HEAD")
                update(state, "VERIFYING_PUBLICATION", "Resuming verification of published release")
                url = verify_hosted(state)
                state["release_url"] = url
                update(state, "PUBLISHED_VERIFIED", url)
                return
            update(state, "COMMITTING", "Committing only explicitly supplied paths, if any")
            head = ensure_git_safe(args.file, args.message)
            state["head"] = head
            update(state, "PUSHING", head)
            git("push", "origin", "main")
            actual = remote_main_sha()
            if head != actual:
                raise RuntimeError("GitHub main does not match published source commit")
            update(state, "SOURCE_PUSHED", head)
            if remote_release(state["tag"]) is not None:
                update(state, "VERIFYING_PUBLICATION", "Resuming existing hosted release")
                url = verify_hosted(state)
                state["release_url"] = url
                update(state, "PUBLISHED_VERIFIED", url)
                return
            ready = verified_candidate(state)
            if ready is not None:
                update(state, "PUBLISHING", "Resuming SHA-verified local candidate without rebuilding")
                publish_existing_candidate(state, *ready)
                update(state, "VERIFYING_PUBLICATION", "Verifying hosted assets from resumed candidate")
                url = verify_hosted(state)
                state["release_url"] = url
                update(state, "PUBLISHED_VERIFIED", url)
                return
            state["log_path"] = str(WORK / "logs" / (state["tag"] + ".log"))
            Path(state["log_path"]).parent.mkdir(parents=True, exist_ok=True)
            update(state, "VALIDATING", "Starting single local test/build/sign/publish command")
            command = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                       "-File", str(ROOT / "scripts" / "local_release.ps1"), "-Mode", "Publish"]
            with Path(state["log_path"]).open("a", encoding="utf-8") as log:
                log.write(f"\n=== one-take attempt {state['attempt']} at {now()} ===\n")
                log.flush()
                with subprocess.Popen(command, cwd=ROOT, stdout=subprocess.PIPE,
                                      stderr=subprocess.STDOUT, text=True,
                                      encoding="utf-8", errors="replace", bufsize=1) as process:
                    for line in process.stdout:
                        log.write(line)
                        log.flush()
                        parse_pipeline(state, line)
                    rc = process.wait()
            if rc:
                raise RuntimeError(f"Local release pipeline exited {rc}; see {state['log_path']}")
            update(state, "VERIFYING_PUBLICATION", "Independent verification of hosted artifacts")
            url = verify_hosted(state)
            state["release_url"] = url
            update(state, "PUBLISHED_VERIFIED", url)
        except Exception as error:
            update(state, "BLOCKED", str(error))
            raise


def do_launch(args) -> None:
    if os.name != "nt":
        raise RuntimeError("Detached launcher is Windows-only")
    WORK.mkdir(parents=True, exist_ok=True)
    command = [sys.executable, str(Path(__file__).resolve()), "run"]
    for goal in args.goal:
        command.extend(["--goal", goal])
    for filename in args.file:
        command.extend(["--file", filename])
    if args.message:
        command.extend(["--message", args.message])
    if not args.auto_version:
        command.append("--no-auto-version")
    out = WORK / "detached-launch.log"
    with out.open("ab") as log:
        child = subprocess.Popen(command, cwd=ROOT, stdin=subprocess.DEVNULL,
                                 stdout=log, stderr=subprocess.STDOUT, close_fds=True,
                                 creationflags=subprocess.CREATE_NO_WINDOW |
                                               subprocess.CREATE_NEW_PROCESS_GROUP)
    print("RELEASE_WORKFLOW DETACHED", child.pid, "LOG", out, flush=True)
    print("The release continues in its own Windows process. Inspect with `status`.", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    for action in ("run", "launch", "verify"):
        cmd = sub.add_parser(action)
        cmd.add_argument("--goal", action="append", default=[], help="Requested release acceptance item")
        if action in ("run", "launch"):
            cmd.add_argument("--file", action="append", default=[], help="Explicit changed file to commit")
            cmd.add_argument("--message", default="", help="Source commit message")
            cmd.add_argument("--no-auto-version", action="store_false", dest="auto_version")
    sub.add_parser("status")
    args = parser.parse_args()
    try:
        if args.action == "status":
            print(json.dumps(load_json(STATE), indent=2))
        elif args.action == "verify":
            do_verify(args.goal)
        elif args.action == "launch":
            do_launch(args)
        else:
            do_run(args)
    except Exception as error:
        print("RELEASE_WORKFLOW ERROR", str(error), file=sys.stderr, flush=True)
        sys.exit(1)


if __name__ == "__main__":
    main()