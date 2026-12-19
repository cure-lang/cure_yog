# Phase 1 — the verified algorithmic core

**Goal:** grow `yog-cure` from the 4-module spike to the shippable core
(~60 algorithms), leaning on `@total true` for verification.

**Decisions locked in:**

- **Layout:** flattened `lib/*.cure` so `cure audit trust <Module>` works
  without `--path`.
- **Proof story:** `@total true` is the verification win; `proof` containers
  stay determinism statements (see `SPIKE.md` for why `Equivalent` cannot
  state the interesting laws).

---

## Progress

| Module | Status | Tests |
|---|---|---|
| `Yog.Graph` | ✅ complete | 22 |
| `Yog.PairingHeap` | ✅ spike | 12 |
| `Yog.Traversal` | ✅ BFS, DFS, topo sort, reachability, acyclicity | 18 |
| `Yog.Pathfinding` | ✅ Bellman-Ford, Floyd-Warshall, A*, widest path, bidirectional, Yen, path reconstruction | 30 |
| `Yog.Pathfinding.Dijkstra` | ✅ spike | 7 |
| `Yog.Connectivity` | ✅ components, Kosaraju SCC, bridges, articulation points, k-core | 21 |
| `Yog.Connectivity.Tarjan` | ✅ spike | 8 |
| `Yog.Centrality` | ✅ degree, closeness, betweenness, PageRank, HITS | 16 |
| `Yog.Operation` | ✅ union, intersection, difference, complement, product, isomorphism | 26 |
| `Yog.DAG` | ✅ longest/shortest path, generations, ancestors, path count | 23 |
| `Yog.Health` | ✅ eccentricity, diameter, radius, APL, efficiency, assortativity | 19 |
| `Yog.Transform` | ✅ ego graph, transitive closure/reduction, contract, quotient | 24 |
| `Yog.Property` | ✅ bipartite, Eulerian, cliques, tree/forest, planarity | 30 |
| `Yog.Generator` | ✅ complete, cycle, path, star, wheel, bipartite, tree, Petersen, grid | 25 |
| `Yog.Render` | ✅ DOT, Mermaid, ASCII | 16 |
| `Yog.IO` | ✅ TGF, adjacency list, adjacency matrix (read + write) | 17 |
| **Total** | **16 modules** | **315 tests, 0 failed** |

### Verification gates

| Gate | Result |
|---|---|
| `cure check lib/*.cure` | 16/16 OK |
| `cure test --doctests` | 315 passed, 0 failed |
| `cure fmt --check` | All files are formatted |
| `cure verify --strict` | 1 certificate verified |
| `cure audit trust` (all modules) | `ABSURD (0)` `UNAUDITED (0)` |

> **Read `NOTES.md` before writing a new module.** It collects the Cure
> gotchas learned the hard way — the `let`-substitution trap in particular.

---

## What was added in Phase 1

### `Yog.Graph` completed

The spike had construction, queries, and `transpose`. Phase 1 added:

- **Mutation** — `remove_edge`, `remove_node` (drops incident edges from both
  maps, so no dangling references), `drop_edge`, `drop_nbr`, `prune_edges`.
- **Transformation** — `map_nodes`, `map_edges` (topology-preserving).
- **Filtering** — `filter_nodes`, `subgraph` (induced subgraph on a node list).
- **Enumeration** — `edges`, returning `%[from, to, weight]` triples.

All 22 new tests pass. The properties mirror the Elixir suite's
`transform_test.exs`: transpose involutivity, map-nodes identity, filter-nodes
consistency, edge-count invariants.

### `Yog.Traversal` (new)

- `bfs` / `bfs_loop` — breadth-first order, each node once.
- `dfs` / `dfs_loop` — depth-first pre-order.
- `topological_sort` — Kahn's algorithm, `Some(order)` or `None()` on a cycle.
- `reachable`, `acyclic`.

18 tests, mirroring `traversal_test.exs`: BFS visits each reachable node
exactly once, DFS and BFS agree on the reachable set, a topological order
respects every edge, cyclicity is exclusive.

