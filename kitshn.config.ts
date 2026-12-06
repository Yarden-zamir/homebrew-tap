import { defineApp } from "kitshn";

// kitshn (https://kit.yarden-zamir.com): the catalog page, open to everyone through its Room on the map. The build job
// of site.yml builds site/dist with the full git history; kitshn deploys that artifact, so the recipe names no build.
export default defineApp({
  "cf-app": {
    assets: { folder: "site/dist" },
    hostname: "brew.yarden-zamir.com",
  },
  previews: { hostname: "homebrew-tap-pr-{pr}.yarden-zamir.com" },
});
