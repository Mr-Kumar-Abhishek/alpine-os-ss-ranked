#!/usr/bin/env python3
"""Post-build and repository sanitization TDD suite for alpine-os-ss-ranked.

Verifies:
1. Sanitization rule predicates reject SSH/Dropbear keys, agy binaries,
   .gemini/antigravity brain/logs, shadow/gshadow, and /etc/*.apk-new files
   without false-positives on legitimate system/Python files.
2. The git repository tree, shell dotfiles, and developer docs uphold the
   build-only sanitization policy (zero SSH keys, zero agy binaries/refs).
3. Built OS artifacts (.tar.zst, split .tar.zst.part*, or .squashfs) passed
   via BUILD_ARTIFACT pass strict clean-home, zero-leak, and required-binary
   assertions.
"""

from __future__ import annotations

import os
import subprocess
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

EXPECTED_HOME = [
    "home",
    "home/userland",
    "home/userland/.bash_profile",
    "home/userland/.bashrc",
    "home/userland/Documents",
]
EXPECTED_ROOT = ["root"]
REQUIRED_BINS = (
    "usr/local/bin/os-desktop",
    "usr/local/bin/tui",
    "usr/local/bin/sectools-upgrade",
    "usr/local/bin/rkhunter",
)


def is_forbidden_path(relpath: str) -> bool:
    """Return True if relpath is a forbidden secret, key, agy, or .apk-new path."""
    p = relpath.strip().lstrip("./").rstrip("/")
    if not p:
        return False
    low = p.lower()
    base = p.rsplit("/", 1)[-1]
    return bool(
        p in ("etc/shadow", "etc/shadow-", "etc/gshadow", "etc/gshadow-")
        or (p.startswith("etc/dropbear/") and "_host_key" in p)
        or (p.startswith("etc/ssh/") and "_key" in p)
        or "/.ssh" in p
        or p.startswith(".ssh")
        or "/.gnupg" in p
        or p.startswith(".gnupg")
        or "/.gemini" in p
        or p.startswith(".gemini")
        or "antigravity-cli" in low
        or "antigravity/brain" in low
        or ".system_generated/logs" in low
        or ("antigravity" in low and not p.startswith("usr/lib/python"))
        or (p.startswith("etc/") and base.endswith(".apk-new"))
        or base.startswith(("agy-", "agy."))
        or base
        in (
            "agy",
            "transcript.jsonl",
            "transcript_full.jsonl",
            "authorized_keys",
            "known_hosts",
            ".git-credentials",
            ".netrc",
        )
        or base.startswith(("id_rsa", "id_ed25519", "id_ecdsa"))
        or ".bash_history" in p
        or "gh/hosts.yml" in p
    )


def list_artifact_paths(artifact: Path) -> list[str]:
    """List normalized archive paths from a .tar.zst, split dir, or .squashfs."""
    if artifact.is_dir():
        parts = sorted(artifact.glob("alpine-os-ss-ranked-rootfs-*.tar.zst.part*"))
        if parts:
            out = subprocess.check_output(
                ["sh", "-c", 'cat "$@" | zstd -dc | tar -tf -', "sh", *(str(p) for p in parts)],
                text=True,
            )
            return [line.strip().lstrip("./").rstrip("/") for line in out.splitlines() if line.strip()]
        tars = sorted(artifact.glob("*.tar.zst"))
        if tars:
            artifact = tars[0]
        else:
            squash = sorted(artifact.glob("*.squashfs"))
            if squash:
                artifact = squash[0]
            else:
                raise FileNotFoundError(f"No .tar.zst, .part*, or .squashfs found in {artifact}")

    if artifact.name.endswith(".squashfs"):
        out = subprocess.check_output(["unsquashfs", "-l", "-d", "", str(artifact)], text=True)
        return [line.strip().lstrip("./").rstrip("/") for line in out.splitlines() if line.strip()]

    out = subprocess.check_output(
        ["sh", "-c", 'zstd -dc "$1" | tar -tf -', "sh", str(artifact)],
        text=True,
    )
    return [line.strip().lstrip("./").rstrip("/") for line in out.splitlines() if line.strip()]


