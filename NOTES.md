# Coding notes for the Cure port

Things learned the hard way. Read this before writing a new module.

---

## 1. `let` is substitution-based — never use a binding twice

**This is the most common source of bugs in the port: four occurrences across
two modules, all silent (wrong answer, not an error).**

Cure's `let` is not a let-binding — it *substitutes* the right-hand side at
each use. So using a `let`-bound value twice **re-evaluates the expression
twice**, with whatever state it captured.

```cure
# BUG: the DFS runs twice, with different state each time
let done = dfs_finish(g, v, seen, acc)
finish_order(g, rest, first_of(done), second_of(done))

# FIX: a function parameter is bound once
finish_after(g, rest, dfs_finish(g, v, seen, acc))

local fn finish_after(g: Graph, rest: List(Int), done: Tuple(...)) -> ... =
  finish_order(g, rest, first_of(done), second_of(done))
```

**The rule:** if a value is used more than once — especially if it is the
result of a recursive call, or is captured by a closure — pass it as a function
parameter, not a `let` binding.

### The closure variant

A `let`-bound value captured by a closure is also re-evaluated:

```cure
# BUG: the closure sees a re-evaluated `ready`
let ready = ready_nodes(g, remaining, placed)
Std.List.filter(remaining, fn(id) -> not_in(ready, id))

# FIX: pass `ready` as a parameter to the helper that builds the closure
drop_ready(remaining, ready)
```

This one made Kahn's topological sort silently lose a node.

### How to spot it

- `let x = <recursive call>` followed by two uses of `x` → **bug**.
- `let x = <anything>` captured in a `fn(...)` closure → **bug**.
- `let x = <cheap pure expression>` used once → fine.

### The compiler will tell you — sometimes

When a `let`-bound value is used more than once, the compiler reports
`E093 REPEATED BINDING NEEDS A TYPE`:

```
Cure cannot synthesize a type for `dists`'s initializer. Substituting the
initializer at its 2 uses would duplicate the expression instead of evaluating
and binding it once.

Hint: Add a type between `dists` and `=` so the initializer is bound once
```

**Adding the type annotation fixes it** — `let dists: Map(Int, Int) =
unweighted_distances(g, id)` binds once instead of substituting:

```cure
let dists: Map(Int, Int) = unweighted_distances(g, id)   # bound once
```

So there are two fixes: a type annotation on the `let`, or a function
parameter. Prefer the parameter when the value is passed into a recursive
call; the annotation is enough when it is only read twice in the same body.

**But the compiler only catches some cases.** It did not complain about
`let share = ...` used twice in `send_rank`, nor about the closure cases —
those failed silently. Do not rely on the diagnostic.

---

## 2. Nested-loop algorithms must thread the full index list separately

When translating a nested loop, the *outer* list shrinks as you recurse, but
the *inner* loops need the **full** list every time.

```cure
# BUG: `ids` shrinks with `k`, so the inner loops shrink too
fn fw_k(g, ids, d) = match ids
  [] -> d
  [k | rest] -> fw_k(g, rest, fw_i(ids, k, d))

# FIX: hold the full list in a separate parameter
fn fw_k(g, ids, d) = fw_k_walk(g, ids, ids, d)

fn fw_k_walk(g, all, todo, d) = match todo
  [] -> d
  [k | rest] -> fw_k_walk(g, all, rest, fw_i(all, k, d))
```

The symptom is subtle: the algorithm returns *something* plausible but
incomplete. Floyd-Warshall came back equal to the initial matrix.

---

## 3. Loop sets: too big, too small, and the wrong one

**The second most common bug in this port: five occurrences.**

When a recursive helper carries a "remaining" or "candidate" set, that set
must **shrink on every recursive call** — but shrink *correctly*. There are
two failure modes, and a third that is their mirror image.

### Too big: the set never shrinks → infinite loop

Passing the set unchanged makes the recursion never terminate.

The places this happened:

