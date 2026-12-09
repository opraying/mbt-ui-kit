// Runtime DesignSystem switching (`defineRecipePack`, `useRecipePack`, and host `setDesignSystem`).

import { createSignal } from "@holt/jsx/reactive";
import { getOps } from "@holt/core/runtime/host";
import {
  activeRecipePackId,
  defineRecipePack,
  useRecipePack,
  type RecipePack,
} from "@holt/core/theme/recipes";
import { DEFAULT_DESIGN_SYSTEM, PACK_DEFAULT } from "./generated/recipe-packs.ts";
import { ensureRecipePacksBooted } from "./recipes-boot.ts";

export interface DesignSystemSpecInput {
  readonly name: string;
  readonly extends?: string | undefined;
  readonly tokens?: object | undefined;
  readonly parts?: RecipePack | undefined;
}

const registeredSystems = new Map<string, DesignSystemSpecInput>();
registeredSystems.set("default", DEFAULT_DESIGN_SYSTEM);

const [activeDesignSystemId, setActiveDesignSystemId] = createSignal("default");

export function registerDesignSystem(spec: DesignSystemSpecInput): void {
  ensureRecipePacksBooted();
  registeredSystems.set(spec.name, spec);
  if (spec.parts) {
    const merged: RecipePack = { ...PACK_DEFAULT, ...spec.parts };
    defineRecipePack(spec.name, merged);
  }
}

export function applyDesignSystem(idOrSpec: string | DesignSystemSpecInput): void {
  ensureRecipePacksBooted();
  const spec =
    typeof idOrSpec === "string"
      ? (registeredSystems.get(idOrSpec) ?? { name: idOrSpec, parts: PACK_DEFAULT })
      : idOrSpec;
  if (typeof idOrSpec !== "string") {
    registerDesignSystem(idOrSpec);
  }
  const id = spec.name;
  try {
    useRecipePack(id);
  } catch {
    defineRecipePack(id, spec.parts ? { ...PACK_DEFAULT, ...spec.parts } : PACK_DEFAULT);
    useRecipePack(id);
  }
  setActiveDesignSystemId(id);
  try {
    const ops = getOps() as { setDesignSystem?: ((json: string) => void) | undefined } | null | undefined;
    ops?.setDesignSystem?.(JSON.stringify(spec));
  } catch {
    // Hosts not yet mounted or without setDesignSystem stay functional via RecipePack.
  }
}

export function useDesignSystem(): () => string {
  return () => {
    const id = activeDesignSystemId();
    return id || activeRecipePackId();
  };
}

export interface DesignSystemProviderProps {
  designSystem: string | DesignSystemSpecInput;
  children?: JSX.Element | undefined;
}

export function DesignSystemProvider(props: DesignSystemProviderProps): JSX.Element {
  applyDesignSystem(props.designSystem);
  return props.children ?? null;
}
