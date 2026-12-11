import { readFileSync } from "node:fs";
import { defineApp, site, subscribe } from "kitshn";

/** The card of this tap. kitshn starts sync-formula.yml of the tap through it, with the token of the kitshn GitHub App. */
const TAP_CARD = "app-homebrew-tap-606432875-prod";

/** A formula of formula-sync.json. `kitshn_card` opts it in to the release sync through kitshn (docs/formula-sync.md). */
interface Formula {
  readonly repository: string;
  readonly template_path: string;
  readonly kitshn_card?: string;
}
const { formulae } = JSON.parse(readFileSync(new URL("./formula-sync.json", import.meta.url), "utf8")) as {
  readonly formulae: Readonly<Record<string, Formula>>;
};

// The catalog page, open to everyone through its Room on the map. The build job of site.yml builds site/dist with
// the full git history; kitshn deploys that artifact, so the recipe names no build.
export default defineApp(
  site({
    output: "site/dist",
    hostname: "brew",
    previews: true,
    // Each tag of a publisher with a `kitshn_card` starts sync-formula.yml here, so the publisher holds no token of the
    // tap. A formula name holds only a-z, 0-9 and "-", so the subscription names never collide.
    subscriptions: Object.fromEntries(
      Object.entries(formulae).flatMap(([formula, meta]) =>
        meta.kitshn_card === undefined
          ? []
          : [
              [
                `sync_${formula.replaceAll("-", "_")}`,
                subscribe({
                  on: "github.tagged",
                  where: { subject: meta.kitshn_card },
                  run: {
                    op: "github.dispatch",
                    input: {
                      cardId: TAP_CARD,
                      workflow: "sync-formula.yml",
                      inputs: {
                        formula,
                        tag: "{event.tag}",
                        repository: meta.repository,
                        template_path: meta.template_path,
                      },
                    },
                  },
                }),
              ],
            ],
      ),
    ),
  }),
);
