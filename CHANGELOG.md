# Changelog

All notable changes to `yog_cure` are documented in this file.

## [0.1.0] - 2026-12-19

### Added
- **Core & Data Structures**: `Yog` facade, `Yog.Graph` (dual-map O(1) transpose), `Yog.PairingHeap`, `Yog.DisjointSet`, `Yog.Multi`, `Yog.DAG.Model`, `Yog.Builder` (`LabeledBuilder`, `toroidal_grid`), `Yog.Functional` (FGL inductive `Context`, `match_node`, `match_any`, `embed`, `ufold`, `grev`).
- **Traversal & Pathfinding**: `Yog.Traversal` (BFS, DFS, Kahn topological sort, reachability, acyclicity, implicit BFS/DFS), `Yog.Pathfinding.Dijkstra`, `Yog.Pathfinding` (Bellman-Ford, Floyd-Warshall, Johnson, A*, unweighted BFS, widest path, bidirectional, Yen k-shortest, path reconstruction, LCA, Chinese Postman).
- **Spanning Trees, Flow & Matching**: `Yog.MST` (Kruskal, Prim, Boruvka, Chu-Liu/Edmonds directed arborescence, Wilson uniform random spanning tree), `Yog.Flow` (Edmonds-Karp, Dinic, Push-Relabel, s-t Min-Cut, Stoer-Wagner global min-cut, edge-disjoint paths, Successive Shortest Path Min-Cost Max-Flow), `Yog.Matching` (Kuhn bipartite matching, perfect matching, greedy matching).
- **Connectivity, Centrality & Community**: `Yog.Connectivity.Tarjan`, `Yog.Connectivity` (components, Kosaraju, bridges, articulation points, k-core), `Yog.Centrality` (degree, closeness, betweenness, Brandes O(V*E) betweenness, PageRank, HITS, eigenvector, Katz), `Yog.Community` (modularity, Label Propagation, Louvain, Leiden, Girvan-Newman, Local Community, Clique Percolation, Fluid Communities, Walktrap).
- **Structure, Operations, Properties & Approximate Analytics**: `Yog.DAG`, `Yog.Operation` (set ops, complement, disjoint union, Cartesian product, degree-sequence fingerprint, exact VF2 isomorphism), `Yog.Transform` (ego graph, transitive closure/reduction, contraction, quotient), `Yog.Property` (bipartite, Eulerian, Bron-Kerbosch cliques, tree/forest/connected/complete, planarity necessary conditions, greedy/Welsh-Powell/DSATUR coloring, 1-WL color refinement, min-degree tree decomposition & treewidth), `Yog.Health`, `Yog.Approximate` (HyperLogLog & HyperANF).
- **Generators, Layouts, Rendering & I/O**: `Yog.Generator` (11 classic shapes), `Yog.Generator.Random` (seeded ER G(n,p) & G(n,m), Barabasi-Albert, Watts-Strogatz, SBM, randomized DFS maze), `Yog.Layout` (circular, grid, random, shell, multipartite, Fruchterman-Reingold spring, Tutte barycentric), `Yog.Render` (DOT, Mermaid, ASCII, SVG), `Yog.IO` & `Yog.IO.Formats` (12 read+write formats: TGF, adjacency list, adjacency matrix, Pajek, GDF, Matrix Market, LEDA, GraphML, GEXF, JSON, Graph6, Sparse6).
- **Verification, Tests & Docs**: 31 test suites, cross-algorithm invariant suite, runnable doctests, `PARITY.md`, `NOTES.md`, `README.md`, and `proofs/yog_proofs.cure`.
