------------------------------ MODULE Reclaim ------------------------------
EXTENDS Integers, FiniteSets
CONSTANTS NR, ND, NB, S, MaxFault, MaxRetry, Policy,
          ResetBarrier, TrustReset, RestartBarrier, TrustRestart, ReturnFair,
          B, Num, Den
Rq == 1..NR
DW == 1..ND
Pages == DW \X (1..NB)
Att == 0..MaxRetry
Xids == Rq \X Att
None == <<0, 0>>
VARIABLES req, att, wk, pst, own, hw, iv, xdst, alive, conn, nf, quiet, bad
vars == <<req, att, wk, pst, own, hw, iv, xdst, alive, conn, nf, quiet, bad>>
Terminal(r) == req[r] \in {"done", "failed", "cancelled"}
XW(x) == IF xdst[x] = {} THEN 0 ELSE (CHOOSE p \in xdst[x] : TRUE)[1]
Free(w) == {p \in Pages : p[1] = w /\ pst[p] = "free"}
Cur(r) == <<r, att[r]>>
\* deterministic allocator: the S lowest-numbered free blocks
Lowest(w) == {p \in Free(w) : Cardinality({q \in Free(w) : q[2] < p[2]}) < S}
Init ==
  /\ req = [r \in Rq |-> "new"] /\ att = [r \in Rq |-> 0] /\ wk = [r \in Rq |-> 0]
  /\ pst = [p \in Pages |-> "free"] /\ own = [p \in Pages |-> None]
  /\ hw = [x \in Xids |-> "none"] /\ iv = [x \in Xids |-> "none"] /\ xdst = [x \in Xids |-> {}]
  /\ alive = [w \in DW |-> TRUE] /\ conn = [w \in DW |-> "up"]
  /\ nf = 0 /\ quiet = FALSE /\ bad = FALSE
Fault == ~quiet /\ nf < MaxFault /\ nf' = nf + 1
\* a set of requests loses its current attempt: retry while the bound allows, else fail
Lose(R) ==
  /\ req' = [r \in Rq |-> IF r \in R THEN (IF att[r] < MaxRetry THEN "queued" ELSE "failed") ELSE req[r]]
  /\ att' = [r \in Rq |-> IF r \in R THEN (IF att[r] < MaxRetry THEN att[r] + 1 ELSE 0) ELSE att[r]]
  /\ wk' = [r \in Rq |-> IF r \in R THEN 0 ELSE wk[r]]
SetP(P, s) ==
  /\ pst' = [p \in Pages |-> IF p \in P THEN s ELSE pst[p]]
  /\ own' = [p \in Pages |-> IF p \in P /\ s = "free" THEN None ELSE own[p]]
OnW(w) == {r \in Rq : req[r] = "reading" /\ wk[r] = w}
Arrive(r) == /\ ~quiet /\ req[r] = "new" /\ req' = [req EXCEPT ![r] = "queued"]
             /\ UNCHANGED <<att, wk, pst, own, hw, iv, xdst, alive, conn, nf, quiet, bad>>
Admit(r) ==
  /\ req[r] = "queued"
  /\ \E w \in DW : alive[w] /\ Cardinality(Free(w)) >= S /\ LET P == Lowest(w) IN
       /\ pst' = [p \in Pages |-> IF p \in P THEN "priv" ELSE pst[p]]
       /\ own' = [p \in Pages |-> IF p \in P THEN Cur(r) ELSE own[p]]
       /\ xdst' = [xdst EXCEPT ![Cur(r)] = P] /\ wk' = [wk EXCEPT ![r] = w]
  /\ hw' = [hw EXCEPT ![Cur(r)] = "fly"] /\ iv' = [iv EXCEPT ![Cur(r)] = "posted"]
  /\ req' = [req EXCEPT ![r] = "reading"]
  /\ UNCHANGED <<att, alive, conn, nf, quiet, bad>>
