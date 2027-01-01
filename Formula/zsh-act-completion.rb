# typed: false
# frozen_string_literal: true

class ZshActCompletion < Formula
  desc "Zsh completions for act (for github)"
  homepage "https://github.com/Yarden-zamir/zsh-act-completion"
  url "https://github.com/Yarden-zamir/zsh-act-completion/archive/refs/tags/v0.0.35.tar.gz"
  sha256 "8b23d08a4d52a6e6bb1801cb8ddb8fe32b50be52c962b724d300d76db582d298"
  license "MIT"

  uses_from_macos "zsh" => :test

  def install
    zsh_completion.install "zsh/_act" => "_act"
  end

  test do
    script = <<~ZSH
      fpath=("#{zsh_completion}" $fpath)
      autoload -Uz compinit
      compinit -u -d "#{testpath}/zcompdump"
      autoload +X _act || exit 1
      print -r -- "act: $_comps[act] from $functions_source[_act]"
    ZSH
    assert_equal "act: _act from #{zsh_completion}/_act\n", shell_output("zsh -f -c '#{script}'")
  end
end