### `Yog.Pathfinding` (new)

- `bellman_ford` — handles negative weights, returns `None()` on a reachable
  negative cycle.
- `floyd_warshall` — all-pairs distances, `k` loop outermost.
- `astar` — heuristic-guided single-pair search.
- `unweighted_distances` — the unit-weight BFS case, no heap.

16 tests, mirroring `pathfinding_test.exs`: Dijkstra / Bellman-Ford / A* (zero
heuristic) agree on non-negative weights, Floyd-Warshall agrees with Dijkstra,
the diagonal is 0, a negative cycle is detected, an unreachable node is absent.

### `Yog.Connectivity` (new)

- `connected_components` — the undirected partition.
- `kosaraju` — SCCs via two passes (finish-order DFS, then transpose DFS).
- `bridges` — edges whose removal disconnects.
- `articulation_points` — nodes whose removal disconnects.
- `k_core` — the maximal subgraph with minimum degree >= k.

21 tests, mirroring `component_test.exs`: the SCCs partition the node set, a
triangle has no bridges and no articulation points, every path edge is a
bridge, and a k-core node has degree >= k within the core.

### `Yog.Centrality` (new)

- `degree_centrality` / `out_degree` / `in_degree` — the simplest measure.
- `closeness_centrality` — inverse of the mean distance to every other node.
- `betweenness_centrality` — how often a node lies on shortest paths.
- `pagerank` — link-quality importance, power iteration with dangling-node
  redistribution.
- `hits` — hub and authority scores, power iteration.

All values are `Int` scaled by 1000 (closeness, betweenness) or a million
(PageRank, HITS) so the maps stay monomorphic — noted in the module doc.

16 tests, mirroring `centrality_test.exs`: the centre of a star has strictly
higher centrality than any leaf, and the PageRank scores sum to 1.

### `Yog.Operation` (new)

- `union`, `intersection`, `difference`, `symmetric_difference` — the set
  operations, combining graphs **by node id**.
- `complement` — every node, every edge not present (no self-loops).
- `disjoint_union` — union with the second graph's ids re-indexed.
- `cartesian_product` — the graph product.
- `isomorphic` — a structural fingerprint (node count, edge count, sorted
  degree sequence). Necessary but not sufficient — a `false` is definitive, a
  `true` is not.
- `degree_sequence`, `max_id`, `relabel`.

26 tests, mirroring `operation_test.exs`: union contains all nodes and edges
from both, intersection of a graph with itself is the graph, difference of a
graph with itself is empty, isomorphism is reflexive, the product's node count
is the product of the operand node counts.

### `Yog.DAG` (new)

- `longest_path` / `shortest_path` — one sweep over the topological order.
- `generations` — layer-by-layer ordering (the parallel schedule).
- `ancestors` / `descendants` — transitive reachability.
- `path_count` — how many distinct paths connect two nodes.
- `sources` / `sinks` — nodes with no in-edges / no out-edges.

Each takes the topological order as a parameter rather than computing it —
the caller decides whether to check `acyclic` first.

23 tests: sources and sinks of a diamond, the longest path is at least the
shortest, every node appears in exactly one generation, and the diamond has
three paths from source to sink.

### `Yog.Health` (new)

- `eccentricity` — the longest shortest-path distance from each node.
- `diameter` / `radius` — the largest and smallest eccentricity.
- `average_path_length` — the mean shortest-path distance (`Option(Int)`,
  `None()` when there are no reachable pairs).
- `global_efficiency` — the mean of `1 / distance`.
- `assortativity` — the degree-correlation coefficient, scaled by 1000.

All distances come from the unweighted BFS, so each edge counts as weight 1.
A weighted variant would need a different distance source — noted in the
module doc rather than hidden.

19 tests, mirroring `health_test.exs`: the diameter of P_5 is 4 and its radius
2, a complete graph has diameter and radius 1, a regular graph has
assortativity 0, and a complete graph has global efficiency 1000.