class TestSanitizationRules(unittest.TestCase):
    """Verify forbidden-path detection rules catch all sensitive targets."""

    def test_catches_agy_and_gemini_paths(self) -> None:
        samples = [
            "home/userland/.local/bin/agy",
            "usr/local/bin/agy",
            "usr/local/bin/agy-cli",
            "usr/bin/agy.bin",
            "home/userland/.gemini/antigravity-cli/brain/123/transcript.jsonl",
            "home/userland/.gemini/settings.json",
            "opt/antigravity/brain/session/transcript_full.jsonl",
        ]
        for path in samples:
            with self.subTest(path=path):
                self.assertTrue(is_forbidden_path(path))

    def test_catches_ssh_keys_shadow_and_apk_new(self) -> None:
        samples = [
            "etc/ssh/ssh_host_ed25519_key",
            "etc/dropbear/dropbear_rsa_host_key",
            "home/userland/.ssh/id_ed25519",
            "home/userland/.ssh/authorized_keys",
            "root/.ssh/known_hosts",
            "etc/shadow",
            "etc/shadow-",
            "etc/gshadow",
            "etc/shadow.apk-new",
            "etc/gitea/app.ini.apk-new",
            "home/userland/.bash_history",
        ]
        for path in samples:
            with self.subTest(path=path):
                self.assertTrue(is_forbidden_path(path))

    def test_allows_legitimate_system_files(self) -> None:
        allowed = [
            "usr/local/bin/os-desktop",
            "usr/local/bin/tui",
            "usr/lib/python3.14/antigravity.py",
            "home/userland/.bashrc",
            "home/userland/.bash_profile",
            "etc/os-release",
            "etc/gitea/app.ini",
        ]
        for path in allowed:
            with self.subTest(path=path):
                self.assertFalse(is_forbidden_path(path))


class TestRepoAndDocsSanitization(unittest.TestCase):
    """Verify the git repository tree and developer documentation."""

    def test_git_tree_has_no_ssh_keys_agy_or_shadow(self) -> None:
        out = subprocess.check_output(["git", "-C", str(REPO_ROOT), "ls-files"], text=True)
        tracked = [line.strip() for line in out.splitlines() if line.strip()]
        bad = [p for p in tracked if is_forbidden_path(p)]
        self.assertEqual(bad, [], f"Forbidden files tracked in git: {bad}")

    def test_shell_dotfiles_free_of_agy_and_antigravity(self) -> None:
        for name in (".bashrc", ".bash_profile"):
            content = (REPO_ROOT / "home" / name).read_text(encoding="utf-8").lower()
            for term in ("agy", "antigravity", "gemini"):
                self.assertNotIn(term, content, f"{name} must not reference {term}")

    def test_developer_docs_cover_sanitization_and_tdd(self) -> None:
        doc01 = (REPO_ROOT / "docs/developer/01-BUILD-AND-SANITIZATION.md").read_text(encoding="utf-8")
        doc03 = (REPO_ROOT / "docs/developer/03-ALPINE-3.25-UPGRADE-AND-SECTOOLS.md").read_text(encoding="utf-8")
        for needle in ("agy", "etc/ssh/*_key*", ".apk-new", "tests/test_sanitization.py"):
            self.assertIn(needle, doc01, f"01-BUILD-AND-SANITIZATION.md missing {needle}")
        self.assertIn("tests/test_sanitization.py", doc03)


class TestBuildArtifactSanitization(unittest.TestCase):
    """Post-build audit assertions against BUILD_ARTIFACT (.tar.zst / dir / .squashfs)."""

    def test_artifact_passes_clean_home_and_zero_leak_audit(self) -> None:
        target = os.environ.get("BUILD_ARTIFACT", "").strip()
        if not target:
            self.skipTest("Set BUILD_ARTIFACT=<path-to-snapshot-or-dir> to run post-build audit")

        paths = list_artifact_paths(Path(target))
        self.assertGreater(len(paths), 1000, "Artifact looks unexpectedly small")

        home_paths = sorted(p for p in paths if p == "home" or p.startswith("home/"))
        root_paths = sorted(p for p in paths if p == "root" or p.startswith("root/"))
        self.assertEqual(home_paths, EXPECTED_HOME)
        self.assertEqual(root_paths, EXPECTED_ROOT)

        forbidden = [p for p in paths if is_forbidden_path(p)]
        self.assertEqual(forbidden, [], f"Forbidden paths found in build: {forbidden[:20]}")

        path_set = set(paths)
        missing = [b for b in REQUIRED_BINS if b not in path_set]
        self.assertEqual(missing, [], f"Missing required binaries: {missing}")


if __name__ == "__main__":
    unittest.main()
