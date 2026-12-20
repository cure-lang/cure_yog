defmodule YogCureTest do
  use ExUnit.Case, async: true

  test "directed graph construction, inspection, and transpose" do
    g =
      YogCure.directed()
      |> YogCure.add_node(0, 10)
      |> YogCure.add_node(1, 20)
      |> YogCure.add_node(2)
      |> YogCure.add_edge(0, 1, 5)
      |> YogCure.add_edge(1, 2, 3)

    assert YogCure.node_count(g) == 3
    assert YogCure.edge_count(g) == 2
    assert YogCure.has_node?(g, 1)
    refute YogCure.has_node?(g, 99)
    assert Enum.sort(YogCure.node_ids(g)) == [0, 1, 2]
    assert YogCure.neighbors(g, 0) == %{1 => 5}
    assert YogCure.predecessors(g, 1) == %{0 => 5}
    assert YogCure.edge_weight(g, 0, 1) == {:ok, 5}
    assert YogCure.edge_weight(g, 1, 0) == :error

    rev = YogCure.transpose(g)
    assert YogCure.edge_weight(rev, 1, 0) == {:ok, 5}
    assert YogCure.edge_weight(rev, 0, 1) == :error

    g2 = YogCure.remove_edge(g, 0, 1)
    assert YogCure.edge_weight(g2, 0, 1) == :error

    g3 = YogCure.remove_node(g, 2)
    assert YogCure.node_count(g3) == 2
  end

  test "traversal and topological sort" do
    dag =
      YogCure.directed()
      |> YogCure.add_node(0)
      |> YogCure.add_node(1)
      |> YogCure.add_node(2)
      |> YogCure.add_edge(0, 1)
      |> YogCure.add_edge(1, 2)

    assert YogCure.bfs(dag, 0) == [0, 1, 2]
    assert YogCure.dfs(dag, 0) == [0, 1, 2]
    assert YogCure.reachable?(dag, 0, 2)
    refute YogCure.reachable?(dag, 2, 0)
    assert YogCure.acyclic?(dag)
    assert YogCure.topological_sort(dag) == {:ok, [0, 1, 2]}

    cyclic = YogCure.add_edge(dag, 2, 0)
    refute YogCure.acyclic?(cyclic)
    assert YogCure.topological_sort(cyclic) == :error
  end

  test "shortest paths: Dijkstra, Bellman-Ford, Floyd-Warshall" do
    g =
      YogCure.directed()
      |> YogCure.add_node(0)
      |> YogCure.add_node(1)
      |> YogCure.add_node(2)
      |> YogCure.add_edge(0, 1, 4)
      |> YogCure.add_edge(1, 2, 3)
      |> YogCure.add_edge(0, 2, 10)

    assert YogCure.dijkstra(g, 0) == %{0 => 0, 1 => 4, 2 => 7}
    assert YogCure.distance(g, 0, 2) == {:ok, 7}
    assert YogCure.distance(g, 2, 0) == :error
    assert YogCure.shortest_path(g, 0, 2) == [0, 1, 2]
    assert YogCure.bellman_ford(g, 0) == {:ok, %{0 => 0, 1 => 4, 2 => 7}}
    assert YogCure.unweighted_distances(g, 0) == %{0 => 0, 1 => 1, 2 => 1}

    fw = YogCure.floyd_warshall(g)
    assert fw[0][2] == 7
  end

  test "MST, flow, min-cut, and connectivity" do
    undir =
      YogCure.undirected()
      |> YogCure.add_node(0)
      |> YogCure.add_node(1)
      |> YogCure.add_node(2)
      |> YogCure.add_edge(0, 1, 1)
      |> YogCure.add_edge(1, 2, 2)
      |> YogCure.add_edge(0, 2, 10)

    assert %{total_weight: 3, edges: edges} = YogCure.kruskal(undir)
    assert length(edges) == 2
    assert YogCure.prim(undir).total_weight == 3
    assert YogCure.boruvka(undir).total_weight == 3
    assert YogCure.stoer_wagner(undir).cut_weight == 3

    flow_g =
      YogCure.directed()
      |> YogCure.add_node(0)
      |> YogCure.add_node(1)
      |> YogCure.add_node(2)
      |> YogCure.add_node(3)
      |> YogCure.add_edge(0, 1, 10)
      |> YogCure.add_edge(0, 2, 5)
      |> YogCure.add_edge(1, 3, 7)
      |> YogCure.add_edge(2, 3, 8)

    assert YogCure.max_flow(flow_g, 0, 3).max_flow == 12
    assert YogCure.dinic(flow_g, 0, 3).max_flow == 12
    assert YogCure.min_cut(flow_g, 0, 3).cut_weight == 12

    assert length(YogCure.connected_components(undir)) == 1
    assert length(YogCure.scc(flow_g)) == 4
  end

  test "generators, centrality, rendering, and I/O roundtrips" do
    p = YogCure.petersen()
    assert YogCure.node_count(p) == 10
    assert YogCure.degree_centrality(p)[0] == 3
    assert map_size(YogCure.pagerank(p)) == 10

    g = YogCure.path(4)
    assert YogCure.node_count(g) == 4
    assert length(YogCure.bridges(g)) == 3
    assert Enum.sort(YogCure.articulation_points(g)) == [1, 2]

    assert YogCure.to_dot(g) =~ "graph G"
    assert YogCure.to_mermaid(g) =~ "flowchart TD"
    assert is_binary(YogCure.to_ascii(g))

    tgf = YogCure.to_tgf(g)
    assert {:ok, parsed_tgf} = YogCure.from_tgf(tgf)
    assert YogCure.node_count(parsed_tgf) == 4

    json = YogCure.to_json(g)
    assert {:ok, parsed_json} = YogCure.from_json(json)
    assert YogCure.node_count(parsed_json) == 4

    graphml = YogCure.to_graphml(g)
    assert {:ok, parsed_graphml} = YogCure.from_graphml(graphml)
    assert YogCure.node_count(parsed_graphml) == 4
  end
end