> **On the star assortativity test.** The Elixir suite asserts a star has
> *negative* assortativity. Here it is 0: every edge of a star has the same
> degree pair `(4, 1)`, so neither variable has any variance and the Pearson
> correlation is undefined (0/0). The Elixir assertion holds only when the
> leaf degrees vary. The test asserts 0 and documents why.

### `Yog.Transform` (new)

- `ego_graph` / `within_hops` — the k-hop neighbourhood of a node, as an
  induced subgraph.
- `transitive_closure` — add an edge wherever a path exists.
- `transitive_reduction` — remove every edge a longer path already implies.
- `contract` — merge two nodes into one, rewiring the edges.
- `quotient` — contract every community in a partition.

24 tests, mirroring `transform_test.exs`: the closure is idempotent,
`closure(reduction(g)) == closure(g)`, the ego graph contains its seed, and
contracting two nodes reduces the count by one.

> **Directed vs undirected matters.** The 1-hop ego graph of a node in a
> *directed* path is `{node, next}` — only out-edges count. The same node in an
> *undirected* path reaches both neighbours. Two of the tests initially assumed
> undirected behaviour on a directed graph; the fix was the test, not the code.

### `Yog.Property` (new)

- `bipartite` — 2-colourability, via a BFS colouring.
- `eulerian_circuit` / `eulerian_path` — even degrees (plus connected), or
  exactly 0/2 odd-degree nodes.
- `maximal_cliques` / `max_clique` — Bron-Kerbosch with pivoting.
- `tree` / `forest` / `connected` / `complete`.
- `planar` — the cheap necessary conditions only (`E <= 3V-6`, no `K_5`).
  A `false` is definitive; a `true` means "not obviously non-planar".

30 tests, mirroring `bipartite_test.exs`, `cyclicity_test.exs`, and
`eulerian_test.exs`: a bipartite graph is 2-colourable, a tree is connected
with `E = V-1`, a 4-cycle has an Eulerian circuit, and `K_5` is not planar.

> **On `acyclic` and undirected graphs.** `acyclic` uses `topological_sort`,
> which is a *directed* notion. An undirected path stores both `0->1` and
> `1->0`, so it has a 2-cycle and `acyclic` correctly reports `false`. `tree`
> and `forest` therefore use the undirected edge count (`E = V-1`, `E = V-c`)
> instead.

### `Yog.Pathfinding` (completed)

The spike had Bellman-Ford, Floyd-Warshall, A*, and unweighted BFS. Phase 1
added the rest:

- `widest_path` — the bottleneck variant of Dijkstra (max-heap via negated
  keys).
- `bidirectional` — two frontiers, forward on `g` and backward on the
  transpose.
- `shortest_path_nodes` — path reconstruction over the predecessor edges.
- `yen_k_shortest` — the `k` shortest loopless paths (spur node + blocked
  edges).

14 more tests: widest path on the diamond is 3, bidirectional agrees with
Dijkstra, the reconstructed path is `[0,1,2,3]`, and the diamond has three
paths from 0 to 3.

### `Yog.Generator` (new)

Eleven classic graph shapes: `complete`, `cycle`, `path`, `star`, `wheel`,
`complete_bipartite`, `binary_tree`, `petersen`, `empty`, `grid_2d`.

25 tests: `K_4` has 12 stored edges and degree 3, `C_5` has 10 and degree 2,
the Petersen graph has 10 nodes / 30 stored edges / degree 3, a depth-2 binary
tree has 7 nodes, and a 2x3 grid has 14 stored edges.

> **Every counter-based helper is runtime-only.** A generator that recurses on
> `i + 1` cannot certify `@total true` — the termination checker only sees
> structural descent. This is the same finding as `isqrt` in `Yog.Health`
> (`NOTES.md` §12). The whole `Yog.Generator` module carries no `@total true`
> for that reason.

### `Yog.Render` (new)

- `to_dot` — Graphviz DOT. `digraph` for a directed graph, `graph` for an
  undirected one. A unit weight prints no label; any other weight gets
  `[label="w"]`.
