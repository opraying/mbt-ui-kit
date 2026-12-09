///|
/// Shared semantic palette + DesignSystemSpec helpers for `holt/components`.

///|
pub fn kit_default_palette() -> @theme.SemanticPalette {
  let scheme : @theme.ResolvedScheme = if @view.app_appearance_dark() {
    Dark
  } else {
    Light
  }
  let family : @theme.ThemeFamily = match @view.app_design_system().name {
    "@holt/shadcn" => @theme.Neutral
    "@holt/8bit" => @theme.Synth
    _ => @theme.Apple
  }
  @theme.resolve_palette(family, scheme)
}

///|
pub fn resolve_kit_palette(
  palette : @theme.SemanticPalette?,
) -> @theme.SemanticPalette {
  match palette {
    Some(p) => p
    None => kit_default_palette()
  }
}

///|
pub fn part_class(
  key : String,
  extra~ : String = "",
  design~ : @style.DesignSystemSpec? = None,
) -> String {
  let spec = match design {
    Some(s) => s
    None => @view.app_design_system()
  }
  spec.part_class(key, extra~)
}

///|
#derive(Eq)
pub(all) enum Tone {
  Neutral
  Info
  Success
  Warning
  Danger
}

///|
fn tone_part_key(tone : Tone) -> String {
  match tone {
    Neutral => "neutral"
    Info => "info"
    Success => "success"
    Warning => "warning"
    Danger => "danger"
  }
}

///|
fn tone_surface_class(tone : Tone) -> String {
  part_class("tone.surface.\{tone_part_key(tone)}")
}
