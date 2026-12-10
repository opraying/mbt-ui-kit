///|
/// Token classification
#derive(Eq, Hash, Debug)
pub(all) enum TokenKind {
  Text
  Comment
  Keyword
  String
  Number
  Title
  Attr
  Built
  Deletion
  Bold
  Italic
  Operator
  Storage
  Punctuation
  Escape
  Regexp
  Meta
}

///|
/// Light/dark style for a settled token kind (Allsum reading palette).
#derive(Eq, Debug)
pub(all) struct TokenStyle {
  light : @color.Color?
  dark : @color.Color?
  italic : Bool
  bold : Bool
}

///|
/// Resolve open token kinds (`Operator`, `Storage`) using the matched token text.
/// `Token::settle` in.
pub fn TokenKind::settle(self : TokenKind, text : String) -> TokenKind? {
  match self {
    Operator => {
      if text.length() == 0 {
        return None
      }
      for c in text {
        if !((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) {
          return None
        }
      }
      Some(Keyword)
    }
    Storage =>
      match text {
        "let"
        | "const"
        | "var"
        | "static"
        | "mut"
        | "fn"
        | "func"
        | "function"
        | "def"
        | "class"
        | "struct"
        | "enum"
        | "union"
        | "trait"
        | "impl"
        | "type"
        | "interface"
        | "module"
        | "mod"
        | "namespace"
        | "typedef"
        | "val"
        | "extern"
        | "async" => Some(Keyword)
        _ => Some(Built)
      }
    _ => Some(self)
  }
}

///|
/// Return light and dark reading-palette colors and font traits for `TokenKind`.
pub fn TokenKind::style(self : TokenKind) -> TokenStyle {
  match self {
    Comment =>
      {
        light: Some(@color.Color::from_rgb_hex(0x6e7781U)),
        dark: Some(@color.Color::from_rgb_hex(0x7d7a72U)),
        italic: true,
        bold: false,
      }
    Keyword =>
      {
        light: Some(@color.Color::from_rgb_hex(0x8250dfU)),
        dark: Some(@color.Color::from_rgb_hex(0xc4a7ffU)),
        italic: false,
        bold: false,
      }
    String | Escape | Regexp =>
      {
        light: Some(@color.Color::from_rgb_hex(0x116329U)),
        dark: Some(@color.Color::from_rgb_hex(0x9fd68aU)),
        italic: false,
        bold: false,
      }
    Number =>
      {
        light: Some(@color.Color::from_rgb_hex(0x953800U)),
        dark: Some(@color.Color::from_rgb_hex(0xf5b27aU)),
        italic: false,
        bold: false,
      }
    Title =>
      {
        light: Some(@color.Color::from_rgb_hex(0x0550aeU)),
        dark: Some(@color.Color::from_rgb_hex(0x82b8ffU)),
        italic: false,
        bold: false,
      }
    Attr | Meta =>
      {
        light: Some(@color.Color::from_rgb_hex(0x7d4e00U)),
        dark: Some(@color.Color::from_rgb_hex(0xf0c674U)),
        italic: false,
        bold: false,
      }
    Built =>
      {
        light: Some(@color.Color::from_rgb_hex(0x0a7285U)),
        dark: Some(@color.Color::from_rgb_hex(0x6fd3d8U)),
        italic: false,
        bold: false,
      }
    Deletion =>
      {
        light: Some(@color.Color::from_rgb_hex(0xcf222eU)),
        dark: Some(@color.Color::from_rgb_hex(0xf87171U)),
        italic: false,
        bold: false,
      }
    Bold => { light: None, dark: None, italic: false, bold: true, }
    Italic => { light: None, dark: None, italic: true, bold: false, }
    Text | Operator | Storage | Punctuation =>
      { light: None, dark: None, italic: false, bold: false, }
  }
}

///|
/// Compact token run ending at `end` (in UTF-16 code units of the line).
#derive(Eq, Debug)
pub(all) struct Token {
  end : Int32
  kind : TokenKind
}

///|
/// Expanded token span `[start, end)` with its kind.
#derive(Eq, Debug)
pub(all) struct TokenSpan {
  start : Int32
  end : Int32
  kind : TokenKind
}

///|
/// Expand compact `Token` end offsets into `[start, end)` spans.
pub fn expand_tokens(tokens : Array[Token]) -> Array[TokenSpan] {
  let out : Array[TokenSpan] = []
  let mut prev = 0
  for tok in tokens {
    if tok.end > prev {
      out.push({ start: prev, end: tok.end, kind: tok.kind, })
      prev = tok.end
    }
  }
  out
}

///|
pub fn push_token(tokens : Array[Token], end : Int32, kind : TokenKind) -> Unit {
  if tokens.length() > 0 {
    let last_idx = tokens.length() - 1
    let last = tokens[last_idx]
    if last.end >= end {
      return
    }
    if last.kind == kind {
      tokens[last_idx] = { end, kind, }
      return
    }
  }
  tokens.push({ end, kind, })
}