- `to_mermaid` — a Mermaid `flowchart` block (`LR` directed, `TD` undirected),
  with `-->|w|` for a weighted edge.
- `to_ascii` — a plain-text adjacency listing, one line per node.

16 tests: a directed graph renders `digraph`, an undirected one `graph`, a unit
weight prints no label, and the output closes with a brace.

### `Yog.IO` (new)

- `to_tgf` / `from_tgf` — Trivial Graph Format, with a `#` separator.
- `to_adjacency_list` / `from_adjacency_list` — one `id: n1 n2` line per node.
- `to_adjacency_matrix` — a dense `0`/`1` grid.

17 tests: a TGF round-trip preserves the node and edge counts, an adjacency
list round-trips too, and a malformed line returns `Error`.

> **Readers return `Result`.** `from_tgf` and `from_adjacency_list` return
> `Result(Graph, String)` — `Ok(graph)` on success, `Error("reason")` on a
> malformed line. That is the port's first use of `Result` in a public API,
> and it matches the Elixir library's `{:ok, graph}` / `{:error, reason}`
> convention.

---

## Fourteen bugs found while building Phase 1

### 1. `let ... in` on one line breaks `cure fmt`'s round-trip

```cure
fn f(x: Int) -> Int = let y = x + 1 in y * 2
```

`cure fmt --check` fails with `:ast_mismatch`. The multi-line `let` form is
fine. **Workaround:** use the multi-line `let` (applied in `filter_nodes`).

This is a third instance of the same class as the cons-pattern bug
(`SPIKE.md` §Phase 0.5) — the formatter's round-trip check rejects a construct
it renders differently. Not yet filed.

### 2. `let` is substitution-based — a captured `let` binding is re-evaluated

This one was a **correctness** bug, not a formatting one.

`kahn` originally computed `let ready = ready_nodes(...)` and then passed
`ready` into a closure (`drop_ready` uses `fn(id) -> not_in(ready, id)`).
Because Cure's `let` is substitution-based, the closure saw a re-evaluated
`ready`, and the topological sort **silently lost a node** — the diamond sorted
to `[0, 1, 2]` instead of `[0, 1, 2, 3]`.

**Fix:** pass `ready` as a function parameter (`kahn_step`), which is bound
once. Documented in the `kahn` doc comment so the next person doesn't
reintroduce it.

> This is worth remembering for the rest of the port: **a `let`-bound value
> captured by a closure is not bound once.** Any algorithm that threads state
> through a closure must take that state as a parameter.

### 3. Nested-loop algorithms must thread the full index list separately

Floyd-Warshall is three nested loops over the same node list. The natural
translation recurses on the list at each level:

```cure
fn fw_k(g, ids, d) = match ids
  [] -> d
  [k | rest] -> fw_k(g, rest, fw_i(ids, k, d))   # BUG
```

Passing `ids` (the *shrinking* list) as the `i` list makes the inner loops
shrink with `k`, so most `(i, j)` pairs are never considered and the closure
is incomplete — the matrix came back equal to the initial one.

**Fix:** hold the full list in a separate parameter at every level
(`fw_k_walk(g, all, todo, d)`, `fw_i_walk(all, todo, k, d)`), recursing on
`todo` while passing `all` to the inner loop.

This is the same shape as bug #2 — a value that must stay *fixed* across
recursion being conflated with the value that *shrinks*. Found by bisecting:
`fw_update` worked, `fw_j` worked, `fw_i` worked, `fw_k` did not.

### 4. `let` used twice re-evaluates — the same bug, three more times

`let done = dfs_finish(...)` followed by `first_of(done)` and `second_of(done)`
runs the whole DFS **twice** with different state. The same pattern appeared in
`finish_order`, `dfs_walk_finish`, and `ap_dfs`. Fixed by passing the pair as a
function parameter (`finish_after`, `dfs_walk_after`, `ap_dfs_after`) — a
parameter is bound once.

Tuple patterns in a `match` arm are not supported (`E090`), so the pair is
destructured by `first_of`/`second_of` on the parameter rather than by pattern.

