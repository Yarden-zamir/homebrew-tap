# A fork of Tinycast.
cask "tinycast-fork" do
  version "0.19.1,1090.0,b96e86b"
  sha256 "e167eea3869b906270d3fa8cba382b25a852505e4e81b36d7d4d1aef97a3ab19"

  url "https://github.com/Yarden-zamir/biggercast/releases/download/fork-v#{version.csv.first}-#{version.csv.second}-#{version.csv.third}/Tinycast-fork-v#{version.csv.first}-#{version.csv.second}-#{version.csv.third}.zip"
  name "Tinycast Fork"
  desc "Launcher with native per-keyboard remapping"
  homepage "https://github.com/Yarden-zamir/biggercast"

  livecheck do
    url :url
    regex(/^fork-v(\d+(?:\.\d+)+)-(\d+\.\d+)-([a-f0-9]+)$/i)
    strategy :github_latest do |json, regex|
      match = json["tag_name"]&.match(regex)
      next unless match

      match.captures.join(",")
    end
  end

  conflicts_with cask: "tinycast"
  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Tinycast.app"

  uninstall quit: "com.abueammar.tinycast"
end
