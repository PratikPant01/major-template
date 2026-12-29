# First month and proposal defence

## Month 1

1. **Week 1.** Pull the public VeriServe repository (`PdCore.tla`), read its proof assumptions, and inspect vLLM NIXL lease and Phantom-KV failure scenarios. Run TLC on the unmodified `PdCore.tla` to establish baseline state counts and memory limits.
2. **Week 2.** Extend `PdCore.tla` with explicit recovery environments (`E1`–`E3`) and separate safety and temporal configurations. Start with one prefill worker, two decode workers, two blocks each and two requests. Track transfer completion independently of request termination and require weak fairness for enabled delivery, completion, timeout and recovery actions.
3. **Week 3.** Run the quarantine example with `b = 2` and a positive recovery threshold. The healthy system has two slots; one quarantined block on each worker leaves zero slots. Check safety and termination independently, and seek a fair infinite suffix in which capacity remains below target under `E1`, then verify restoration under `E2` and `E3`. Disable symmetry for temporal checks.
4. **Week 4.** Map actions to JSONL records containing run ID, event ID, virtual time, action, request ID, worker ID, block IDs, generation, transfer ID, cause and observed state change. Store the external arrival and fault schedule separately. Validate a legal trace and an intentionally inconsistent trace against the extended specification before implementing the full simulator.

## Research questions

1. **RQ1:** Can memory safety and request termination hold while usable serving capacity remains permanently below a specified threshold?
2. **RQ2:** Which recovery assumptions (`E1`–`E3`) are sufficient to restore request-size-dependent admission capacity safely?
3. **RQ3:** How do compatible reclamation policies affect recovery latency, effective admission capacity, recomputation and goodput under matched failure schedules?

## Viva opening strategy

Start with the live demonstration before mentioning TLA+, temporal logic or RDMA:
- **Demo 1 (Healthy):** 100 requests in, 100 completed, 100% capacity, HEALTHY.
- **Demo 2 (Repeated interruptions under E1):** 0 active requests, memory safety PASS, request termination PASS, 50% memory free, 0 admissible requests, UNAVAILABLE.
- **Question for the panel:** "If every request has finished, no memory ownership rule has been violated, and half of our memory is free, why can't the system serve another request?"
- **Demo 3 (Recovery across E1–E3):** Replay the exact same fault schedule under different recovery environments and show the cost and timing of bringing blocks back safely.
