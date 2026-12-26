cask "tinycast-fork" do
  version "0.19.1,43.2,1394973"
  sha256 "84ac76c7281a775da6673ae41200a7fb2800fe75257fbc17ec09cf9cb88778e4"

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
