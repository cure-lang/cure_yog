# Parity Matrix: `yog_ex` → `yog-cure`

Status of the Cure port against [`code-shoily/yog_ex`](https://github.com/code-shoily/yog_ex).

| `yog_ex` Subsystem | `yog-cure` Module(s) | Parity | Notes |
|---|---|---|---|
| `Yog` | `lib/yog.cure` | ✅ | Top-level facade (`main = "Yog"`). |
| `Yog.Graph` / `Yog.Model` | `lib/graph.cure` | ✅ | Dual-map representation, O(1) transpose, mutation, map/filter/subgraph. Monomorphic `Int` ids/data/weights; `edge_count`/`edges` count each stored direction. |
| `Yog.PairingHeap` | `lib/pairing_heap.cure` | ✅ | Complete pairing heap (`push`, `peek`, `pop`, `merge`, `from_list`, `to_sorted_list`, `size`). |
| `Yog.DisjointSet` | `lib/disjoint_set.cure` | ✅ | Path compression + union by rank (`new_ds`, `make_set`, `from_elements`, `find`, `union_sets`, `same_set`, `count_sets`, `to_sets`). |
| `Yog.Traversal` | `lib/traversal.cure` | ✅ | BFS, DFS, Kahn topological sort, reachability, acyclicity, implicit state-space BFS/DFS. |
| `Yog.Pathfinding` | `lib/dijkstra.cure`, `lib/pathfinding.cure` | ✅ | Dijkstra, Bellman-Ford, Floyd-Warshall, Johnson, A*, unweighted BFS, widest path, bidirectional, Yen k-shortest, path reconstruction, LCA, Chinese Postman. |
| `Yog.MST` | `lib/mst.cure` | ✅ | Kruskal, Prim, Boruvka, Chu-Liu/Edmonds directed arborescence, Wilson uniform random spanning tree. |
| `Yog.Flow` | `lib/flow.cure` | ✅ | Edmonds-Karp, Dinic, Push-Relabel, s-t Min-Cut, Stoer-Wagner global min-cut, edge-disjoint paths, Successive Shortest Path Min-Cost Max-Flow. (Network Simplex omitted.) |
| `Yog.Matching` | `lib/matching.cure` | ✅ | Kuhn bipartite maximum matching, perfect matching check, greedy maximal matching. |
| `Yog.Connectivity` | `lib/tarjan.cure`, `lib/connectivity.cure` | ✅ | Connected components, Tarjan SCC, Kosaraju SCC, bridges, articulation points, k-core. |
| `Yog.Centrality` | `lib/centrality.cure` | ✅ | Degree, closeness, betweenness, Brandes O(V*E) betweenness, PageRank, HITS, eigenvector (shifted power iteration), Katz. Scores scaled to `Int`. |
| `Yog.Community` | `lib/community.cure` | ✅ | Modularity, Label Propagation, Louvain, Leiden, Girvan-Newman, Local Community, Clique Percolation (CPM), Fluid Communities, Walktrap. (Infomap omitted.) |
| `Yog.DAG` | `lib/dag.cure`, `lib/dag_model.cure` | ✅ | Enforced-acyclic `Dag` wrapper + longest/shortest path, generations, ancestors/descendants, path count, sources/sinks. |
| `Yog.Operation` | `lib/operation.cure` | ✅ | Union, intersection, difference, symmetric difference, complement, disjoint union, Cartesian product, degree-sequence fingerprint, exact VF2 isomorphism. |
| `Yog.Transform` | `lib/transform.cure` | ✅ | Ego graph, transitive closure/reduction, contraction, quotient graph. |
| `Yog.Property` | `lib/property.cure` | ✅ | Bipartite, Eulerian circuit/path, Bron-Kerbosch cliques, tree/forest/connected/complete, planarity necessary conditions, greedy/Welsh-Powell/DSATUR coloring, 1-WL color refinement, min-degree tree decomposition & treewidth. (Exact Boyer-Myrvold planarity omitted.) |
| `Yog.Health` | `lib/health.cure` | ✅ | Eccentricity, diameter, radius, average path length, global efficiency, assortativity (unweighted). |
| `Yog.Generator` | `lib/generator.cure`, `lib/random_generator.cure` | ✅ | 11 classic shapes + deterministic seeded Erdos-Renyi G(n,p) & G(n,m), Barabasi-Albert, Watts-Strogatz, SBM, randomized DFS maze. |
| `Yog.Layout` | `lib/layout.cure` | ✅ | Circular, grid, random, shell, multipartite, Fruchterman-Reingold spring, Tutte barycentric. (GraphViz import omitted.) |
| `Yog.Render` | `lib/render.cure` | ✅ | Graphviz DOT, Mermaid, ASCII, SVG. |
| `Yog.IO` | `lib/io.cure`, `lib/io_formats.cure` | ✅ | Read + write round-trip for all 12 formats: TGF, adjacency list, adjacency matrix, Pajek, GDF, Matrix Market, LEDA, GraphML, GEXF, JSON, Graph6, Sparse6. |
| `Yog.Builder` | `lib/builder.cure` | ✅ | String-to-Int `LabeledBuilder` + toroidal 2D grid builder. |
| `Yog.Multi` | `lib/multi.cure` | ✅ | Directed/undirected multigraph with parallel edge IDs and `multi_to_simple`. |
| `Yog.Approximate` | `lib/approximate.cure` | ✅ | 16-register HyperLogLog sketch + HyperANF k-hop neighborhood size estimator. |
| `Yog.Functional` | `lib/functional.cure` | ✅ | FGL inductive `Context`, `match_node`, `match_any`, `embed`, `ufold`, `grev`. |

## Intentional Cure Adaptations
- **Monomorphic `Int` graphs**: Keeps `Std.Map` keys/values concrete without implicit-argument inference friction; string labels are bridged via `Yog.Builder.LabeledBuilder`.
- **Integer-scaled metrics & coordinates**: Continuous scores (`Centrality`, `Health`, `Community.modularity`, `Layout`) use fixed-point integers (`* 1000` or `* 1_000_000`) rather than `Map(Int, Float)`.
- **Flat `lib/*.cure` layout**: Ensures `cure audit trust <Module>` resolves all sibling imports without `--path`.
- **Verification**: `@total true` certifies all structural functions; `proofs/yog_proofs.cure` verifies under `cure verify --strict`.