\* ground truth: the read writes its destination blocks, whoever owns them now
Land(x) ==
  /\ hw[x] = "fly" /\ conn[XW(x)] = "up"
  /\ hw' = [hw EXCEPT ![x] = IF iv[x] = "posted" THEN "stop" ELSE "none"]
  /\ iv' = [iv EXCEPT ![x] = IF @ = "posted" THEN @ ELSE "none"]
  /\ xdst' = [xdst EXCEPT ![x] = IF iv[x] = "posted" THEN @ ELSE {}]
  /\ bad' = (bad \/ \E p \in xdst[x] : own[p] # x /\ pst[p] = "priv")
  /\ UNCHANGED <<req, att, wk, pst, own, alive, conn, nf, quiet>>
\* completion event: the only stop evidence available without a barrier
Cqe(x) ==
  /\ iv[x] = "posted" /\ hw[x] = "stop" /\ alive[XW(x)]
  /\ iv' = [iv EXCEPT ![x] = "none"] /\ hw' = [hw EXCEPT ![x] = "none"] /\ xdst' = [xdst EXCEPT ![x] = {}]
  /\ LET E == {r \in Rq : req[r] = "reading" /\ Cur(r) = x} IN
       /\ att' = [r \in Rq |-> IF r \in E THEN 0 ELSE att[r]] /\ wk' = [r \in Rq |-> IF r \in E THEN 0 ELSE wk[r]]
  /\ SetP({p \in Pages : own[p] = x}, "free")
  /\ req' = [r \in Rq |-> IF req[r] = "reading" /\ Cur(r) = x THEN "done" ELSE req[r]]
  /\ UNCHANGED <<alive, conn, nf, quiet, bad>>
Timeout(r) ==
  /\ req[r] = "reading" /\ alive[wk[r]] /\ Lose({r})
  /\ SetP({p \in Pages : own[p] = Cur(r)}, IF Policy = "timeout" THEN "free" ELSE "quar")
  /\ UNCHANGED <<hw, iv, xdst, alive, conn, nf, quiet, bad>>
Cancel(r) ==
  /\ Fault /\ req[r] = "reading" /\ req' = [req EXCEPT ![r] = "cancelled"]
  /\ att' = [att EXCEPT ![r] = 0] /\ wk' = [wk EXCEPT ![r] = 0]
  /\ SetP({p \in Pages : own[p] = Cur(r)}, IF Policy = "timeout" THEN "free" ELSE "quar")
  /\ UNCHANGED <<hw, iv, xdst, alive, conn, quiet, bad>>
Expire(r) ==
  /\ req[r] = "queued" /\ \A w \in DW : ~alive[w] \/ Cardinality(Free(w)) < S
  /\ req' = [req EXCEPT ![r] = "failed"] /\ att' = [att EXCEPT ![r] = 0]
  /\ UNCHANGED <<wk, pst, own, hw, iv, xdst, alive, conn, nf, quiet, bad>>
Stall(w) == /\ Fault /\ conn[w] = "up" /\ conn' = [conn EXCEPT ![w] = "stalled"]
            /\ UNCHANGED <<req, att, wk, pst, own, hw, iv, xdst, alive, quiet, bad>>
Unstall(w) == /\ conn[w] = "stalled" /\ conn' = [conn EXCEPT ![w] = "up"]
              /\ UNCHANGED <<req, att, wk, pst, own, hw, iv, xdst, alive, nf, quiet, bad>>
Crash(w) == /\ Fault /\ alive[w] /\ alive' = [alive EXCEPT ![w] = FALSE] /\ Lose(OnW(w))
            /\ pst' = [p \in Pages |-> IF p[1] = w /\ pst[p] = "priv" THEN "quar" ELSE pst[p]]
            /\ UNCHANGED <<own, hw, iv, xdst, conn, quiet, bad>>
