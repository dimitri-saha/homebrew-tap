class HumanTyper < Formula
  desc "Types text like a person: uneven rhythm, typos that get fixed, pauses"
  homepage "https://github.com/dimitri-saha/human-typer"
  url "https://github.com/dimitri-saha/human-typer/releases/download/v1.5.1/human-typer-1.5.1.tar.gz"
  sha256 "84b30ec00ac51e2b0c6c6b458135a0fdd553ae7f7ffdb87d266b6ca18600addc"

  depends_on :macos
  # 3.14, not the newest Python: its packages all ship ready-built wheels.
  depends_on "python-tk@3.14"
  depends_on "python@3.14"

  def install
    python = Formula["python@3.14"].opt_bin/"python3.14"
    system python, "-m", "venv", libexec/"venv"
    system libexec/"venv/bin/python", "-m", "pip", "install", "--quiet", "-r", "requirements.txt"
    libexec.install "human_typer", "tools", "build_app.sh"

    cd libexec do
      with_env(HT_CODE: "#{opt_libexec}/human_typer", HT_PYTHON: "#{opt_libexec}/venv/bin/python",
               PYTHON: "#{libexec}/venv/bin/python") do
        system "./build_app.sh"
      end
      prefix.install "dist/Human Typer.app"
    end

    (bin/"human-typer").write <<~SH
      #!/bin/zsh
      # Human Typer. Paths go through opt/, so they keep working after `brew upgrade`.
      PY="#{opt_libexec}/venv/bin/python"
      CODE="#{opt_libexec}/human_typer"
      case "${1:-}" in
        setup)
          for dir in /Applications "$HOME/Applications"; do
            mkdir -p "$dir" 2>/dev/null
            if rm -rf "$dir/Human Typer.app" 2>/dev/null && cp -R "#{opt_prefix}/Human Typer.app" "$dir/" 2>/dev/null; then
              echo "Installed $dir/Human Typer.app"; break
            fi
          done
          [[ "${2:-}" == "--no-claude" ]] || HT_PYTHON="$PY" "$PY" "$CODE/mcp_server.py" --install-claude ;;
        connector) shift; exec "$PY" "$CODE/mcp_server.py" "$@" ;;
        check-update) exec "$PY" -c "import sys; sys.path.insert(0, '$CODE'); import update; update.check(force=True)" ;;
        ""|app) exec "$PY" "$CODE/app.py" ;;
        version|--version) exec "$PY" -c "import sys; sys.path.insert(0, '$CODE'); import update; print(update.VERSION)" ;;
        *) echo "usage: human-typer [app | setup [--no-claude] | connector [--http] | check-update | version]" >&2; exit 2 ;;
      esac
    SH
  end

  def caveats
    <<~EOS
      Put Human Typer.app in Applications and add the Claude Desktop connector:
        human-typer setup
      You only need to do this once: `brew upgrade human-typer` updates both.
      Then quit Claude Desktop (Cmd+Q) and reopen it.
    EOS
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/human-typer version").strip
    system libexec/"venv/bin/python", "-c", "import tkinter, Quartz, websockets, mcp"
  end
end
