cask "tinycast-fork" do
  version "0.19.1,4.1,6c1cc5e"
  sha256 "16b8c230ce5bf1c1c54bf71671b333086ddccc7ee00f3ecad0bbea060f1bb1ae"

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
