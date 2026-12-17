"""Tests for the zerodahero-workflow plugin's hook scripts, fed payloads on stdin."""

import json
import os
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
CAPTURE = ROOT / "plugins/workflow/scripts/capture-plan.sh"
NUDGE = ROOT / "plugins/workflow/scripts/finish-nudge.sh"

LEDGER_PLAN = """# Plan

Do the thing.

## Review ledger

Reviewer: plan-reviewer · Session: ses_1 · Rounds: 2 · Anchor: v1 · Status: {status}
"""


@pytest.fixture
def repo(tmp_path):
    subprocess.run(["git", "init", "-q", str(tmp_path)], check=True)
    return tmp_path


def run(script, payload, **env):
    return subprocess.run(
        [str(script)],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        env={**os.environ, **env},
        check=True,
    )


def capture(repo, plan, **env):
    result = run(CAPTURE, {"cwd": str(repo), "tool_input": {"plan": plan}}, **env)
    return result.stdout, sorted(p.name for p in (repo / ".claude/plan").glob("*.md"))


def assert_denied(stdout):
    out = json.loads(stdout)["hookSpecificOutput"]
    assert out["hookEventName"] == "PreToolUse"
    assert out["permissionDecision"] == "deny"
    assert "Plan review: skipped" in out["permissionDecisionReason"]


def test_plan_without_review_is_denied_and_not_captured(repo):
    stdout, files = capture(repo, "# Plan\n\nDo the thing.\n")
    assert_denied(stdout)
    assert files == []


@pytest.mark.parametrize("status", ["converged", "escalated"])
def test_closed_ledger_passes_and_is_captured(repo, status):
    stdout, files = capture(repo, LEDGER_PLAN.format(status=status))
    assert stdout == ""
    assert files == ["001.md", "current.md"]


@pytest.mark.parametrize("status", ["in review", "halted"])
def test_open_ledger_is_denied(repo, status):
    stdout, files = capture(repo, LEDGER_PLAN.format(status=status))
    assert_denied(stdout)
    assert files == []


def test_status_outside_the_ledger_does_not_count(repo):
    plan = "# Plan\n\nStatus: converged\n\n## Review ledger\n\nStatus: in review\n"
    stdout, _ = capture(repo, plan)
    assert_denied(stdout)


def test_skip_line_passes(repo):
    stdout, files = capture(repo, "# Plan\n\nPlan review: skipped — a typo fix.\n")
    assert stdout == ""
    assert files == ["001.md", "current.md"]


def test_gate_off_switch_captures_unreviewed_plan(repo):
    stdout, files = capture(repo, "# Plan\n", ZERODAHERO_PLAN_GATE="off")
    assert stdout == ""
    assert files == ["001.md", "current.md"]


def test_capture_numbers_after_the_highest_file(repo):
    plan = "# Plan\n\nPlan review: skipped — trivial.\n"
    capture(repo, plan)
    (repo / ".claude/plan/001.md").rename(repo / ".claude/plan/005.md")
    _, files = capture(repo, plan)
    assert files == ["005.md", "006.md", "current.md"]


def test_nudge_names_finish_and_the_plan(repo):
    capture(repo, "# Plan\n\nPlan review: skipped — trivial.\n")
    out = json.loads(run(NUDGE, {"cwd": str(repo)}).stdout)["hookSpecificOutput"]
    assert out["hookEventName"] == "PostToolUse"
    assert "finish" in out["additionalContext"]
    assert ".claude/plan/current.md" in out["additionalContext"]


def test_nudge_off_switch_prints_nothing(repo):
    assert run(NUDGE, {"cwd": str(repo)}, ZERODAHERO_FINISH_NUDGE="off").stdout == ""