### 5. `bfs` ignores the `seen` set

Kosaraju's second pass called `bfs(gt, v)` on the transpose. That walks the
*whole* reachable set, so a component swallowed nodes already assigned to an
earlier one — the component count came out right but the components overlapped
and the total membership was wrong. Fixed by filtering the BFS result through
`seen` (`unseen_only`).

### 6. Comparing a node id to a discovery time

`bridge_back` and `ap_back` skipped the parent edge with
`w == Std.Map.get_or(st.disc, v, -1)` — comparing a **node id** against a
**discovery time**. It should compare against the DFS *parent*. That made every
path edge look like a bridge.

### 7. The articulation-point root rule

`ap_tree` marks `v` whenever `low[w] >= disc[v]`, which is true for a DFS root
with any child. The standard rule: a root is an articulation point only with
**more than one** DFS child. Counting neighbors with `disc[w] > disc[v]` (the
obvious shortcut) counts *descendants*, so a triangle's root looked like it had
two children — every node of a triangle was reported. Fixed by threading the
real direct-child count out of `ap_children`.

### 8. `let ready` used four times — the `let` trap again

`gen_loop` bound `let ready = gen_ready(...)` and then used `ready` in the
length check, twice in the recursive call, and in the accumulator — four
substitutions, four re-evaluations of the readiness scan. Fixed the same way:
`gen_step(g, remaining, ready, placed, acc)` takes it as a parameter.

This is the fifth occurrence of the `let`-substitution trap. See `NOTES.md` §1.

### 9. `bipartite`'s frontier never emptied — infinite loop

`colour_loop` pushed `new_frontier(g, u, c2)` onto the frontier, and that
returned **all** of `u`'s neighbours — including the already-coloured ones. So
every node was re-enqueued forever. The whole test suite hung; it took a
bisect (move `property_test.cure` aside, run a single-test probe) to find it.

Fixed: `new_frontier(g, u, before, after)` returns only the neighbours absent
from `before`. See `NOTES.md` §3.

### 10. Bron-Kerbosch passed the *wrong* candidate set

Two separate mistakes in the same function:

- `bk_walk` passed `rest` to `bk_recurse` — the candidate set never shrank, so
each level reconsidered every candidate (exponential blowup).
- After that fix, `bk_walk` passed the **current** `p`, which the loop had
already whittled down. The recursion needs the candidate set as it was when
`bk_walk` started. A 4-path reported 2 maximal cliques instead of 3.

Fixed by threading two parameters — `all` (the original set) and `todo` (the
part still to iterate). See `NOTES.md` §3, "the loop variable is not the
original value".

### 12. `widest_path` pushed the source with key `0`

The bottleneck search keys the heap by `-bottleneck` so the min-heap pops the
widest first. The source was pushed with key `0`, making its bottleneck
`0 - 0 = 0` — and then `min(0, w) = 0` on every edge, so the whole search
returned 0. The source's capacity must be larger than any edge weight
(an "infinity" sentinel).

### 13. `bidirectional` only advanced the forward frontier

The loop popped from the forward heap only. The backward map stayed empty, so
the two searches never met and the loop ran to exhaustion returning `None()`.
Rewrote to alternate one forward step and one backward step. A second bug in
the same function: `bidir_backward` passed the *transpose* where the original
graph was needed, so the next forward step relaxed into the wrong graph.

### 14. `shortest_path_nodes` mixed BFS distances with weighted comparisons

`pick_pred` checks `dist[p] + w == dist[node]` where `w` is the **edge weight**.
That only holds for the weighted distances — using `unweighted_distances`
gives a path of the right *length* but the wrong *nodes*. Switched to
`shortest_paths`.

---

## Next in Phase 1

- `Yog.Generator` (remaining) — random graph models (Erdős-Rényi, Barabási-
  Albert, Watts-Strogatz, SBM).
- `Yog.Layout` — circular, random, spring, shell, grid.
- `Yog.IO` (remaining) — Pajek, LEDA, Graph6, Sparse6, GDF, GEXF, GraphML.