| Where | The set | Symptom |
|---|---|---|
| `bipartite`'s `colour_loop` | the frontier | **infinite loop** — every node re-enqueued forever |
| `bk_walk` (Bron-Kerbosch) | the candidate set `p` | **exponential blowup** — each level reconsiders every candidate |
| `fw_k` (Floyd-Warshall) | the index list | wrong answer — inner loops shrink with the outer one |
| `kahn` (topological sort) | the `ready` list | wrong answer — silently lost a node |
| `bk_walk` again (see below) | the candidate set `p` | wrong answer — 2 cliques instead of 3 |

```cure
# BUG: every neighbour pushed, including already-coloured ones
new_frontier(g, u) = Std.Map.keys(neighbors(g, u))
colour_loop(g, Std.List.append(rest, new_frontier(g, u)), ...)

# FIX: only the newly-coloured neighbours
new_frontier(g, u, before, after) = keep_not_in(neighbours, before)
```

**How to spot it:** for every recursive call in a loop, ask *what shrinks
here?* If the answer is "nothing", the loop does not terminate.

**How to spot the wrong-answer variant:** if the set shrinks but too much, the
result is plausible-looking but incomplete. Check the loop bound by hand on a
small graph before trusting a passing-looking result.

### The converse: the loop variable is not the original value

The mirror image of the same mistake. Inside a loop that walks a list, the
list variable has **already been mutated by earlier iterations**. Passing it
into a recursive call gives the *tail*, not the set the loop started with.

```cure
# BUG: `p` has already shrunk to the remaining candidates
fn bk_walk(g, r, p, x, pivot, acc) = match p
  [] -> acc
  [v | rest] ->
    match Std.Map.has_key(neighbors(g, pivot), v)
      true -> bk_walk(g, r, rest, x, pivot, acc)
      false -> bk_walk(g, r, rest, [v | x], pivot,
                 bk_recurse(g, r, v, p, x, acc))   # <-- p is the tail now

# FIX: thread the original set separately
fn bk_walk(g, r, all, todo, x, pivot, acc) = match todo
  [] -> acc
  [v | rest] ->
    match Std.Map.has_key(neighbors(g, pivot), v)
      true -> bk_walk(g, r, all, rest, x, pivot, acc)
      false -> bk_walk(g, r, all, rest, [v | x], pivot,
                 bk_recurse(g, r, v, all, x, acc))    # <-- all, not todo
```

Bron-Kerbosch lost `{2,3}` on a 4-path this way — 2 cliques instead of 3, with
no error and no hang. The loop iterates over `P \ N(pivot)` and `P` shrinks as
it goes, so every maximal clique containing an already-processed candidate
vanished.

**The general shape:** a loop needs *two* views of the same list — the whole
thing and the part still to do. Thread both as parameters (`all` / `todo`,
`ids` / `rest`). One variable cannot serve both purposes.

---

## 4. `spread` overwrites, `give_each` adds — check which you need

A helper that sets a value for every id (`spread`) is not the same as one that
adds to it (`give_each`). Using the wrong one silently discards accumulated
state.

```cure
# BUG: spread wipes the accumulated rank
match Std.List.length(nbrs) == 0
  true -> spread(all, share / n, acc)

# FIX: add to what is already there
match Std.List.length(nbrs) == 0
  true -> give_each(all, share / n, acc)
```

PageRank's dangling-node redistribution used `spread`, which reset every
node's rank to the share — leaving the whole vector at zero.

**The general lesson:** when a helper is named after the *shape* of what it
does (`spread`, `mark_all`, `give_each`), check whether it overwrites or
accumulates before reusing it in a new context.

---

## 5. A traversal that ignores its `seen` set produces overlapping results

`bfs(g, v)` walks the whole reachable set. If you call it inside a loop that
tracks visited nodes, you must filter the result:

```cure
# BUG: the component swallows nodes already assigned to an earlier one
let comp = bfs(gt, v)
kosaraju_walk(gt, rest, mark_all(comp, seen), [comp | acc])

# FIX: restrict to unseen
let comp = unseen_only(bfs(gt, v), seen)
```

Symptom: the count of components is right, but the components overlap and the
total membership is wrong.

---

## 6. Don't compare a node id to a discovery time

DFS state keeps `disc: Map(Int, Int)` (node → discovery time). It is easy to
write `w == disc[v]` thinking you are comparing nodes — you are comparing a
**node id** to a **time**.

