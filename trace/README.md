# Phase VI SQL Trace and TKPROF

Run both scripts as `KELLIA_ADMIN` in
`B_20252IMA073_KELLIA_NPC_DB`, after installing Phase VI:

1. `@trace/01_trace_transaction_a_read.sql` — read-only park-visitation
   aggregation.
2. `@trace/02_trace_transaction_b_dml.sql` — weekend visitor insert/update
   protected by the Phase VI trigger; the test rows are rolled back while
   autonomous audit entries remain.

Each script prints `V$DIAG_INFO`'s `Default Trace File`. Save the exact server
trace path from each run. On the Oracle database host, format the files with
the Oracle 21c `tkprof.exe`, for example:

```text
tkprof "D:\path\NPC_P6_TXN_A.trc" "trace\phase6_transaction_a_tkprof.txt" sys=no sort=exeela,fchela
tkprof "D:\path\NPC_P6_TXN_B.trc" "trace\phase6_transaction_b_tkprof.txt" sys=no sort=exeela,fchela
```

The project PDB runs produced:

- `D:\APP\ORACLE\diag\rdbms\orcl\orcl\trace\orcl_ora_15428_NPC_P6_TXN_A.trc`
- `D:\APP\ORACLE\diag\rdbms\orcl\orcl\trace\orcl_ora_15428_NPC_P6_TXN_B.trc`

The formatted outputs are `phase6_transaction_a_tkprof.txt` and
`phase6_transaction_b_tkprof.txt` in this directory. Trace files are created
on the database server; copy them to the host running TKPROF if the database is
remote. Do not invent or hand-edit TKPROF output.

The measured SQL and limitations are summarized in
`../docs/phase6_report.md`. The small test data and rounded sub-0.01-second
times are not a basis for speculative tuning.

Compare the `call` rows for `Parse`, `Execute`, and `Fetch`: record count,
CPU/elapsed time, disk reads, buffer gets (`query`/`current`) and returned
rows for each transaction in `../docs/phase6_report.md`. The read-only transaction
should be compared with the visitor write transaction, including its trigger
and autonomous audit work. The live execution results and TKPROF files are
saved in this directory.
