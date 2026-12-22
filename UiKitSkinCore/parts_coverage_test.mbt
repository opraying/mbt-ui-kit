///|
test "default spec resolves every component-referenced part" {
  // Regression guard: `part_class` silently returns "" for parts the
  // design does not define, which leaves components unstyled with no
  // diagnostic. Every part referenced by UiKitComponents/Authoring
  // must resolve non-empty on the default design system.
  let parts : Array[String] = [
    "accordion.body", "accordion.content", "accordion.item", "accordion.mark", "accordion.root",
    "accordion.title", "accordion.trigger", "alertdialog.backdrop", "alertdialog.panel",
    "aspectratio.root", "avatar.initials", "avatargroup.overflow", "avatargroup.root",
    "breadcrumb.item.current", "breadcrumb.item.idle", "breadcrumb.label.current",
    "breadcrumb.label.idle", "breadcrumb.row", "breadcrumb.sep", "button.label.ghost",
    "button.label.outline.sm", "button.label.primary", "button.label.primary.sm",
    "button.label.secondary.sm", "button.root.ghost.sm", "button.root.outline.sm",
    "button.root.primary.sm", "button.root.secondary.sm", "calendar.day", "calendar.root",
    "callout.detail", "card.description", "card.root", "card.title", "carousel.root",
    "carousel.viewport", "checkbox.indicator", "checkbox.mark", "checkbox.root",
    "chip.label", "chip.root", "collapsible.content", "collapsible.root", "colorpicker.preview",
    "colorpicker.root", "colorpicker.swatch", "combobox.field", "combobox.panel",
    "command.list", "command.panel", "dialog.backdrop", "dialog.panel", "empty.detail",
    "empty.root", "empty.title", "field.column", "field.multi", "glasscard.root",
    "glasscard.title", "hovercard.panel", "input.root", "inspector.root", "inspector.row",
    "kbd.label", "kbd.root", "kvtable.root", "kvtable.row", "list.root", "list.row",
    "label.bold.label.xs", "label.regular.danger.xs", "label.regular.label.sm", "label.regular.muted.xs",
    "link.label", "link.root", "listrow.chevron", "listrow.detail", "listrow.root",
    "listrow.root.compact", "listrow.subtitle", "listrow.text", "listrow.title",
    "listsection.body", "listsection.footer", "listsection.root", "listsection.title",
    "menu.item", "menu.panel", "menu.root", "menubar.item", "menubar.root", "meter.fill.danger",
    "meter.fill.good", "meter.fill.neutral", "meter.fill.warn", "meter.label", "meter.root",
    "meter.track", "nav.content", "nav.screen", "nav.sidebar", "nav.trailing", "otp.slot",
    "pageindicator.dot", "pageindicator.dot.active", "pageindicator.root", "pagination.gap",
    "pagination.label", "pagination.root", "pagination.row", "popover.panel", "progress.indicator",
    "progress.label", "progress.root", "progress.track", "ptr.content", "ptr.root",
    "ptr.status", "ptr.status.label", "radio.control", "radio.dot", "radio.option",
    "radio.root", "rating.glyph.off", "rating.glyph.on", "rating.root", "rating.star",
    "roller.digit", "roller.root", "segment.label", "segment.root", "segment.track",
    "select.option", "select.trigger", "separator.root", "sheet.backdrop", "sheet.panel",
    "shortcutsheet.panel", "shortcutsheet.row", "slider.range", "slider.root", "slider.thumb",
    "slider.track", "spinner.md", "spinner.row", "statcard.root", "statcard.title",
    "statcard.value", "stepper.button", "stepper.control", "switch.thumb", "switch.track",
    "tab.label", "tab.root", "table.cell", "table.cellBox", "table.checkCell", "table.empty",
    "table.detail", "table.groupRow", "table.groupLabel", "table.footer", "table.headButton",
    "table.headCell", "table.header", "table.note", "table.option", "table.optionLabel",
    "table.resizer", "table.scrollbar", "table.toolbar", "table.root", "table.row",
    "tabs.track", "terminal.buffer", "terminal.root", "timefield.root", "timefield.value",
    "toast.body", "toast.root", "toast.title", "toggle.row", "tokeninput.field",
    "tokeninput.remove", "tokeninput.remove.label", "tokeninput.root", "tokeninput.token",
    "tokeninput.token.label", "toolbar.bar", "toolbar.bar.bottom", "toolbar.content",
    "toolbar.leading", "toolbar.title", "toolbar.trailing", "tooltip.label", "tooltip.panel",
    "tree.chevron", "tree.label", "tree.root", "tree.row",
  ]
  let default_spec = @tw.default_design_system()
  let missing : Array[String] = []
  for part in parts {
    if @UiKitSkinCore.part_class(default_spec, part).is_empty() {
      missing.push(part)
    }
  }
  assert_true(missing.is_empty())
}
