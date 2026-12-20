cask "tinycast-fork" do
  version "0.19.1,9.1,49197f8"
  sha256 "21109d4e8a8ecf03741b8c68f7153fb96ebde370220e1ac0d048d69817db0cc1"

  url "https://github.com/Yarden-zamir/tinycast/releases/download/fork-v#{version.csv.first}-#{version.csv.second}-#{version.csv.third}/Tinycast-fork-v#{version.csv.first}-#{version.csv.second}-#{version.csv.third}.zip"
  name "Tinycast Fork"
  desc "Launcher with native per-keyboard remapping"
  homepage "https://github.com/Yarden-zamir/tinycast"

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
