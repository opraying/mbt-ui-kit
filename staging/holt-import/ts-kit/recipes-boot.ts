// Ensure codegen skins are registered before any `recipe("card.*")` call.
import { installGeneratedRecipePacks } from "./generated/recipe-packs.ts";

let booted = false;

export function ensureRecipePacksBooted(): void {
  if (booted) return;
  booted = true;
  installGeneratedRecipePacks();
}

ensureRecipePacksBooted();
