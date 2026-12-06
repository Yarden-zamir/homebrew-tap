import { cfApp, defineApp } from "kitshn";

// The catalog page, open to everyone through its Room on the map. The build job of site.yml builds site/dist with
// the full git history; kitshn deploys that artifact, so the recipe names no build.
export default defineApp(
  cfApp({
    assets: "site/dist",
    hostname: "brew",
    previews: true,
  }),
);
