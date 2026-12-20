defmodule YogCure do
  @moduledoc """
  Elixir facade over `yog_cure`, a [Cure](https://github.com/cure-lang/cure-lang)
  port of the [`yog_ex`](https://github.com/code-shoily/yog_ex) graph algorithm
  library.

  `YogCure` exposes ergonomic Elixir wrappers for core graph construction,
  traversal, shortest paths, spanning trees, network flow, connectivity,
  centrality, classic generators, rendering, and I/O—translating Cure's
  `Option`, `Result`, `String`, and record values into idiomatic Elixir terms.

  ## Runtime requirement

  Before calling any function in this module, ensure the Cure standard library
  BEAM modules have been loaded into the VM (typically once in your
  `Application.start/2` and `test/test_helper.exs`):

      MixCure.ensure_stdlib!()

  ## Quick start

      g =
        YogCure.directed()
        |> YogCure.add_node(0, 0)
        |> YogCure.add_node(1, 1)
        |> YogCure.add_node(2, 2)
        |> YogCure.add_edge(0, 1, 4)
        |> YogCure.add_edge(1, 2, 3)
        |> YogCure.add_edge(0, 2, 10)

      {:ok, 7} = YogCure.distance(g, 0, 2)
      [0, 1, 2] = YogCure.shortest_path(g, 0, 2)

  ## Calling other Cure modules directly

  All 30 Cure modules are compiled to BEAM modules under the `:"Cure.Yog.*"`
  namespace (for example `:"Cure.Yog.Community"`, `:"Cure.Yog.DAG"`,
  `:"Cure.Yog.Matching"`, `:"Cure.Yog.Operation"`, `:"Cure.Yog.Property"`,
  `:"Cure.Yog.Health"`, `:"Cure.Yog.Layout"`, `:"Cure.Yog.Approximate"`,
  `:"Cure.Yog.Generator.Random"`, `:"Cure.Yog.IO.Formats"`).

  When calling Cure modules directly, note Cure's BEAM runtime conventions:

  - `Option(t)` is `{:some, value}` or `:none`
  - `Result(ok, err)` is `{:ok, value}` or `{:error, reason}`
  - `String` is `{:String, charlist}`
  """

  @graph :"Cure.Yog.Graph"
  @traversal :"Cure.Yog.Traversal"
  @dijkstra :"Cure.Yog.Pathfinding.Dijkstra"
  @pathfinding :"Cure.Yog.Pathfinding"
  @mst :"Cure.Yog.MST"
  @flow :"Cure.Yog.Flow"
  @connectivity :"Cure.Yog.Connectivity"
  @tarjan :"Cure.Yog.Connectivity.Tarjan"
  @centrality :"Cure.Yog.Centrality"
  @generator :"Cure.Yog.Generator"
  @render :"Cure.Yog.Render"
  @io :"Cure.Yog.IO"
  @io_formats :"Cure.Yog.IO.Formats"

  @typedoc "Opaque Cure `Yog.Graph.Graph` record."
  @type graph :: tuple()

  @typedoc "Integer node identifier."
  @type node_id :: integer()

  @typedoc "Integer edge weight."
  @type weight :: integer()

  @typedoc "Directed or undirected edge tuple `{from, to, weight}`."
  @type edge :: {node_id(), node_id(), weight()}

  @typedoc "Result of a minimum spanning tree / forest computation."
  @type mst_result :: %{edges: [edge()], total_weight: integer()}

  @typedoc "Result of a maximum s-t flow computation."
  @type flow_result :: %{
          max_flow: integer(),
          residual: %{optional(node_id()) => %{optional(node_id()) => integer()}}
        }

  @typedoc "Result of a minimum cut computation."
  @type min_cut_result :: %{
          cut_weight: integer(),
          source_side: [node_id()],
          sink_side: [node_id()]
        }

  # ---------------------------------------------------------------------------
  # Graph construction & inspection
  # ---------------------------------------------------------------------------

  @doc "Creates a new empty directed graph."
  @spec directed() :: graph()
  def directed, do: @graph.directed()

  @doc "Creates a new empty undirected graph."
  @spec undirected() :: graph()
  def undirected, do: @graph.undirected()

  @doc "Adds or updates node `id` with integer `data` (defaults to `id`)."
  @spec add_node(graph(), node_id(), integer()) :: graph()
  def add_node(graph, id, data) when is_integer(id) and is_integer(data) do
    @graph.add_node(graph, id, data)
  end

  @doc "Adds or updates node `id` using `id` as its node data."
  @spec add_node(graph(), node_id()) :: graph()
  def add_node(graph, id) when is_integer(id) do
    @graph.add_node(graph, id, id)
  end

  @doc "Adds an edge from `from` to `to` with integer weight `weight` (defaults to `1`)."
  @spec add_edge(graph(), node_id(), node_id(), weight()) :: graph()
  def add_edge(graph, from, to, weight \\ 1)
      when is_integer(from) and is_integer(to) and is_integer(weight) do
    @graph.add_edge(graph, from, to, weight)
  end

  @doc "Removes node `id` and all incident edges."
  @spec remove_node(graph(), node_id()) :: graph()
  def remove_node(graph, id) when is_integer(id), do: @graph.remove_node(graph, id)

  @doc "Removes the edge between `from` and `to`."
  @spec remove_edge(graph(), node_id(), node_id()) :: graph()
  def remove_edge(graph, from, to) when is_integer(from) and is_integer(to) do
    @graph.remove_edge(graph, from, to)
  end

  @doc "Returns `true` if `graph` contains node `id`."
  @spec has_node?(graph(), node_id()) :: boolean()
  def has_node?(graph, id) when is_integer(id), do: @graph.has_node(graph, id)

  @doc "Returns the number of nodes in `graph`."
  @spec node_count(graph()) :: non_neg_integer()
  def node_count(graph), do: @graph.node_count(graph)

  @doc "Returns the number of stored edges in `graph`."
  @spec edge_count(graph()) :: non_neg_integer()
  def edge_count(graph), do: @graph.edge_count(graph)

  @doc "Returns the list of all node ids in `graph`."
  @spec node_ids(graph()) :: [node_id()]
  def node_ids(graph), do: @graph.node_ids(graph)

  @doc "Returns all edges in `graph` as `{from, to, weight}` tuples."
  @spec edges(graph()) :: [edge()]
  def edges(graph), do: @graph.edges(graph)

  @doc "Returns the outgoing adjacency map `%{neighbor => weight}` for node `id`."
  @spec neighbors(graph(), node_id()) :: %{optional(node_id()) => weight()}
  def neighbors(graph, id) when is_integer(id), do: @graph.neighbors(graph, id)

  @doc "Returns the incoming adjacency map `%{predecessor => weight}` for node `id`."
  @spec predecessors(graph(), node_id()) :: %{optional(node_id()) => weight()}
  def predecessors(graph, id) when is_integer(id), do: @graph.predecessors(graph, id)

  @doc "Fetches the weight of the edge from `from` to `to`."
  @spec edge_weight(graph(), node_id(), node_id()) :: {:ok, weight()} | :error
  def edge_weight(graph, from, to) when is_integer(from) and is_integer(to) do
    unwrap_option(@graph.edge_weight(graph, from, to))
  end

  @doc "Reverses all edges in `graph` in O(1) time."
  @spec transpose(graph()) :: graph()
  def transpose(graph), do: @graph.transpose(graph)

  @doc "Returns the induced subgraph containing only nodes in `ids`."
  @spec subgraph(graph(), [node_id()]) :: graph()
  def subgraph(graph, ids) when is_list(ids), do: @graph.subgraph(graph, ids)

  @doc "Applies `fun` to every node's data."
  @spec map_nodes(graph(), (integer() -> integer())) :: graph()
  def map_nodes(graph, fun) when is_function(fun, 1), do: @graph.map_nodes(graph, fun)

  @doc "Applies `fun` to every edge's weight."
  @spec map_edges(graph(), (weight() -> weight())) :: graph()
  def map_edges(graph, fun) when is_function(fun, 1), do: @graph.map_edges(graph, fun)

  @doc "Keeps only nodes satisfying `pred`."
  @spec filter_nodes(graph(), (node_id() -> boolean())) :: graph()
  def filter_nodes(graph, pred) when is_function(pred, 1), do: @graph.filter_nodes(graph, pred)

  # ---------------------------------------------------------------------------
  # Traversal
  # ---------------------------------------------------------------------------

  @doc "Breadth-first traversal starting from `source`."
  @spec bfs(graph(), node_id()) :: [node_id()]
  def bfs(graph, source) when is_integer(source), do: @traversal.bfs(graph, source)

  @doc "Depth-first traversal starting from `source`."
  @spec dfs(graph(), node_id()) :: [node_id()]
  def dfs(graph, source) when is_integer(source), do: @traversal.dfs(graph, source)

  @doc "Returns `{:ok, order}` for a DAG using Kahn's algorithm, or `:error` if cyclic."
  @spec topological_sort(graph()) :: {:ok, [node_id()]} | :error
  def topological_sort(graph), do: unwrap_option(@traversal.topological_sort(graph))

  @doc "Returns `true` if `target` is reachable from `source`."
  @spec reachable?(graph(), node_id(), node_id()) :: boolean()
  def reachable?(graph, source, target) when is_integer(source) and is_integer(target) do
    @traversal.reachable(graph, source, target)
  end

  @doc "Returns `true` if `graph` is acyclic."
  @spec acyclic?(graph()) :: boolean()
  def acyclic?(graph), do: @traversal.acyclic(graph)

  # ---------------------------------------------------------------------------
  # Pathfinding
  # ---------------------------------------------------------------------------

  @doc "Computes single-source shortest path distances from `source` via Dijkstra's algorithm."
  @spec dijkstra(graph(), node_id()) :: %{optional(node_id()) => integer()}
  def dijkstra(graph, source) when is_integer(source) do
    @dijkstra.shortest_paths(graph, source)
  end

  @doc "Computes the shortest distance from `source` to `target` via Dijkstra's algorithm."
  @spec distance(graph(), node_id(), node_id()) :: {:ok, integer()} | :error
  def distance(graph, source, target) when is_integer(source) and is_integer(target) do
    unwrap_option(@dijkstra.distance(graph, source, target))
  end

  @doc "Returns the node sequence of a shortest path from `source` to `target` (empty if unreachable)."
  @spec shortest_path(graph(), node_id(), node_id()) :: [node_id()]
  def shortest_path(graph, source, target) when is_integer(source) and is_integer(target) do
    @pathfinding.shortest_path_nodes(graph, source, target)
  end

  @doc "Single-source shortest paths supporting negative weights; returns `:error` on negative cycles."
  @spec bellman_ford(graph(), node_id()) :: {:ok, %{optional(node_id()) => integer()}} | :error
  def bellman_ford(graph, source) when is_integer(source) do
    unwrap_option(@pathfinding.bellman_ford(graph, source))
  end

  @doc "All-pairs shortest path distance matrix via Floyd-Warshall."
  @spec floyd_warshall(graph()) :: %{
          optional(node_id()) => %{optional(node_id()) => integer()}
        }
  def floyd_warshall(graph), do: @pathfinding.floyd_warshall(graph)

  @doc "Unweighted hop distances from `source` via BFS."
  @spec unweighted_distances(graph(), node_id()) :: %{optional(node_id()) => non_neg_integer()}
  def unweighted_distances(graph, source) when is_integer(source) do
    @pathfinding.unweighted_distances(graph, source)
  end

  # ---------------------------------------------------------------------------
  # Minimum spanning trees, flow & connectivity
  # ---------------------------------------------------------------------------

  @doc "Computes a minimum spanning tree / forest via Kruskal's algorithm."
  @spec kruskal(graph()) :: mst_result()
  def kruskal(graph), do: unwrap_mst(@mst.kruskal(graph))

  @doc "Computes a minimum spanning tree / forest via Prim's algorithm."
  @spec prim(graph()) :: mst_result()
  def prim(graph), do: unwrap_mst(@mst.prim(graph))

  @doc "Computes a minimum spanning tree / forest via Boruvka's algorithm."
  @spec boruvka(graph()) :: mst_result()
  def boruvka(graph), do: unwrap_mst(@mst.boruvka(graph))

  @doc "Computes maximum s-t flow via Edmonds-Karp."
  @spec max_flow(graph(), node_id(), node_id()) :: flow_result()
  def max_flow(graph, source, sink) when is_integer(source) and is_integer(sink) do
    unwrap_flow(@flow.edmonds_karp(graph, source, sink))
  end

  @doc "Computes maximum s-t flow via Dinic's algorithm."
  @spec dinic(graph(), node_id(), node_id()) :: flow_result()
  def dinic(graph, source, sink) when is_integer(source) and is_integer(sink) do
    unwrap_flow(@flow.dinic(graph, source, sink))
  end

  @doc "Computes the minimum s-t cut."
  @spec min_cut(graph(), node_id(), node_id()) :: min_cut_result()
  def min_cut(graph, source, sink) when is_integer(source) and is_integer(sink) do
    unwrap_min_cut(@flow.min_cut(graph, source, sink))
  end

  @doc "Computes the global minimum cut on an undirected weighted graph via Stoer-Wagner."
  @spec stoer_wagner(graph()) :: min_cut_result()
  def stoer_wagner(graph), do: unwrap_min_cut(@flow.stoer_wagner(graph))

  @doc "Returns the connected components of `graph`."
  @spec connected_components(graph()) :: [[node_id()]]
  def connected_components(graph), do: @connectivity.connected_components(graph)

  @doc "Returns the strongly connected components of `graph` via Tarjan's algorithm."
  @spec scc(graph()) :: [[node_id()]]
  def scc(graph), do: @tarjan.scc(graph)

  @doc "Returns the bridge edges of `graph`."
  @spec bridges(graph()) :: [{node_id(), node_id()}]
  def bridges(graph), do: @connectivity.bridges(graph)

  @doc "Returns the articulation points (cut vertices) of `graph`."
  @spec articulation_points(graph()) :: [node_id()]
  def articulation_points(graph), do: @connectivity.articulation_points(graph)

  @doc "Returns the nodes belonging to the `k`-core of `graph`."
  @spec k_core(graph(), non_neg_integer()) :: [node_id()]
  def k_core(graph, k) when is_integer(k), do: @connectivity.k_core(graph, k)

  # ---------------------------------------------------------------------------
  # Centrality
  # ---------------------------------------------------------------------------

  @doc "Computes degree centrality for every node."
  @spec degree_centrality(graph()) :: %{optional(node_id()) => integer()}
  def degree_centrality(graph), do: @centrality.degree_centrality(graph)

  @doc "Computes PageRank scores (scaled integer milliscores) for every node."
  @spec pagerank(graph()) :: %{optional(node_id()) => integer()}
  def pagerank(graph), do: @centrality.pagerank(graph)

  @doc "Computes betweenness centrality via Brandes' O(V*E) algorithm."
  @spec betweenness(graph()) :: %{optional(node_id()) => integer()}
  def betweenness(graph), do: @centrality.brandes_betweenness(graph)

  # ---------------------------------------------------------------------------
  # Classic graph generators
  # ---------------------------------------------------------------------------

  @doc "Generates the complete undirected graph `K_n`."
  @spec complete(non_neg_integer()) :: graph()
  def complete(n) when is_integer(n) and n >= 0, do: @generator.complete(n)

  @doc "Generates the cycle graph `C_n`."
  @spec cycle(non_neg_integer()) :: graph()
  def cycle(n) when is_integer(n) and n >= 0, do: @generator.cycle(n)

  @doc "Generates the path graph `P_n`."
  @spec path(non_neg_integer()) :: graph()
  def path(n) when is_integer(n) and n >= 0, do: @generator.path(n)

  @doc "Generates the star graph `S_n`."
  @spec star(non_neg_integer()) :: graph()
  def star(n) when is_integer(n) and n >= 0, do: @generator.star(n)

  @doc "Generates an `rows x cols` 2D grid graph."
  @spec grid_2d(non_neg_integer(), non_neg_integer()) :: graph()
  def grid_2d(rows, cols) when is_integer(rows) and is_integer(cols) do
    @generator.grid_2d(rows, cols)
  end

  @doc "Generates the 10-node, 15-edge Petersen graph."
  @spec petersen() :: graph()
  def petersen, do: @generator.petersen()

  # ---------------------------------------------------------------------------
  # Rendering & I/O
  # ---------------------------------------------------------------------------

  @doc "Renders `graph` as a Graphviz DOT string."
  @spec to_dot(graph()) :: String.t()
  def to_dot(graph), do: from_cure_string(@render.to_dot(graph))

  @doc "Renders `graph` as a Mermaid diagram string."
  @spec to_mermaid(graph()) :: String.t()
  def to_mermaid(graph), do: from_cure_string(@render.to_mermaid(graph))

  @doc "Renders `graph` as a plain-text ASCII representation."
  @spec to_ascii(graph()) :: String.t()
  def to_ascii(graph), do: from_cure_string(@render.to_ascii(graph))

  @doc "Serializes `graph` in Trivial Graph Format (TGF)."
  @spec to_tgf(graph()) :: String.t()
  def to_tgf(graph), do: from_cure_string(@io.to_tgf(graph))

  @doc "Parses a graph from Trivial Graph Format (TGF)."
  @spec from_tgf(String.t()) :: {:ok, graph()} | {:error, String.t()}
  def from_tgf(text) when is_binary(text) do
    unwrap_result(@io.from_tgf(to_cure_string(text)))
  end

  @doc "Serializes `graph` as JSON."
  @spec to_json(graph()) :: String.t()
  def to_json(graph), do: from_cure_string(@io_formats.to_json(graph))

  @doc "Parses a graph from JSON."
  @spec from_json(String.t()) :: {:ok, graph()} | {:error, String.t()}
  def from_json(text) when is_binary(text) do
    unwrap_result(@io_formats.from_json(to_cure_string(text)))
  end

  @doc "Serializes `graph` as GraphML."
  @spec to_graphml(graph()) :: String.t()
  def to_graphml(graph), do: from_cure_string(@io_formats.to_graphml(graph))

  @doc "Parses a graph from GraphML."
  @spec from_graphml(String.t()) :: {:ok, graph()} | {:error, String.t()}
  def from_graphml(text) when is_binary(text) do
    unwrap_result(@io_formats.from_graphml(to_cure_string(text)))
  end

  # ---------------------------------------------------------------------------
  # Runtime conversion helpers
  # ---------------------------------------------------------------------------

  defp unwrap_option({:some, value}), do: {:ok, value}
  defp unwrap_option(:none), do: :error

  defp unwrap_result({:ok, value}), do: {:ok, value}
  defp unwrap_result({:error, {:String, chars}}), do: {:error, List.to_string(chars)}
  defp unwrap_result({:error, reason}), do: {:error, reason}

  defp unwrap_mst({:MstResult, edges, total_weight}) do
    %{edges: edges, total_weight: total_weight}
  end

  defp unwrap_flow({:FlowResult, max_flow, residual}) do
    %{max_flow: max_flow, residual: residual}
  end

  defp unwrap_min_cut({:MinCutResult, cut_weight, source_side, sink_side}) do
    %{cut_weight: cut_weight, source_side: source_side, sink_side: sink_side}
  end

  defp to_cure_string(binary), do: {:String, String.to_charlist(binary)}
  defp from_cure_string({:String, chars}), do: List.to_string(chars)
end
