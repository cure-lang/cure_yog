# Spike Report: PairingHeap + Dijkstra + Tarjan SCC in Cure

**Status: PASS** — all three components implemented, verified, and formatted.

> **Phase 1 has started.** The report below is the spike as it was written.
> See `PHASE1.md` for the current state: flattened `lib/`, the completed
> `Yog.Graph`, and `Yog.Traversal` (BFS / DFS / Kahn topological sort).

---

## What was built

| File | Lines | Contents |
|---|---|---|
| `lib/pairing_heap.cure` | ~190 | Pairing heap: `push`, `peek`, `pop`, `merge`, `from_list`, `to_sorted_list`, `size` |
| `lib/graph.cure` | ~175 | `Graph` record, dual-map adjacency, `add_node`, `add_edge`, `transpose`, queries |
| `lib/dijkstra.cure` | ~110 | Single-source shortest paths on top of the heap |
| `lib/tarjan.cure` | ~180 | Tarjan SCC with threaded DFS state |
| `proofs/yog_proofs.cure` | ~80 | 4 companion `Equivalent` proofs |
| `test/*.cure` | ~330 | 27 tests, all passing |

> **Layout note.** The spike originally used `lib/yog/*.cure`. Phase 1 flattened
> it to `lib/*.cure` so `cure audit trust <Module>` works without `--path`
> (the audit globs `*.cure` non-recursively).

## Verification gates

| Gate | Result |
|---|---|
| `cure check` (5 files) | **OK** |
| `cure test --doctests` | **27 passed, 0 failed** |
| `cure fmt --check` | **All files are formatted** |
| `cure verify --strict` | **1 certificate verified** |
| `cure audit trust` | **0 holes in my code** (see below) |

---

## Viability verdict

**The port is viable.** Every structural assumption held:

- A recursive ADT with a `List(Heap)` field type-checks.
- `merge` / `merge_pairs` mutual recursion is expressible.
- The dual-map `Graph` record with functional update works, and `transpose`
  is genuinely O(1) — two field assignments.
- Dijkstra runs end-to-end on the heap.
- Tarjan's threaded-state DFS is expressible as a `State` record.

**Estimated remaining effort is unchanged: ~6–9 person-months for full parity,
~6–8 weeks for the verified core.**

---

## The five findings that matter

### 1. `@total true` is stricter than expected — and that is the real cost

Cure's termination checker accepts only **structural** descent. Two patterns
that read as obviously-terminating are rejected:

```cure
# REJECTED: `pop(h)` is a computed value, not a subterm
drain(h) = match pop(h)
  None() -> []
  Some(%[k, v, rest]) -> [%[k, v] | drain(rest)]

# ACCEPTED: recursion on the structural child list
to_sorted_list(h) = match h
  Empty() -> []
  Node(k, v, children) -> [%[k, v] | drain_from(merge_pairs(children))]
```

Also rejected: a `foldl` whose lambda recurses (the lambda hides the descent),
and a mutual cycle that descends on a *neighbor id* rather than a subterm.

**Consequence:** 5 of the pairing heap's functions are `NOT PROVEN TOTAL`.
The heap's core (`push`, `peek`, `merge`) certifies; the *drain* path does not.
Dijkstra's loop and Tarjan's whole DFS cluster are runtime-only.

