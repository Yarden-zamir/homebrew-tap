cask "tinycast-fork" do
  version "0.19.1,31.4,8f13308"
  sha256 "07e0ab655f636fbfb6c0a5ad09aae8c02879894f8bba8f6b2f4aebc453579008"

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
