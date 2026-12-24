# typed: false
# frozen_string_literal: true

class ClaudeMcpCall < Formula
  desc "Call and watch MCP tools through Claude Code, with no model call"
  homepage "https://github.com/Yarden-zamir/claude-mcp-call"
  url "https://github.com/Yarden-zamir/claude-mcp-call/archive/refs/tags/v1.2.1.tar.gz"
  sha256 "014beaeec66d204abf8c2a69c212935ba52b4102b46c88a5371d13ffb2d0995f"
  license "MIT"

  depends_on "python@3.15"

  def install
    # The package uses only the Python standard library, so it installs as a plain source folder.
    # -P keeps the current folder off sys.path, so a local claude_mcp_call.py cannot replace the package.
    libexec.install "src/claude_mcp_call"
    (libexec/"claude_mcp_call/VERSION").write "#{version}\n" # no distribution metadata in a source-folder install
    pkgshare.install "examples/recipes"
    pkgshare.install "examples/skills"
    pkgshare.install "config.schema.json"
    %w[claude-mcp-call cmcp].each do |name|
      (bin/name).write <<~SH
        #!/bin/bash
        export PYTHONPATH="#{libexec}${PYTHONPATH:+:$PYTHONPATH}"
        export CMCP_RECIPES_PATH="${CMCP_RECIPES_PATH:+$CMCP_RECIPES_PATH:}#{pkgshare}/recipes"
        exec "#{formula_opt_bin("python@3.15")}/python3.15" -P -m claude_mcp_call "$@"
      SH
      chmod 0755, bin/name
    end
  end

  def caveats
    <<~EOS
      claude-mcp-call drives Claude Code. It needs Claude Code on PATH, logged in (either in a
      dedicated CLAUDE_CONFIG_DIR such as ~/.claude-cmcp or in ~/.claude), with the MCP servers,
      plugins or claude.ai connectors you want to call.
      Check the setup (no model call, $0):
        cmcp doctor
        cmcp --verify
      Example watch recipes: #{pkgshare}/recipes (cmcp watch --list)
      Example agent skills:  #{pkgshare}/skills
    EOS
  end

  test do
    assert_equal "claude-mcp-call #{version}", shell_output("#{bin}/cmcp --version").strip
    assert_equal "claude-mcp-call #{version}", shell_output("#{bin}/claude-mcp-call --version").strip
    assert_match "usage: cmcp watch", shell_output("#{bin}/cmcp watch --help")
    (testpath/"claude_mcp_call.py").write "raise SystemExit('the local file ran')\n"
    cd testpath do
      assert_match "@slack-thread", shell_output("#{bin}/claude-mcp-call watch --list")
    end
  end
end
