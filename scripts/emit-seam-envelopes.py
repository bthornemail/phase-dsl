#!/usr/bin/env python3
"""
PhaseDSL Producer adapter:
PhaseDSL JSON facts -> ULP seam envelopes (NDJSON).

Input format (minimal, matches PhaseDSL/golden/*.json):
  {"oscillators":[{"id":"1","phase":"...","freq":"...","coup":"..."}]}

Output:
  NDJSON envelopes consumable by `port-matroid-tool append-envelope`.
"""

from __future__ import annotations

import argparse
import json
import sys
from typing import Any, Dict, List


def die(msg: str) -> None:
    print(msg, file=sys.stderr)
    raise SystemExit(2)


def env(namespace: str, writer: str, epoch: int, gen: int, payload: Dict[str, Any]) -> Dict[str, Any]:
    return {
        "namespace": namespace,
        "authority": {"kind": "direct", "basis": []},
        "meta": {"writer": writer, "epoch": epoch, "gen": gen},
        "payload": payload,
    }

def component_prefix(namespace: str) -> str:
    parts = namespace.split(".")
    if len(parts) < 4 or parts[0:2] != ["ulp", "trace"]:
        die(f"namespace invalid (expected ulp.trace.<producer>.*.vN): {namespace!r}")
    return parts[2] + "__"


def main() -> int:
    ap = argparse.ArgumentParser(description="Emit seam envelope NDJSON from PhaseDSL facts JSON.")
    ap.add_argument("--input", required=True)
    ap.add_argument("--namespace", default="ulp.trace.phase_dsl.v0")
    ap.add_argument("--writer", default="phase-dsl")
    ap.add_argument("--epoch", type=int, default=1)
    ap.add_argument("--gen", type=int, default=1)
    ap.add_argument("--owner-mask", type=int, default=15)
    args = ap.parse_args()
    prefix = component_prefix(args.namespace)

    doc = json.loads(open(args.input, "r", encoding="utf-8").read())
    if not isinstance(doc, dict) or "oscillators" not in doc or not isinstance(doc["oscillators"], list):
        die("input schema mismatch: expected {\"oscillators\":[...]}")

    out: List[Dict[str, Any]] = []

    # Deterministic ordering by numeric id.
    def osc_key(o: Any) -> int:
        try:
            return int(str(o.get("id", "0")))
        except Exception:
            return 0

    for osc in sorted(doc["oscillators"], key=osc_key):
        if not isinstance(osc, dict):
            continue
        sid = str(osc.get("id", "")).strip()
        if not sid:
            continue
        try:
            eid = int(sid)
        except Exception:
            die(f"invalid oscillator id (expected integer string): {sid!r}")

        # Create entity once per oscillator; values are strings to preserve the "no numeric authority" boundary.
        out.append(
            env(
                args.namespace,
                args.writer,
                args.epoch,
                args.gen,
                {"op": "create_entity", "eid": eid, "etype": "oscillator", "owner_mask": int(args.owner_mask)},
            )
        )

        for k in ("phase", "freq", "coup"):
            if k in osc and osc[k] is not None:
                out.append(
                    env(
                        args.namespace,
                        args.writer,
                        args.epoch,
                        args.gen,
                        {"op": "set_component_string", "eid": eid, "key": prefix + k, "value": str(osc[k])},
                    )
                )

    for ev in out:
        sys.stdout.write(json.dumps(ev, separators=(",", ":"), ensure_ascii=True) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