\* an intervention drops every handle at w; a barrier also stops the outstanding writes
Drop(w, barrier) ==
  LET X == {x \in Xids : XW(x) = w}
      E == {x \in X : barrier \/ hw[x] # "fly"} IN
  /\ iv' = [x \in Xids |-> IF x \in E THEN "none" ELSE IF x \in X THEN "lost" ELSE iv[x]]
  /\ hw' = [x \in Xids |-> IF x \in E THEN "none" ELSE hw[x]]
  /\ xdst' = [x \in Xids |-> IF x \in E THEN {} ELSE xdst[x]]
Held(w) == {p \in Pages : p[1] = w /\ pst[p] \in {"priv", "quar"}}
Reset(w) ==
  /\ Policy = "reset" /\ alive[w] /\ conn[w] = "stalled" /\ \E p \in Held(w) : pst[p] = "quar"
  /\ conn' = [conn EXCEPT ![w] = "up"] /\ Lose(OnW(w)) /\ Drop(w, ResetBarrier)
  /\ SetP(Held(w), IF TrustReset THEN "free" ELSE "quar")
  /\ UNCHANGED <<alive, nf, quiet, bad>>
Reboot(w) ==
  /\ conn' = [conn EXCEPT ![w] = "up"] /\ alive' = [alive EXCEPT ![w] = TRUE]
  /\ Lose(OnW(w)) /\ Drop(w, RestartBarrier)
  /\ SetP(Held(w), IF TrustRestart THEN "free" ELSE "quar")
  /\ UNCHANGED <<nf, quiet, bad>>
Restart(w) == Policy = "restart" /\ alive[w] /\ conn[w] = "stalled" /\ (\E p \in Held(w) : pst[p] = "quar") /\ Reboot(w)
Return(w) == ~alive[w] /\ Reboot(w)
GoQuiet == /\ ~quiet /\ quiet' = TRUE
           /\ UNCHANGED <<req, att, wk, pst, own, hw, iv, xdst, alive, conn, nf, bad>>
Next == \/ \E r \in Rq : Arrive(r) \/ Admit(r) \/ Timeout(r) \/ Cancel(r) \/ Expire(r)
        \/ \E x \in Xids : Land(x) \/ Cqe(x)
        \/ \E w \in DW : Stall(w) \/ Unstall(w) \/ Crash(w) \/ Reset(w) \/ Restart(w) \/ Return(w)
        \/ GoQuiet
Fair == /\ \A r \in Rq : WF_vars(Admit(r)) /\ WF_vars(Timeout(r)) /\ WF_vars(Expire(r))
        /\ \A x \in Xids : WF_vars(Land(x)) /\ WF_vars(Cqe(x))
        /\ \A w \in DW : WF_vars(Reset(w)) /\ WF_vars(Restart(w)) /\ (ReturnFair => WF_vars(Return(w)))
Spec == Init /\ [][Next]_vars /\ Fair
RecoveryEligible == quiet
\* number of B-block requests that fit; <<w, k>> is the k-th such request on worker w
Slots == {s \in DW \X (1..NB) : alive[s[1]] /\ s[2] * B <= Cardinality({p \in Pages : p[1] = s[1] /\ pst[p] = "free"})}
Target == Den * Cardinality(Slots) >= Num * (ND * (NB \div B))
TypeOK == /\ nf \in 0..MaxFault /\ \A r \in Rq : att[r] \in Att
          /\ \A p \in Pages : pst[p] = "free" <=> own[p] = None
\* PdCore NoStrayAccess, destination side
SafeOwnership == \A x \in Xids : hw[x] = "fly" => \A p \in xdst[x] : own[p] = x
NoCorruption == ~bad
Terminates == \A r \in Rq : (req[r] = "queued") ~> Terminal(r)
Reached == \A k \in {TRUE} : k => (RecoveryEligible => Target)
StaysRecovered == <>[]Reached
W_Eligible == ~(quiet /\ nf = MaxFault /\ \A r \in Rq : Terminal(r))
W_Quar == ~(\E p \in Pages : pst[p] = "quar")
W_Hurt == ~(quiet /\ ~Target)
=============================================================================