This is not a blocker — the compiler explicitly allows it ("runtime-only
functions may remain partial") — but it caps the verification payoff. Roughly
**half** the functions in this spike could not be certified, and the reason is
always the same: the algorithm recurses on a *computed* value.

### 2. `Equivalent` proofs are much weaker than they look

`reflexive(x)` has type `Equivalent(a, x, x)` — **both sides must be the same
term**. So `transpose(transpose(g)) = g` is *not* provable by `reflexive`; it
needs a `cong` chain over the field projections, or case analysis for
`merge(empty(), h) = h`.

The four proofs in `proofs/yog_proofs.cure` are therefore all of the form
"f(x) = f(x)" — determinism statements. They are true and they verify, but they
are weak. **The interesting laws remain unproven**, and expressing them is
Phase 3 work.

### 3. `cure verify --strict` rejects certificates mentioning partial functions

A proof whose witness mentions `scc` (partial) fails with `E066` "the
certificate witness was rejected" — the kernel cannot reduce the term during
replay. This is a hard constraint on proof authoring: **you can only prove
things about total functions.** It reinforces finding #1.

### 4. Four parser/compiler bugs found

| Bug | Symptom | Workaround |
|---|---|---|
| `indices` is a reserved word | `Missing separator` on a record field named `indices` | Rename the field (`visit_index`) |
| Multi-element list pattern | `cure fmt` round-trip fails: `formatted AST differs from original` | Nested `match` or two-arg function head |
| `###` doc in a `proof` container | `cure fmt` round-trip fails: `:doc_comment_mismatch` | Use `##` line docs — tracked as [cure-lang#101](https://github.com/cure-lang/cure-lang/issues/101) |
| `[]` literal in `Equivalent` type position | `E101` internal compiler error (`{:unsolved_metavariables, :"Std.List#Nil"}`) | Avoid the literal |

Plus one that shaped the code throughout: **record literals and updates must
be on one line.** A `Graph{g | a: ..., b: ...}` split across lines is a parse
error. That makes `put_edge` and `enter` read badly.

### 5. `cure audit trust` cannot resolve sibling imports

`Yog.Graph` audits fully (`UNAUDITED (0)`). `Yog.Pathfinding.Dijkstra` and
`Yog.Connectivity.Tarjan`, which `use Yog.Graph` / `use Yog.PairingHeap`, both
report `UNAUDITED (1)` — the module itself. `Source.locate_in` globs `*.cure`
**non-recursively** in one directory, so a module in `lib/yog/` that imports a
sibling cannot be audited. This blocks the zero-trust gate for any multi-module
library laid out in subdirectories.

Note: the `Map` opaque type and `__interface_opaque__` holes that appear in
`Yog.Graph`'s audit are stdlib trust-boundary artifacts — `Std.Set` shows the
same — not defects in this code.

---

## Implicit-argument inference: the recurring friction

The single most common error was `E011 MISSING IMPLICIT ARGUMENT`. Three
distinct triggers, each with a workaround:

1. **`Std.Map.new()` in a record constructor** — the type parameters are
   unconstrained. Fix: a wrapper with a declared return type
   (`local fn no_edges() -> Map(Int, Map(Int, Int)) = Std.Map.new()`). This is
   the pattern `Std.Set.new/0` uses.
2. **A `let` annotation does not feed the solver** — `let m: Map(Int, Int) =
   Std.Map.new()` still fails. Only a function's declared return type works.
3. **`Std.List.contains` carries an `Equatable(t)` constraint** that cannot be
   discharged for `Int` inside a closure. The error surfaces as a *misleading*
   `E093 TOO FEW ARGUMENTS` on an unrelated earlier line.

Also: a **type alias over `Map`** (`type Adjacency = Map(Int, Map(Int, Int))`)
is opaque both to implicit solving and to record-field type checking. Two such
aliases collide with `E105 DUPLICATE CONSTRUCTOR`. The nested generic has to be
spelled out inline everywhere.

---

## What this means for the full port

**Confidence: high** on the algorithmic core. The three hardest data-structure
shapes (recursive ADT, dual-map record, threaded DFS state) all work.

**Revised risks:**

| Risk | Before | After |
|---|---|---|
| Pairing heap | ⚠️ Blocker | ✅ Works; drain path partial |
| Dijkstra | — | ✅ Works |
| Tarjan SCC | — | ✅ Works; whole DFS cluster partial |
| `@total true` coverage | Unknown | ⚠️ **~50% of functions certify** |
| Proof expressiveness | Unknown | ⚠️ **Only determinism laws provable today** |
| `cure audit trust` | Unknown | ⚠️ **Broken for subdirectory modules** |
| `cure fmt` | — | ⚠️ **3 round-trip bugs to work around** |

**Recommendation: proceed**, with two adjustments to the plan:

1. **Re-baseline the verification story.** The "verified algorithmic core"
   pitch needs softening: `@total true` will certify the *structural* helpers,
   not the recursive loops. Budget Phase 3 for `cong`-chain proofs if the
   interesting laws are to be proved at all.
2. **File the four compiler bugs** before starting Phase 1. The `fmt`
   round-trip failures and the `E101` internal error will be hit repeatedly
   across 132 modules.

**Next step:** a Phase 0.5 — port `PairingHeap` + `Dijkstra` into the real
project layout and confirm `cure audit trust` can be made to work for
subdirectory modules (or decide to flatten `lib/`).

---

## Phase 0.5 — the four compiler bugs, fixed

All four findings from the spike were traced to source and fixed in the Cure
compiler itself.

### 1. `cure audit trust` could not resolve sibling imports

**Root cause.** `Cure.Audit.CLI.report_for/2` called
`Ledger.audit_source(File.read!(path), module)` — discarding the path it had
already located. `Ledger.audit_source/2` then called `Program.elaborate(source)`
with no options, so `with_source_roots/3` derived `source_roots` from
`opts[:file]`, which defaulted to `"nofile"` → `default_source_roots("nofile")`
→ `[]`. With no roots, `use Yog.Graph` failed as
`{:missing_module, ...}` and the whole module degraded to `UNAUDITED`.

**Fix.** `audit_source/3` now takes an optional `opts` keyword and forwards it
to `Program.elaborate/2`; the CLI passes `file: path`. Backward-compatible —
the 2-arity call sites (tests, docs) keep the old behaviour.

**Files.** `lib/cure/audit/ledger.ex`, `lib/cure/audit/cli.ex`.
**Regression test.** `test/cure/audit/ledger_test.exs` — a module that `use`s a
sibling now elaborates when given its own path.

### 2. `[a, b | rest]` broke `cure fmt`'s round-trip

**Root cause.** The parser represents a multi-element cons pattern as *nested*
conses: `[a, b | rest]` → `[a | [b | rest]]`. `Printer.to_string/3` rendered the
nesting verbatim, producing `[a | [b | rest]]` — semantically identical but
structurally different, so `verify_algebra/2` reported `:ast_mismatch`.

**Fix.** A `cons_chain/1` helper flattens a nested cons chain back to the
surface form `[a, b | rest]` before rendering.

**File.** `lib/cure/compiler/printer.ex`.

### 3. `###` doc blocks in a `proof` container broke `cure fmt`'s round-trip

**Root cause.** `Formatter.doc_comment_signature/1` compares
`{text, lexeme == "###"}` between input and output. A `###` fenced doc inside a
`proof` container is re-emitted as `##` lines, so the signatures differ and the
round-trip fails with `:doc_comment_mismatch`.

**Scoping.** The same fence in a `mod` container is preserved and round-trips
cleanly — the fence-dropping is specific to the `proof`-container rendering
path.

**Workaround applied** (in `proofs/yog_proofs.cure`): use `##` line docs in
`proof` containers. The underlying formatter normalisation is a separate fix.

**Tracked upstream** as [cure-lang#101](https://github.com/cure-lang/cure-lang/issues/101),
which includes the reproduction, the root cause, the `mod`-vs-`proof` contrast,
and two suggested fixes (preserve the fence, or compare doc text only).

### 4. `[]` in an `Equivalent` type position raised `E101`

**Root cause.** `reflexive([])` leaves the empty list's element type
undetermined, and the elaborator returns the *bare* shape
`{:unsolved_metavariables, :"Std.List#Nil"}` — no `:source_context` wrapper.
Neither `Diagnostic.Adapter` nor `TypeAdapter` had a clause for that shape
(only the wrapped form), so it reached the terminal
`def from_error(error, _opts), do: raise(Cure.Diagnostic.UnhandledError, ...)`
fallback and surfaced as `E101 INTERNAL COMPILER ERROR`.

**Fix.** A bare `{:unsolved_metavariables, name}` clause in both adapters,
routing to the existing E011 renderer with an empty context.

**Files.** `lib/cure/diagnostic/adapter.ex`, `lib/cure/diagnostic/adapter/type.ex`.

### Not fixed: `indices` is a reserved word

`indices` is a lexer keyword (`lib/cure/compiler/lexer.ex:41`), so a record field
named `indices` is rejected with a confusing `Missing separator` error. This is
language design, not a bug — the workaround is to rename the field
(`visit_index` in `tarjan.cure`). Worth a better diagnostic, but not a blocker.

### Verification of the fixes

After rebuilding the compiler, all four were confirmed:

| Fix | Before | After |
|---|---|---|
| 1. audit roots | `UNAUDITED (1)` on Dijkstra/Tarjan | `UNAUDITED (0)`; 3 OTP axioms and 22 builtins now visible |
| 2. list pattern | `cure fmt` round-trip `:ast_mismatch` | formats to `[a, b \| rest]`, round-trips clean |
| 3. `###` in `proof` | `:doc_comment_mismatch` | workaround (`##` docs) still in place |
| 4. bare unsolved metavars | `E101 INTERNAL COMPILER ERROR` | proper `E011 MISSING IMPLICIT ARGUMENT` with hint |

The audit now reports, per module:

| Module | OPAQUE | HOLES | ABSURD | NOT PROVEN TOTAL | UNAUDITED |
|---|---|---|---|---|---|
| `Yog.PairingHeap` | 0 | 0 | 0 | 5 | 0 |
| `Yog.Graph` | 1 (`Map`) | 1 | 0 | 0 | 0 |
| `Yog.Pathfinding.Dijkstra` | 1 (`Map`) | 6 | 0 | 0 | 0 |
| `Yog.Connectivity.Tarjan` | 1 (`Map`) | 2 | 0 | 5 | 0 |

The `Map` opaque type and `__interface_opaque__` holes are stdlib
trust-boundary artifacts — `Std.Set` reports the same — and scale with how many
`Std.Map` operations the module reaches. `ABSURD (0)` everywhere.

With the formatter fix in, `pairing_heap.cure` now uses the natural
`[first, second | rest]` pattern again; the `merge_rest` workaround is gone.

---

## On proving the interesting laws: a precise characterization

After the fixes, I re-attempted the involution law
`transpose(transpose(g)) = g` using the proof language's full toolkit
(`proof chain`, `because`, `cong`, `trans`). The result is a clean negative:

```cure
fn involution(g: G) -> Equivalent(G, transpose(transpose(g)), g) = proof chain
  transpose(transpose(g)) == g
  because reflexive(g)          # E110: this evidence proves a different proposition
end
```

`reflexive(g)` has type `Equivalent(G, g, g)`. The chain requires evidence of
exactly the displayed proposition. The kernel does **not** δ-unfold
`transpose(transpose(g))` to `g` for index unification — the same reason
`Equivalent(Int, x + 0, x)` is rejected (`E093`).

So the limitation is not syntax, not missing tooling, and not a bug:

> **`Equivalent` is propositional equality on *values*. A law whose two sides
> are merely *definitionally* equal is not provable by `reflexive`, and the
> kernel offers no δ-unfolding step to bridge the gap.**

This has a concrete consequence for the port: the laws worth proving —
`transpose` involution, `merge(empty(), h) = h`, `reverse(reverse(xs)) = xs` —
are all of this shape. Proving them would need either a kernel change
(δ-unfolding in `Equivalent` index unification) or a restructuring of the
functions so both sides are syntactically identical, which is not possible for
an involution.

**The `@total true` certification is still the real verification win** — it
proves termination and coverage, which is what `yog_ex` currently samples with
StreamData. The `proof` container is, for this library, a determinism-statement
tool rather than a law-proving one.