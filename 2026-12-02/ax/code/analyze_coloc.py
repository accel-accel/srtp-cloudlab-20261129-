"""Summarise the AX co-location runs.

Reads every result json produced by run_ax.py, extracts the driver's measured
loop time (elapsed_ms inside the sandbox) and reports per-layout statistics.
"""
import glob
import json
import statistics
import sys


def main(pattern):
    rows = []
    for path in sorted(glob.glob(pattern)):
        rec = json.load(open(path))
        if not rec.get("a_out"):
            continue
        payload = json.loads(rec["a_out"][0].split("RESULT ", 1)[1])
        rows.append({"layout": rec["layout"], "ms": payload["elapsed_ms"],
                     "rounds": payload["rounds"], "path": path})
    if not rows:
        print("no results")
        return 1
    by = {}
    for r in rows:
        by.setdefault(r["layout"], []).append(r["ms"])
    print("%-6s %5s %10s %10s %10s %8s" % ("layout", "n", "mean_ms", "min", "max", "stdev"))
    stats = {}
    for k, v in by.items():
        mean = statistics.mean(v)
        sd = statistics.stdev(v) if len(v) > 1 else 0.0
        stats[k] = (mean, sd, len(v))
        print("%-6s %5d %10.1f %10.1f %10.1f %8.1f" % (k, len(v), mean, min(v), max(v), sd))
    if "local" in stats and "split" in stats:
        (ml, _, _), (ms, _, _) = stats["local"], stats["split"]
        print("split - local = %+.1f ms (%+.1f%%)" % (ms - ml, (ms - ml) / ml * 100.0))
        print("per round-trip overhead = %+.3f ms" % ((ms - ml) / max(1, rows[0]["rounds"])))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "/tmp/coloc/*.json"))
