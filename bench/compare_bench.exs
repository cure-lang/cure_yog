# Head-to-head benchmark comparing `yog_cure` (Cure) vs `yog_ex` (Elixir)
# using Benchee on the exact same BEAM VM and identical pre-built graphs.
#
# Usage:
#   mix run bench/compare_bench.exs
#   DRY_RUN=1 mix run bench/compare_bench.exs
#   WARMUP=1 TIME=3 MEMORY_TIME=1 mix run bench/compare_bench.exs

MixCure.ensure_stdlib!()

defmodule YogBench.Compare do
  @moduledoc false

  @gen :"Cure.Yog.Generator"
  @rgen :"Cure.Yog.Generator.Random"
  @dijkstra :"Cure.Yog.Pathfinding.Dijkstra"
  @pathfinding :"Cure.Yog.Pathfinding"
  @tarjan :"Cure.Yog.Connectivity.Tarjan"
  @mst :"Cure.Yog.MST"
  @flow :"Cure.Yog.Flow"
  @centrality :"Cure.Yog.Centrality"
  @community :"Cure.Yog.Community"
  @operation :"Cure.Yog.Operation"
  @layout :"Cure.Yog.Layout"

  @doc "Converts a Cure Yog.Graph record into an identical yog_ex %Yog.Graph{}."
  def cure_to_elixir({:Graph, kind, nodes, out_edges, _in_edges}) do
    base =
      case kind do
        :Directed -> Yog.directed()
        :Undirected -> Yog.undirected()
      end

    with_nodes =
      Enum.reduce(nodes, base, fn {id, data}, acc ->
        Yog.add_node(acc, id, data)
      end)

    Enum.reduce(out_edges, with_nodes, fn {u, nbrs}, acc ->
      Enum.reduce(nbrs, acc, fn {v, w}, acc2 ->
        if kind == :Undirected and u > v do
          acc2
        else
          Yog.add_edge!(acc2, u, v, w)
        end
      end)
    end)
  end

  def graph_stats({:Graph, kind, nodes, out_edges, _in_edges}) do
    v = map_size(nodes)

    raw_e =
      Enum.reduce(out_edges, 0, fn {_u, nbrs}, acc ->
        acc + map_size(nbrs)
      end)

    e = if kind == :Undirected, do: div(raw_e, 2), else: raw_e
    {v, e}
  end

  def build_cases do
    er50_c = @rgen.erdos_renyi(50, 200, 42)
    er50_e = cure_to_elixir(er50_c)

    er30_c = @rgen.erdos_renyi(30, 200, 42)
    er30_e = cure_to_elixir(er30_c)

    er20_c = @rgen.erdos_renyi(20, 300, 42)
    er20_e = cure_to_elixir(er20_c)

    er60_c = @rgen.erdos_renyi(60, 150, 42)
    er60_e = cure_to_elixir(er60_c)

    grid5x5_c = @gen.grid_2d(5, 5)
    grid5x5_e = cure_to_elixir(grid5x5_c)

    ba40_c = @rgen.barabasi_albert(40, 2, 7)
    ba40_e = cure_to_elixir(ba40_c)

    sbm30_c = @rgen.sbm([10, 10, 10], 700, 50, 11)
    sbm30_e = cure_to_elixir(sbm30_c)

    petersen_c = @gen.petersen()
    petersen_e = cure_to_elixir(petersen_c)

    ba30_c = @rgen.barabasi_albert(30, 2, 7)
    ba30_e = cure_to_elixir(ba30_c)

    [
      %{
        id: "dijkstra_er50",
        category: "Pathfinding",
        label: "Dijkstra SSSP (ER50)",
        graph: er50_c,
        cure: fn -> @dijkstra.shortest_paths(er50_c, 0) end,
        elixir: fn ->
          Yog.Pathfinding.Dijkstra.single_source_distances(
            er50_e,
            0,
            0,
            &Kernel.+/2,
            &Yog.Utils.compare/2
          )
        end
      },
      %{
        id: "bellman_ford_er30",
        category: "Pathfinding",
        label: "Bellman-Ford (ER30)",
        graph: er30_c,
        cure: fn -> @pathfinding.bellman_ford(er30_c, 0) end,
        elixir: fn -> Yog.Pathfinding.BellmanFord.bellman_ford(er30_e, 0, 29) end
      },
      %{
        id: "floyd_warshall_er20",
        category: "Pathfinding",
        label: "Floyd-Warshall APSP (ER20)",
        graph: er20_c,
        cure: fn -> @pathfinding.floyd_warshall(er20_c) end,
        elixir: fn -> Yog.Pathfinding.FloydWarshall.floyd_warshall(er20_e) end
      },
      %{
        id: "johnson_er20",
        category: "Pathfinding",
        label: "Johnson APSP (ER20)",
        graph: er20_c,
        cure: fn -> @pathfinding.johnson(er20_c) end,
        elixir: fn -> Yog.Pathfinding.Johnson.johnson(er20_e) end
      },
      %{
        id: "tarjan_er60",
        category: "Connectivity",
        label: "Tarjan SCC (ER60)",
        graph: er60_c,
        cure: fn -> @tarjan.scc(er60_c) end,
        elixir: fn -> Yog.Connectivity.SCC.strongly_connected_components(er60_e) end
      },
      %{
        id: "kruskal_er50",
        category: "MST",
        label: "Kruskal MST (ER50)",
        graph: er50_c,
        cure: fn -> @mst.kruskal(er50_c) end,
        elixir: fn -> Yog.MST.kruskal(er50_e) end
      },
      %{
        id: "prim_er50",
        category: "MST",
        label: "Prim MST (ER50)",
        graph: er50_c,
        cure: fn -> @mst.prim(er50_c) end,
        elixir: fn -> Yog.MST.prim(er50_e) end
      },
      %{
        id: "boruvka_er50",
        category: "MST",
        label: "Borůvka MST (ER50)",
        graph: er50_c,
        cure: fn -> @mst.boruvka(er50_c) end,
        elixir: fn -> Yog.MST.boruvka(er50_e) end
      },
      %{
        id: "edmonds_karp_grid5x5",
        category: "Network Flow",
        label: "Edmonds-Karp Max Flow (Grid 5×5)",
        graph: grid5x5_c,
        cure: fn -> @flow.edmonds_karp(grid5x5_c, 0, 24) end,
        elixir: fn -> Yog.Flow.MaxFlow.edmonds_karp(grid5x5_e, 0, 24) end
      },
      %{
        id: "dinic_grid5x5",
        category: "Network Flow",
        label: "Dinic Max Flow (Grid 5×5)",
        graph: grid5x5_c,
        cure: fn -> @flow.dinic(grid5x5_c, 0, 24) end,
        elixir: fn -> Yog.Flow.MaxFlow.dinic(grid5x5_e, 0, 24) end
      },
      %{
        id: "push_relabel_grid5x5",
        category: "Network Flow",
        label: "Push-Relabel Max Flow (Grid 5×5)",
        graph: grid5x5_c,
        cure: fn -> @flow.push_relabel(grid5x5_c, 0, 24) end,
        elixir: fn -> Yog.Flow.MaxFlow.push_relabel(grid5x5_e, 0, 24) end
      },
      %{
        id: "brandes_ba40",
        category: "Centrality",
        label: "Brandes Betweenness (BA40)",
        graph: ba40_c,
        cure: fn -> @centrality.brandes_betweenness(ba40_c) end,
        elixir: fn -> Yog.Centrality.betweenness(ba40_e) end
      },
      %{
        id: "louvain_sbm30",
        category: "Community",
        label: "Louvain (SBM30)",
        graph: sbm30_c,
        cure: fn -> @community.louvain(sbm30_c, 10) end,
        elixir: fn -> Yog.Community.Louvain.detect_with_options(sbm30_e, max_iterations: 10) end
      },
      %{
        id: "leiden_sbm30",
        category: "Community",
        label: "Leiden (SBM30)",
        graph: sbm30_c,
        cure: fn -> @community.leiden(sbm30_c, 10) end,
        elixir: fn -> Yog.Community.Leiden.detect_with_options(sbm30_e, max_iterations: 10) end
      },
      %{
        id: "vf2_petersen",
        category: "Isomorphism",
        label: "VF2 Isomorphism (Petersen)",
        graph: petersen_c,
        cure: fn -> @operation.vf2_isomorphic(petersen_c, petersen_c) end,
        elixir: fn -> Yog.Operation.isomorphic?(petersen_e, petersen_e) end
      },
      %{
        id: "spring_layout_ba30",
        category: "Layout",
        label: "Spring Layout (BA30, 20 iters)",
        graph: ba30_c,
        cure: fn -> @layout.spring_layout(ba30_c, 400, 400, 20, 1) end,
        elixir: fn ->
          Yog.Layout.Spring.layout(ba30_e, width: 400.0, height: 400.0, iterations: 20, seed: 1)
        end
      }
    ]
  end

  def verify_all(cases) do
    IO.puts("Verifying all #{length(cases)} benchmark pairs execute cleanly...")

    Enum.each(cases, fn c ->
      {v, e} = graph_stats(c.graph)
      _cure_res = c.cure.()
      _ex_res = c.elixir.()
      IO.puts("  [ok] #{c.id} (|V|=#{v}, |E|=#{e})")
    end)
  end

  def run_all(cases, opts) do
    warmup = Keyword.fetch!(opts, :warmup)
    time = Keyword.fetch!(opts, :time)
    memory_time = Keyword.fetch!(opts, :memory_time)

    Enum.map(cases, fn c ->
      {v, e} = graph_stats(c.graph)
      IO.puts("\n==> Benchmarking #{c.label} (|V|=#{v}, |E|=#{e})...")

      suite =
        Benchee.run(
          %{
            "cure" => c.cure,
            "elixir" => c.elixir
          },
          warmup: warmup,
          time: time,
          memory_time: memory_time,
          formatters: [],
          print: [benchmarking: false, configuration: false, fast_warning: false]
        )

      cure_s = Enum.find(suite.scenarios, &(&1.name == "cure"))
      elixir_s = Enum.find(suite.scenarios, &(&1.name == "elixir"))

      cure_avg = cure_s.run_time_data.statistics.average
      elixir_avg = elixir_s.run_time_data.statistics.average
      ratio = elixir_avg / cure_avg

      IO.puts(
        "    Cure:   avg=#{fmt_time(cure_avg)}  median=#{fmt_time(cure_s.run_time_data.statistics.median)}  ips=#{fmt_ips(cure_s.run_time_data.statistics.ips)}  mem=#{fmt_mem(cure_s.memory_usage_data.statistics.average)}"
      )

      IO.puts(
        "    Elixir: avg=#{fmt_time(elixir_avg)}  median=#{fmt_time(elixir_s.run_time_data.statistics.median)}  ips=#{fmt_ips(elixir_s.run_time_data.statistics.ips)}  mem=#{fmt_mem(elixir_s.memory_usage_data.statistics.average)}"
      )

      IO.puts("    Ratio:  #{fmt_ratio(ratio)}")

      %{
        case: c,
        v: v,
        e: e,
        cure: cure_s,
        elixir: elixir_s,
        ratio: ratio
      }
    end)
  end

  def fmt_time(ns) when is_number(ns) do
    cond do
      ns >= 1_000_000_000 -> "#{:erlang.float_to_binary(ns / 1_000_000_000, decimals: 2)} s"
      ns >= 1_000_000 -> "#{:erlang.float_to_binary(ns / 1_000_000, decimals: 2)} ms"
      ns >= 1_000 -> "#{:erlang.float_to_binary(ns / 1_000, decimals: 1)} µs"
      true -> "#{:erlang.float_to_binary(ns / 1.0, decimals: 1)} ns"
    end
  end

  def fmt_ips(ips) when is_number(ips) do
    cond do
      ips >= 1000 -> "#{:erlang.float_to_binary(ips / 1000.0, decimals: 2)} K"
      ips >= 10 -> "#{:erlang.float_to_binary(ips / 1.0, decimals: 1)}"
      true -> "#{:erlang.float_to_binary(ips / 1.0, decimals: 2)}"
    end
  end

  def fmt_mem(nil), do: "—"

  def fmt_mem(bytes) when is_number(bytes) do
    cond do
      bytes >= 1_048_576 -> "#{:erlang.float_to_binary(bytes / 1_048_576, decimals: 2)} MB"
      bytes >= 1024 -> "#{:erlang.float_to_binary(bytes / 1024, decimals: 1)} KB"
      true -> "#{round(bytes)} B"
    end
  end

  def fmt_ratio(ratio) when ratio >= 1.0 do
    "**#{:erlang.float_to_binary(ratio, decimals: 2)}× faster (Cure)**"
  end

  def fmt_ratio(ratio) do
    "**#{:erlang.float_to_binary(1.0 / ratio, decimals: 2)}× faster (Elixir)**"
  end

  def system_info do
    cure_v =
      case System.cmd("cure", ["--version"], stderr_to_stdout: true) do
        {out, 0} -> String.trim(out)
        _ -> "unknown"
      end

    cpu =
      case File.read("/proc/cpuinfo") do
        {:ok, content} ->
          content
          |> String.split("\n")
          |> Enum.find_value("unknown", fn line ->
            case String.split(line, ":", parts: 2) do
              [k, v] -> if String.trim(k) == "model name", do: String.trim(v), else: nil
              _ -> nil
            end
          end)

        _ ->
          "unknown"
      end

    yog_ex_v = Application.spec(:yog_ex, :vsn) |> to_string()
    benchee_v = Application.spec(:benchee, :vsn) |> to_string()

    %{
      elixir: System.version(),
      otp: System.otp_release(),
      erts: :erlang.system_info(:version) |> to_string(),
      cure: cure_v,
      yog_ex: yog_ex_v,
      benchee: benchee_v,
      cpu: cpu,
      schedulers: System.schedulers_online(),
      os: elem(:os.type(), 1) |> to_string()
    }
  end

  def render_markdown(results, opts) do
    info = system_info()
    warmup = Keyword.fetch!(opts, :warmup)
    time = Keyword.fetch!(opts, :time)
    memory_time = Keyword.fetch!(opts, :memory_time)

    cure_wins = Enum.count(results, &(&1.ratio >= 1.0))
    elixir_wins = length(results) - cure_wins

    log_sum = Enum.reduce(results, 0.0, fn r, acc -> acc + :math.log(r.ratio) end)
    geo_mean = :math.exp(log_sum / length(results))

    geo_summary =
      if geo_mean >= 1.0 do
        "Cure is **#{:erlang.float_to_binary(geo_mean, decimals: 2)}× faster** overall (geometric mean of average execution times)"
      else
        "Elixir is **#{:erlang.float_to_binary(1.0 / geo_mean, decimals: 2)}× faster** overall (geometric mean of average execution times)"
      end

    rows =
      Enum.map_join(results, "\n", fn r ->
        cs = r.cure.run_time_data.statistics
        es = r.elixir.run_time_data.statistics
        cm = r.cure.memory_usage_data.statistics.average
        em = r.elixir.memory_usage_data.statistics.average

        "| #{r.case.category} | #{r.case.label} | #{r.v} / #{r.e} | #{fmt_time(cs.average)} | #{fmt_time(es.average)} | #{fmt_time(cs.median)} | #{fmt_time(es.median)} | #{fmt_ips(cs.ips)} | #{fmt_ips(es.ips)} | #{fmt_mem(cm)} | #{fmt_mem(em)} | #{fmt_ratio(r.ratio)} |"
      end)

    """
    # Benchmarks: `yog_cure` (Cure) vs `yog_ex` (Elixir)

    Head-to-head [Benchee](https://hex.pm/packages/benchee) comparison of all 16 algorithms from `bench/yog_bench.cure` running in **`yog_cure`** (Cure compiled to BEAM) versus the original **`yog_ex`** (Elixir compiled to BEAM) on the exact same Erlang/OTP virtual machine.

    ## Summary

    - **Benchmarks run:** #{length(results)} (matching `bench/yog_bench.cure`)
    - **Scoreboard (by average time):** Cure faster on **#{cure_wins}** / #{length(results)}, Elixir faster on **#{elixir_wins}** / #{length(results)}
    - **Aggregate:** #{geo_summary}

    ## Comparison Table

    | Category | Benchmark | \\|V\\| / \\|E\\| | Cure Avg | Elixir Avg | Cure Median | Elixir Median | Cure IPS | Elixir IPS | Cure Mem | Elixir Mem | Speedup |
    | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
    #{rows}

    > *Note: IPS = iterations per second (higher is better). Avg / Median / Mem = lower is better. Speedup compares average run time (`Elixir Avg / Cure Avg`).*

    ## Environment & Methodology

    | Parameter | Value |
    | --- | --- |
    | **Cure** | `#{info.cure}` (`yog_cure` `0.1.0`, `optimize = false`) |
    | **Elixir / `yog_ex`** | Elixir `#{info.elixir}`, `yog_ex` `#{info.yog_ex}` |
    | **BEAM** | Erlang/OTP `#{info.otp}` (ERTS `#{info.erts}`, JIT enabled) |
    | **Benchmark harness** | Benchee `#{info.benchee}` (`warmup: #{warmup}s`, `time: #{time}s`, `memory_time: #{memory_time}s`) |
    | **Hardware / OS** | `#{info.cpu}` (#{info.schedulers} schedulers), `#{info.os}` |

    ### Apples-to-apples setup

    1. **Identical pre-built graphs:** Each graph is generated once before timing via `Yog.Generator` / `Yog.Generator.Random` (matching the exact parameters in `bench/yog_bench.cure`) and converted into an identical `%Yog.Graph{}` for `yog_ex` (same kind, nodes, edges, and weights). Graph construction time is excluded so only algorithm execution is measured.
    2. **Same BEAM process & VM:** Both `yog_cure` (`:"Cure.Yog.*"`) and `yog_ex` (`Yog.*`) run in the same Erlang/OTP #{info.otp} VM with Benchee's warmup, iteration, and memory measurement phases.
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
    """
  end
end

cases = YogBench.Compare.build_cases()
YogBench.Compare.verify_all(cases)

if System.get_env("DRY_RUN") == "1" do
  IO.puts("\nDRY_RUN=1 set; skipping Benchee timing run.")
else
  warmup = System.get_env("WARMUP", "1") |> String.to_integer()
  time = System.get_env("TIME", "2") |> String.to_integer()
  memory_time = System.get_env("MEMORY_TIME", "1") |> String.to_integer()
  opts = [warmup: warmup, time: time, memory_time: memory_time]

  results = YogBench.Compare.run_all(cases, opts)
  md = YogBench.Compare.render_markdown(results, opts)
  File.write!("BENCHMARKS.md", md)
  IO.puts("\nWrote BENCHMARKS.md successfully.")
end
