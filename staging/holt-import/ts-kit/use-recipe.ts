// Subscribe to recipe pack swaps so faces re-read `recipe(part)`.
import { createSignal, onCleanup } from "@holt/jsx/reactive";
import { subscribeRecipes } from "@holt/core/theme/recipes";
import { ensureRecipePacksBooted } from "./recipes-boot.ts";

export function useRecipeEpoch(): () => number {
  ensureRecipePacksBooted();
  const [epoch, setEpoch] = createSignal(0);
  onCleanup(subscribeRecipes(() => setEpoch((n) => n + 1)));
  return epoch;
}
