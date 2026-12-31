# typed: false
# frozen_string_literal: true

class Navgator < Formula
  desc "Everything you can open, one key away"
  homepage "https://github.com/Yarden-zamir/navgator"
  url "https://github.com/Yarden-zamir/navgator/archive/refs/tags/v2.9.1.tar.gz"
  sha256 "05b3d0213a6769ef5afcd94b7c857e638bf52ab4d0284458d78ef60895d99a91"
  license "MIT"
  head "https://github.com/Yarden-zamir/navgator.git", branch: "main"

  depends_on "rust" => :build
  depends_on "gh"
  depends_on :macos

  def install
    system "cargo", "install", *std_cargo_args(path: "launcher/cli")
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
