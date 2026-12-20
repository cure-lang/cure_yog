# yog-cure

A Cure port of the Elixir graph algorithm library [`yog_ex`](https://github.com/code-shoily/yog_ex).

This repository is a **dual-manifest Cure + Mix library**: `Cure.toml` drives the Cure CLI and proof verification (with runtime sources in `lib/` and formal proofs in `proofs/`), while `mix.exs` packages the library for Hex.pm and Elixir/Mix consumers via [`mix_cure`](https://hex.pm/packages/mix_cure).

## Installing in an Elixir / Mix project

Add `yog_cure` to your `mix.exs` dependencies:

```elixir
def deps do
  [
    {:yog_cure, "~> 0.1"}
  ]
end
```

By default, `mix_cure` compiles Cure sources using the standalone `cure` executable on `PATH` (or `CURE_BIN` / `$CURE_HOME/cure`). Preload the Cure standard library once when your application starts (and in `test/test_helper.exs`):

```elixir
MixCure.ensure_stdlib!()
```

Then use the `YogCure` Elixir facade:

```elixir
g =
  YogCure.directed()
  |> YogCure.add_node(0)
  |> YogCure.add_node(1)
  |> YogCure.add_node(2)
  |> YogCure.add_edge(0, 1, 4)
  |> YogCure.add_edge(1, 2, 3)
  |> YogCure.add_edge(0, 2, 10)

{:ok, 7} = YogCure.distance(g, 0, 2)
[0, 1, 2] = YogCure.shortest_path(g, 0, 2)
```

All 30 Cure modules are also available directly on the BEAM under the `:"Cure.Yog.*"` namespace.

## Verification & Testing

```bash
cure check lib/*.cure
cure test --doctests
cure fmt --check
cure verify --strict
cure doc
cure compile && cure bench
cure audit trust Yog.Graph
mix deps.get && mix test && mix docs && mix hex.build
```

## Module Index (30 modules)

### Core & Data Structures
- `Yog` (`lib/yog.cure`) — Top-level entry facade.
- `Yog.Graph` (`lib/graph.cure`) — Dual-map directed/undirected graph (`O(1)` transpose, mutation, mapping, filtering, induced subgraphs).
- `Yog.PairingHeap` (`lib/pairing_heap.cure`) — Persistent pairing heap priority queue.
- `Yog.DisjointSet` (`lib/disjoint_set.cure`) — Union-Find with path compression and union by rank.
- `Yog.Multi` (`lib/multi.cure`) — Directed/undirected multigraph with parallel edge IDs.
- `Yog.DAG.Model` (`lib/dag_model.cure`) — Enforced-acyclic `Dag` wrapper.
- `Yog.Builder` (`lib/builder.cure`) — String-to-Int `LabeledBuilder` and toroidal 2D grid builder.
- `Yog.Functional` (`lib/functional.cure`) — FGL-style inductive graph decomposition (`match_node`, `match_any`, `embed`, `ufold`, `grev`).

### Algorithms
- `Yog.Traversal` (`lib/traversal.cure`) — BFS, DFS, Kahn topological sort, reachability, acyclicity, implicit state-space BFS/DFS.
- `Yog.Pathfinding.Dijkstra` (`lib/dijkstra.cure`) — Single-source shortest paths.
- `Yog.Pathfinding` (`lib/pathfinding.cure`) — Bellman-Ford, Floyd-Warshall, Johnson, A*, unweighted BFS distances, widest path, bidirectional search, path reconstruction, Yen's k-shortest paths, LCA.
- `Yog.MST` (`lib/mst.cure`) — Kruskal, Prim, Boruvka, Chu-Liu/Edmonds directed arborescence, Wilson's uniform random spanning tree.
- `Yog.Flow` (`lib/flow.cure`) — Edmonds-Karp, Dinic, s-t Min-Cut, Stoer-Wagner global min-cut, edge-disjoint paths, Successive Shortest Path Min-Cost Max-Flow.
- `Yog.Matching` (`lib/matching.cure`) — Kuhn bipartite maximum matching, perfect matching check, greedy maximal matching.
- `Yog.Connectivity.Tarjan` (`lib/tarjan.cure`) — Tarjan strongly connected components.
- `Yog.Connectivity` (`lib/connectivity.cure`) — Connected components, Kosaraju SCC, bridges, articulation points, k-core.
- `Yog.Centrality` (`lib/centrality.cure`) — Degree, closeness, betweenness, Brandes O(V*E) betweenness, PageRank, HITS, eigenvector, Katz.
- `Yog.Community` (`lib/community.cure`) — Modularity, Label Propagation, Louvain, Girvan-Newman, Local Community, Clique Percolation (CPM), Fluid Communities.
- `Yog.DAG` (`lib/dag.cure`) — Sources, sinks, longest/shortest path, generations, ancestors, descendants, path count.
- `Yog.Operation` (`lib/operation.cure`) — Union, intersection, difference, symmetric difference, complement, disjoint union, Cartesian product, degree-sequence fingerprint, exact VF2 isomorphism.
- `Yog.Transform` (`lib/transform.cure`) — Ego graph, transitive closure/reduction, contraction, quotient graph.
- `Yog.Property` (`lib/property.cure`) — Bipartite, Eulerian circuit/path, Bron-Kerbosch cliques, tree/forest/connected/complete, planarity necessary checks, greedy/Welsh-Powell/DSATUR coloring, 1-WL color refinement.
- `Yog.Health` (`lib/health.cure`) — Eccentricity, diameter, radius, average path length, global efficiency, assortativity.
- `Yog.Approximate` (`lib/approximate.cure`) — HyperLogLog cardinality sketch and HyperANF k-hop neighborhood size estimation.

### Generators, Layouts, Rendering & I/O
- `Yog.Generator` (`lib/generator.cure`) — Complete, cycle, path, star, wheel, complete bipartite, binary tree, Petersen, empty, 2D grid.
- `Yog.Generator.Random` (`lib/random_generator.cure`) — Deterministic seeded Erdos-Renyi G(n,p) & G(n,m), Barabasi-Albert, Watts-Strogatz, SBM, randomized DFS maze.
- `Yog.Layout` (`lib/layout.cure`) — Circular, grid, random, shell, multipartite, Fruchterman-Reingold spring, Tutte barycentric.
- `Yog.Render` (`lib/render.cure`) — Graphviz DOT, Mermaid, ASCII, SVG.
- `Yog.IO` (`lib/io.cure`) — TGF, adjacency list, adjacency matrix (read + write).
- `Yog.IO.Formats` (`lib/io_formats.cure`) — Pajek, GDF, Matrix Market, LEDA, GraphML, Graph6 (read + write); JSON, GEXF (write).

## Design Notes
- See `NOTES.md` for Cure-specific patterns (such as the `let`-substitution rule and `@total true` structural-descent boundary).
- See `SPIKE.md` and `PHASE1.md` for the verification and proof-boundary reports.
