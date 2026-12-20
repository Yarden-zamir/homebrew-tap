# typed: false
# frozen_string_literal: true

class GhSource < Formula
  desc "Plugin manager for people who don't like plugin managers"
  homepage "https://github.com/Yarden-zamir/gh-source"
  url "https://github.com/Yarden-zamir/gh-source/archive/refs/tags/v2.1.0.tar.gz"
  sha256 "159629cc2531b632c4e6dbb7ba5001a6da6e823995c48a0d5c6af3bf679e4128"
  license "MIT"

  depends_on "gh"

  def install
    pkgshare.install "gh-source.zsh"
    pkgshare.install "zsh-completion"
  end

  def caveats
    <<~EOS
      To activate gh-source, add the following at the end of your .zshrc:
        source #{opt_pkgshare}/gh-source.zsh
    EOS
  end

  test do
    assert_match "Usage:", shell_output("zsh -fc 'source #{pkgshare}/gh-source.zsh; gh_source --help'")
  end
end
