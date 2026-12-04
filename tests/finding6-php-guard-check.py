#!/usr/bin/env python3
"""
Targeted check for bug-scan finding #6:
- corrupt flash cfg should not be merged as non-array
- shell_exec null output should be coalesced before explode
"""

from pathlib import Path


SOURCE = Path(__file__).resolve().parents[1] / "source" / "AutoTweak.page"
text = SOURCE.read_text(encoding="utf-8")

# Static guard checks in the current source.
required_snippets = [
    "if (!is_array($cfg)) $cfg = [];",
    "if (!is_array($flash_cfg)) return $cfg;",
    "$lines = explode(PHP_EOL, $output ?? '');",
]
for snippet in required_snippets:
    if snippet not in text:
        raise SystemExit(f"Missing expected guard: {snippet}")


# Lightweight behavior simulation of old vs new logic.
def old_merge(cfg, flash_cfg):
    # Mimic PHP 8 array_replace_recursive type strictness.
    if not isinstance(cfg, dict) or not isinstance(flash_cfg, dict):
        raise TypeError("array_replace_recursive(): Argument must be of type array")
    merged = dict(cfg)
    merged.update(flash_cfg)
    return merged


def new_merge(cfg, flash_cfg):
    cfg = cfg if isinstance(cfg, dict) else {}
    if not isinstance(flash_cfg, dict):
        return cfg
    merged = dict(cfg)
    merged.update(flash_cfg)
    return merged


# Corrupt flash cfg parse result (False) previously crashed.
try:
    old_merge({"POWER_PROFILE": "balanced"}, False)
    raise SystemExit("Expected old behavior to fail but it did not")
except TypeError:
    pass

merged = new_merge({"POWER_PROFILE": "balanced"}, False)
if merged != {"POWER_PROFILE": "balanced"}:
    raise SystemExit(f"Unexpected merge result: {merged}")


def old_lines(output):
    if output is None:
        raise TypeError("explode() expects string, null given")
    return output.splitlines()


def new_lines(output):
    return (output or "").splitlines()


# null shell_exec output previously failed; now safe.
try:
    old_lines(None)
    raise SystemExit("Expected old explode behavior to fail but it did not")
except TypeError:
    pass

if new_lines(None) != []:
    raise SystemExit("Expected empty list for null shell output")

print("PASS: finding #6 guards present and behavior changed as expected.")
