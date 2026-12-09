// Class helpers; prefer recipe packs. Faces resolve through `recipe()` where migrated.
// Same rule as classes.ts: a face that carries hover/focus/active is one
// complete string. Callers do not concatenate onto these strings.
// Card faces resolve through `recipe("card.*")` (theme packs).

import { recipe } from "@holt/core/theme/recipes";
import "./recipes-boot.ts";

export type IconButtonVariant = "primary" | "secondary" | "ghost" | "danger" | "outline";
export type IconButtonSize = "sm" | "md";
export type CalloutTone = "info" | "success" | "warning" | "danger";
export type SpinnerSize = "sm" | "md";

const STEPPER_VALUE = "w-[40] items-center justify-center";
const STEPPER_VALUE_TEXT = "text-sm font-bold text-label";

/** Host `checked` / `disabled` drive face prefixes — do not fork on/off in JS. */
export function checkboxClass(_on?: boolean, _disabled?: boolean): string {
  return recipe("checkbox.indicator");
}

export function choiceRowClass(): string {
  return recipe("checkbox.root");
}

export function checkboxMarkClass(): string {
  return recipe("checkbox.mark");
}

/** Host `checked` / `disabled` drive face prefixes. */
export function radioClass(_on?: boolean, _disabled?: boolean): string {
  return recipe("radio.control");
}

export function radioDotClass(): string {
  return "";
}

export function radioColumnClass(): string {
  return recipe("radio.root");
}

export function chipClass(_on?: boolean, _disabled?: boolean): string {
  return recipe("chip.root");
}

export function chipTextClass(on?: boolean): string {
  return recipe(on === true ? "chip.labelOn" : "chip.label");
}

export function toggleRowClass(): string {
  return recipe("toggle.row");
}

export function iconButtonClass(
  variant: IconButtonVariant,
  size: IconButtonSize,
  _disabled?: boolean,
): string {
  return recipe(`icon.root.${variant}.${size}`);
}

export function iconButtonTextClass(variant: IconButtonVariant): string {
  return recipe(`icon.label.${variant}`);
}

export function stepperRowClass(): string {
  return recipe("stepper.root");
}

export function stepperValueClass(): string {
  return STEPPER_VALUE;
}

export function stepperValueTextClass(): string {
  return STEPPER_VALUE_TEXT;
}

export function progressLabelClass(): string {
  return recipe("progress.label");
}

export function progressTrackClass(): string {
  return recipe("progress.track");
}

export function progressFillClass(indeterminate: boolean): string {
  return recipe(indeterminate ? "progress.indicatorIndeterminate" : "progress.indicator");
}

export function spinnerRowClass(): string {
  return recipe("spinner.row");
}

export function spinnerClass(size: SpinnerSize): string {
  return recipe(`spinner.${size}`);
}

export function calloutClass(tone: CalloutTone): string {
  return recipe(`callout.${tone}`);
}

export function calloutTitleClass(tone: CalloutTone): string {
  return recipe(`callout.title.${tone}`);
}

export function calloutDetailClass(): string {
  return recipe("callout.detail");
}

export function surfaceCardClass(): string {
  return recipe("card.root");
}

export function surfaceCardTitleClass(): string {
  return recipe("card.title");
}

export function surfaceCardDetailClass(): string {
  return recipe("card.description");
}

export function breadcrumbRowClass(): string {
  return recipe("breadcrumb.row");
}

export function breadcrumbSepClass(): string {
  return recipe("breadcrumb.sep");
}

export function breadcrumbItemClass(current: boolean): string {
  return recipe(current ? "breadcrumb.item.current" : "breadcrumb.item.idle");
}

export function breadcrumbTextClass(current: boolean): string {
  return recipe(current ? "breadcrumb.label.current" : "breadcrumb.label.idle");
}

export function paginationRowClass(): string {
  return recipe("pagination.row");
}

export function paginationGapClass(): string {
  return recipe("pagination.gap");
}

export function paginationGapTextClass(): string {
  return recipe("pagination.gapLabel");
}

export function paginationButtonClass(_selected?: boolean, _disabled?: boolean): string {
  return recipe("pagination.root");
}

export function paginationTextClass(_selected?: boolean, _disabled?: boolean): string {
  return recipe("pagination.label");
}

export function accordionItemClass(): string {
  return recipe("accordion.item");
}

export function accordionHeaderClass(): string {
  return recipe("accordion.trigger");
}

export function accordionTitleClass(): string {
  return recipe("accordion.title");
}

export function accordionMarkClass(): string {
  return recipe("accordion.mark");
}

export function accordionBodyClass(): string {
  return recipe("accordion.body");
}
