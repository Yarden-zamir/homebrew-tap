# typed: false
# frozen_string_literal: true

class Navgator < Formula
  desc "Everything you can open, one key away"
  homepage "https://github.com/Yarden-zamir/navgator"
  url "https://github.com/Yarden-zamir/navgator/archive/refs/tags/v1.0.2.tar.gz"
  sha256 "f700aecbb6ead2d5fbb628b908a5539732304a66a8fdfc649ec1b784b49b2abf"
  license "MIT"
  head "https://github.com/Yarden-zamir/navgator.git", branch: "main"

  depends_on "rust" => :build
  depends_on "gh"
  depends_on :macos

  def install
    system "cargo", "install", *std_cargo_args(path: "cli")
    pkgshare.install "scripts/navgator.zsh"
  end

  def caveats
    <<~EOS
      To go to what you pick or create in the navgator app, add this to your .zshrc:
        source #{opt_pkgshare}/navgator.zsh
        bindkey '^T' navigate
        bindkey '^N' navgator-create
    EOS
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/navgator --help 2>&1")
  end
end
