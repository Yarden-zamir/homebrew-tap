# typed: false
# frozen_string_literal: true

class WatchSlack < Formula
  desc "Wait for Slack replies, reactions, DMs and mentions with no model calls"
  homepage "https://github.com/Yarden-zamir/watch-slack"
  url "https://github.com/Yarden-zamir/watch-slack/archive/refs/tags/v0.2.1.tar.gz"
  sha256 "a60f8591ff6a8e2cd3cdca51f12bbc5d7d07918ccb4f409b6a2df22d628ec3f7"
  license "MIT"

  depends_on "python@3.15"

  resource "claude-mcp-call" do
    url "https://github.com/Yarden-zamir/claude-mcp-call/archive/refs/tags/v0.5.1.tar.gz"
    sha256 "f7963902d1f210da53f285acd7602392e4257cb1c6233bb3df0b7e81ba51c97d"
  end

  def install
    # Both packages use only the Python standard library, so they install as plain source folders.
    # -P keeps the current folder off sys.path, so a local watch_slack.py cannot replace the package.
    libexec.install "src/watch_slack"
    resource("claude-mcp-call").stage { libexec.install "src/claude_mcp_call" }
    (bin/"watch-slack").write <<~SH
      #!/bin/bash
      export PYTHONPATH="#{libexec}${PYTHONPATH:+:$PYTHONPATH}"
      exec "#{formula_opt_bin("python@3.15")}/python3.15" -P -m watch_slack "$@"
    SH
    chmod 0755, bin/"watch-slack"
  end

  def caveats
    <<~EOS
      watch-slack reads Slack through Claude Code. It needs:
        1. Claude Code on PATH, logged in.
        2. The Slack plugin in Claude Code, turned on and logged in.
      Check the setup:
        watch-slack --once --dms --since 1d
    EOS
  end

  test do
    assert_match "usage: watch-slack", shell_output("#{bin}/watch-slack --help")
    (testpath/"config.json").write '{"watches": {"inbox": {"dms": true} } }'
    assert_equal "inbox", shell_output("#{bin}/watch-slack --config #{testpath}/config.json --list-watches").strip
  end
end
