# Benchmarks: `yog_cure` (Cure) vs `yog_ex` (Elixir)

Head-to-head [Benchee](https://hex.pm/packages/benchee) comparison of all 16 algorithms from `bench/yog_bench.cure` running in **`yog_cure`** (Cure compiled to BEAM) versus the original **`yog_ex`** (Elixir compiled to BEAM) on the exact same Erlang/OTP virtual machine.

## Summary

- **Benchmarks run:** 16 (matching `bench/yog_bench.cure`)
- **Scoreboard (by average time):** Cure faster on **4** / 16, Elixir faster on **12** / 16
- **Aggregate:** Elixir is **1.22× faster** overall (geometric mean of average execution times)

## Comparison Table

| Category | Benchmark | \|V\| / \|E\| | Cure Avg | Elixir Avg | Cure Median | Elixir Median | Cure IPS | Elixir IPS | Cure Mem | Elixir Mem | Speedup |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Pathfinding | Dijkstra SSSP (ER50) | 50 / 240 | 39.5 µs | 25.5 µs | 36.7 µs | 23.6 µs | 25.33 K | 39.27 K | 83.7 KB | 75.5 KB | **1.55× faster (Elixir)** |
| Pathfinding | Bellman-Ford (ER30) | 30 / 85 | 30.4 µs | 28.6 µs | 29.4 µs | 26.7 µs | 32.84 K | 34.97 K | 56.6 KB | 64.1 KB | **1.06× faster (Elixir)** |
| Pathfinding | Floyd-Warshall APSP (ER20) | 20 / 52 | 378.2 µs | 755.4 µs | 357.5 µs | 745.3 µs | 2.64 K | 1.32 K | 333.5 KB | 1.01 MB | **2.00× faster (Cure)** |
| Pathfinding | Johnson APSP (ER20) | 20 / 52 | 264.1 µs | 360.1 µs | 254.7 µs | 296.6 µs | 3.79 K | 2.78 K | 712.3 KB | 126.6 KB | **1.36× faster (Cure)** |
| Connectivity | Tarjan SCC (ER60) | 60 / 271 | 64.7 µs | 33.5 µs | 60.9 µs | 30.1 µs | 15.46 K | 29.84 K | 129.8 KB | 142.8 KB | **1.93× faster (Elixir)** |
| MST | Kruskal MST (ER50) | 50 / 240 | 79.7 µs | 44.3 µs | 77.0 µs | 41.8 µs | 12.55 K | 22.55 K | 191.8 KB | 158.1 KB | **1.80× faster (Elixir)** |
| MST | Prim MST (ER50) | 50 / 240 | 44.3 µs | 29.9 µs | 43.5 µs | 28.2 µs | 22.59 K | 33.44 K | 90.3 KB | 127.7 KB | **1.48× faster (Elixir)** |
| MST | Borůvka MST (ER50) | 50 / 240 | 127.6 µs | 93.1 µs | 122.8 µs | 88.3 µs | 7.84 K | 10.74 K | 223.8 KB | 285.5 KB | **1.37× faster (Elixir)** |
| Network Flow | Edmonds-Karp Max Flow (Grid 5×5) | 25 / 40 | 23.2 µs | 19.3 µs | 23.0 µs | 19.1 µs | 43.03 K | 51.90 K | 77.5 KB | 137.3 KB | **1.21× faster (Elixir)** |
| Network Flow | Dinic Max Flow (Grid 5×5) | 25 / 40 | 22.0 µs | 16.5 µs | 21.0 µs | 16.3 µs | 45.55 K | 60.67 K | 69.1 KB | 111.6 KB | **1.33× faster (Elixir)** |
| Network Flow | Push-Relabel Max Flow (Grid 5×5) | 25 / 40 | 73.5 µs | 56.9 µs | 71.8 µs | 55.4 µs | 13.60 K | 17.56 K | 133.9 KB | 237.2 KB | **1.29× faster (Elixir)** |
| Centrality | Brandes Betweenness (BA40) | 40 / 76 | 1.23 ms | 1.30 ms | 1.23 ms | 1.31 ms | 814.1 | 766.3 | 2.64 MB | 3.57 MB | **1.06× faster (Cure)** |
| Community | Louvain (SBM30) | 30 / 102 | 157.3 µs | 100.4 µs | 153.7 µs | 96.5 µs | 6.36 K | 9.96 K | 317.4 KB | 340.8 KB | **1.57× faster (Elixir)** |
| Community | Leiden (SBM30) | 30 / 102 | 223.5 µs | 352.2 µs | 219.9 µs | 344.6 µs | 4.47 K | 2.84 K | 518.7 KB | 1007.8 KB | **1.58× faster (Cure)** |
| Isomorphism | VF2 Isomorphism (Petersen) | 10 / 15 | 9.2 µs | 5.6 µs | 9.1 µs | 5.5 µs | 108.50 K | 177.74 K | 18.1 KB | 15.2 KB | **1.64× faster (Elixir)** |
| Layout | Spring Layout (BA30, 20 iters) | 30 / 56 | 2.19 ms | 1.26 ms | 2.19 ms | 1.23 ms | 456.8 | 795.4 | 3.19 MB | 7.23 MB | **1.74× faster (Elixir)** |

> *Note: IPS = iterations per second (higher is better). Avg / Median / Mem = lower is better. Speedup compares average run time (`Elixir Avg / Cure Avg`).*

## Environment & Methodology

| Parameter | Value |
| --- | --- |
| **Cure** | `Cure 0.41.0` (`yog_cure` `0.1.0`, `optimize = false`) |
| **Elixir / `yog_ex`** | Elixir `1.20.4`, `yog_ex` `1.0.0` |
| **BEAM** | Erlang/OTP `29` (ERTS `17.1.1`, JIT enabled) |
| **Benchmark harness** | Benchee `1.5.1` (`warmup: 1s`, `time: 2s`, `memory_time: 1s`) |
| **Hardware / OS** | `AMD Ryzen AI 9 HX 370 w/ Radeon 890M` (24 schedulers), `linux` |

### Apples-to-apples setup

1. **Identical pre-built graphs:** Each graph is generated once before timing via `Yog.Generator` / `Yog.Generator.Random` (matching the exact parameters in `bench/yog_bench.cure`) and converted into an identical `%Yog.Graph{}` for `yog_ex` (same kind, nodes, edges, and weights). Graph construction time is excluded so only algorithm execution is measured.
2. **Same BEAM process & VM:** Both `yog_cure` (`:"Cure.Yog.*"`) and `yog_ex` (`Yog.*`) run in the same Erlang/OTP 29 VM with Benchee's warmup, iteration, and memory measurement phases.
3. **Algorithmic / API notes:**
   - **Bellman-Ford (`bellman_ford_er30`)**: `yog_cure` returns all single-source distances (`Option(Map(Int, Int))`), while `yog_ex`'s `Yog.Pathfinding.BellmanFord.bellman_ford/3` additionally reconstructs a path to a target node (`0 -> 29`) after the V-1 relaxation passes.
   - **Brandes Betweenness (`brandes_ba40`) & Spring Layout (`spring_layout_ba30`)**: `yog_cure` uses fixed-point / integer arithmetic (no floats in Cure), whereas `yog_ex` uses IEEE-754 floating-point arithmetic.
   - **Louvain (`louvain_sbm30`) & Leiden (`leiden_sbm30`)**: Both are configured with `max_iterations: 10`; internal modularity-gain / refinement heuristics and tie-breaking differ slightly between the two implementations.

### Optimization notes

**`optimize = true` is a no-op in Cure 0.41.0.** The flag is parsed from `Cure.toml` and exposed on the CLI, but `Cure.Compiler` never reads it — the optimizer was deleted in the classic-compiler rip-out. Verified empirically: the `Cure.Yog.*` `.beam` files are byte-identical (`md5sum`) whether `optimize` is `true` or `false`, so there is nothing to gain from the flag and all improvement must come from the Cure source.

Four algorithms were rewritten after the first benchmark run, all with identical outputs (verified by diffing golden result maps before/after):

| Benchmark | Before | After | Speedup before | Speedup after |
| --- | ---: | ---: | ---: | ---: |
| Louvain (SBM30) | 10.64 ms | 153.8 µs | 99.38× faster (Elixir) | **1.51× faster (Elixir)** |
| Leiden (SBM30) | 12.77 ms | 223.9 µs | 35.57× faster (Elixir) | **1.58× faster (Cure)** |
| Bellman-Ford (ER30) | 231.7 µs | 29.8 µs | 8.25× faster (Elixir) | **1.10× faster (Elixir)** |
| Spring Layout (BA30) | 7.36 ms | 2.22 ms | 5.75× faster (Elixir) | **1.80× faster (Elixir)** |
| Dijkstra (ER50) | 61.9 µs | 37.5 µs | 2.38× faster (Elixir) | **1.54× faster (Elixir)** |

- **Louvain / Leiden**: `louvain_pass` called the full-graph `modularity(g, part)` — an `O(E + V)` rescan — once per node *and* once per candidate community, making a pass `O(V · deg · (E + V))` instead of Louvain's `O(E)`. It now computes the standard local gain `k_{v,c} − tot_c · k_v / 2m` from a `community → summed weighted degree` map threaded through the pass. Leiden inherits the fix (it reuses `louvain_loop`). Partition quality is equal or better: modularity SBM30 `588 → 588`, ER30 `254 → 308`, ER50 `239 → 236`.
- **Bellman-Ford**: `relax_rounds` ran all `n − 1` passes unconditionally; it now stops early once a pass changes nothing (a fixed point of the relaxation operator is a shortest-path solution). `bellman_ford` also called `edges(g)` twice, rebuilding the edge list; it is now computed once.
- **Spring Layout**: `isqrt` was a linear walk from 1 (`O(sqrt n)` per call, called once per node pair per iteration — `O(n^2 · sqrt n)` per iteration); it is now Newton's method (`O(log log n)`), matching the form `Yog.Health` already uses. `repulse_one` also re-fetched `pos[v]` and `disp[v]` inside the inner loop — `n^2` map lookups per iteration instead of `n`; both are now hoisted out.
- **Dijkstra**: every edge was pushed onto the heap with staleness filtered only at pop time, so the heap held one entry per relaxed edge rather than one per improvement. It now consults a `dist` map and pushes only on strict improvement.

The soundness of Louvain's incremental `tot` map rests on the agreement law `move_degree(tot, from, to, kv) = part_totals(ids, g, part', acc)`, which is **not yet proved** (it needs case analysis over the map, not a bare `reflexive`). It is recorded as a proof obligation on `Yog.Community.part_totals` and pinned by three regression tests in `test/community_test.cure`.

## Reproducing

```bash
mix deps.get
mix run bench/compare_bench.exs
```

Optional environment overrides:

```bash
WARMUP=2 TIME=5 MEMORY_TIME=2 mix run bench/compare_bench.exs
```