```cure
# BUG: compares a node id to a discovery time
match w == Std.Map.get_or(st.disc, v, -1)

# FIX: skip the DFS parent
match w == parent
```

Symptom: every edge of a path looks like a bridge.

---

## 7. `Std.Map.get` raises on a missing key

`Std.Map.get(m, k)` is `:maps.get/2` — it throws `badkey`. Use `fetch` (returns
`Option`) or `get_or(m, k, default)` for a total lookup.

In tests, `Std.Map.get(row, j)` on a sparse row throws instead of failing the
assertion.

---

## 8. `Std.Map.new()` cannot infer its own type parameters

A bare `Std.Map.new()` inside a record constructor or a `let` leaves the
implicit arguments unconstrained (`E011`). A `let` annotation does **not** feed
the solver. Only a function's declared return type does:

```cure
# works — the return type pins the parameters
local fn no_int_map() -> Map(Int, Int) = Std.Map.new()
```

This is the pattern `Std.Set.new/0` uses.

---

## 9. Type aliases over `Map` are opaque

`type Adjacency = Map(Int, Map(Int, Int))` is opaque both to implicit-argument
solving and to record-field type checking. Two aliases over `Map` also collide
with `E105 DUPLICATE CONSTRUCTOR`. Spell the nested generic out inline.

---

## 10. Record literals and updates must be on one line

A `Graph{g | a: ..., b: ...}` split across lines is a parse error. Pack the
fields onto one line even where it reads long.

---

## 11. Tuple patterns in a `match` arm are not supported

`%[a, b] -> ...` in a `match` arm fails with `E090`. Destructure with
`first_of`/`second_of` helpers instead.

---

## 12. `@total true` certifies only *structural* descent

A function that recurses on a **computed** value (`pop(h)`, `rest` after a
`Std.List` walk, the result of `Std.List.append`) will not certify. Neither
will a `foldl` whose lambda recurses (the lambda hides the descent).

Certify the structural helpers; leave the loops runtime-only. The compiler
allows this — "runtime-only functions may remain partial".

---

## 13. `cure fmt` round-trip failures

Three constructs make `cure fmt` fail its round-trip verification:

| Construct | Error | Workaround |
|---|---|---|
| `let y = x in y * 2` on one line | `:ast_mismatch` | multi-line `let` |
| `[a, b \| rest]` (fixed upstream) | `:ast_mismatch` | — |
| `###` doc in a `proof` container | `:doc_comment_mismatch` | `##` line docs |

The `###`-in-`proof` one is tracked as
[cure-lang#101](https://github.com/cure-lang/cure-lang/issues/101).

---

## 14. `cure audit trust` needs a flat `lib/`

The audit globs `*.cure` **non-recursively** in one directory, so a module in
`lib/yog/` that `use`s a sibling cannot be audited. Keeping `lib/*.cure` flat
makes `cure audit trust <Module>` work without `--path`.

---

## 15. `Std.List.contains` carries an `Equatable(t)` constraint

It cannot be discharged for `Int` inside a closure. The error surfaces as a
misleading `E093 TOO FEW ARGUMENTS` on an **unrelated earlier line**. Write an
explicit `in_list` recursion instead.

---

## 16. `cure bench` does not pass `lib/` as a source root

`cure bench` compiles each `bench/*.cure` file in isolation without `lib/`, so
`use Yog.*` fails with `E091 UNKNOWN MODULE`. Compile `lib` and `bench`
together with `cure compile lib bench` and invoke `:"Cure.Yog.Bench"` directly
on BEAM with `:timer.tc/1`.

---

## Testing pattern

When a test fails and the assertion message is uninformative (`not_equal`),
bisect by asserting a specific value in a throwaway probe test file:

```cure
fn test_len_is_one() -> Unit = Std.Test.assert_eq(Std.List.length(x), 1)
fn test_len_is_two() -> Unit = Std.Test.assert_eq(Std.List.length(x), 2)
```

A passing probe reveals the value. Delete the probe file afterwards.

Bisecting the *function* is faster than bisecting the value: if `fw_update`,
`fw_j`, and `fw_i` all pass but `fw_k` fails, the bug is in the loop plumbing.
