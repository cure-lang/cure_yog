defmodule YogCure.MixProject do
  use Mix.Project

  @app :yog_cure
  @version "0.2.0"
  @source_url "https://github.com/cure-lang/cure_yog"

  def project do
    [
      app: @app,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      compilers: [:cure] ++ Mix.compilers(),
      cure_paths: ["lib"],
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      dialyzer: [
        exclude_files: ["/Cure\\..*\\.beam"]
      ],
      name: "YogCure",
      source_url: @source_url
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:mix_cure, "~> 0.1"},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:benchee, "~> 1.5", only: :dev},
      {:yog_ex, "~> 1.0", only: :dev}
    ]
  end

  defp description do
    """
    Graph algorithm library implemented in Cure (port of yog_ex) with 30
    verified BEAM modules and an Elixir facade for Mix projects.
    """
  end

  defp package do
    [
      name: @app,
      files: ~w(
        lib
        proofs
        Cure.toml
        mix.exs
        .formatter.exs
        README.md
        PARITY.md
        NOTES.md
        CHANGELOG.md
        LICENSE
      ),
      licenses: ["MIT"],
      maintainers: ["Aleksei Matiushkin"],
      links: %{
        "GitHub" => @source_url,
        "Documentation" => "https://hexdocs.pm/#{@app}",
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md",
        "Cure" => "https://github.com/cure-lang/cure-lang"
      }
    ]
  end

  defp docs do
    [
      main: "readme",
      logo: "stuff/logo.png",
      extras: [
        "README.md",
        "PARITY.md": [title: "Parity"],
        "NOTES.md": [title: "Design Notes"],
        "CHANGELOG.md": [title: "Changelog"],
        LICENSE: [title: "License"]
      ],
      source_url: @source_url,
      source_ref: "v#{@version}",
      canonical: "https://hexdocs.pm/#{@app}",
      filter_modules: fn mod, _meta ->
        not String.starts_with?(Atom.to_string(mod), "Cure.")
      end
    ]
  end
end
