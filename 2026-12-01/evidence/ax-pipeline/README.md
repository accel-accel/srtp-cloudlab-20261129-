# Task 7 minimal pipeline on Agent Executor (2026-12-01)

Three roles, three separate AX Tasks (each its own gVisor sandbox and worker):

| role | task | input | output |
|---|---|---|---|
| SQL | task7-sql-7526b5 | generated rows | sql-rows.csv |
| Analysis | task7-analysis-d7d93a | sql-rows.csv | analysis.json |
| Report | task7-report-ab43a3 | analysis.json | report.md |

- image: docker.io/library/python:3.12-slim@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016
- scheduling: Task spec has no nodeSelector; placement is decided by the AX worker pool (one worker per physical node).
- interaction: role code is shipped into each sandbox as base64 and executed through `ax ssh` (Task `spec.commands` only keeps the sandbox alive with `sleep 900`).
- capacity finding: two workers x 1Gi, one 512Mi actor each; a deleted task keeps its sandbox until the worker pod is replaced, so the third task fails with
  `ResourceExhausted: no worker has room for the actor` unless worker pods are restarted between stages. `pipeline.py` restarts the `ate-workers` pods before each stage.
- result: report.md is produced end to end; total revenue 3437.50.
