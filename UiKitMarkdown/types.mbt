///|
/// Narrow no-break space (Rune CodePad) — pads inline code without extra nodes.
pub const CODE_PAD : String = "\u{202F}"

///|
#derive(Eq, Debug)
pub(all) enum SpanStyle {
  Plain
  Bold
  Em
  Code
  Link
}

///|
pub fn span_style_name(style : SpanStyle) -> String {
  match style {
    Plain => "plain"
    Bold => "bold"
    Em => "em"
    Code => "code"
    Link => "link"
  }
}

///|
#derive(Eq, Debug)
pub(all) struct Span {
  text : String
  style : SpanStyle
  href : String?
}

///|
#derive(Eq, Debug)
pub(all) enum CalloutKind {
  Note
  Tip
  Important
  Warning
  Caution
}

///|
pub fn callout_kind_name(kind : CalloutKind) -> String {
  match kind {
    Note => "NOTE"
    Tip => "TIP"
    Important => "IMPORTANT"
    Warning => "WARNING"
    Caution => "CAUTION"
  }
}

///|
#derive(Eq, Debug)
pub(all) struct TableCell {
  spans : Array[Span]
  header : Bool
}

///|
#derive(Eq, Debug)
pub(all) enum MathDisplay {
  Inline
  Block
}

///|
pub fn math_display_name(d : MathDisplay) -> String {
  match d {
    Inline => "inline"
    Block => "block"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum Block {
  H1(spans~ : Array[Span], line~ : Int32, end_line~ : Int32)
  H2(spans~ : Array[Span], line~ : Int32, end_line~ : Int32)
  H3(spans~ : Array[Span], line~ : Int32, end_line~ : Int32)
  P(spans~ : Array[Span], line~ : Int32, end_line~ : Int32)
  Li(
    spans~ : Array[Span],
    marker~ : String,
    depth~ : Int32,
    checked~ : Bool?,
    line~ : Int32,
    end_line~ : Int32,
  )
  Quote(spans~ : Array[Span], line~ : Int32, end_line~ : Int32)
  Callout(
    callout~ : CalloutKind,
    spans~ : Array[Span],
    line~ : Int32,
    end_line~ : Int32,
  )
  Code(text~ : String, language~ : String, line~ : Int32, end_line~ : Int32)
  Hr(line~ : Int32, end_line~ : Int32)
  Table(rows~ : Array[Array[TableCell]], line~ : Int32, end_line~ : Int32)
  Details(
    summary~ : Array[Span],
    body~ : String,
    line~ : Int32,
    end_line~ : Int32,
  )
  Math(
    source~ : String,
    display~ : MathDisplay,
    line~ : Int32,
    end_line~ : Int32,
  )
}

///|
pub fn block_kind_name(b : Block) -> String {
  match b {
    H1(_) => "h1"
    H2(_) => "h2"
    H3(_) => "h3"
    P(_) => "p"
    Li(_) => "li"
    Quote(_) => "quote"
    Callout(_) => "callout"
    Code(_) => "code"
    Hr(_) => "hr"
    Table(_) => "table"
    Details(_) => "details"
    Math(_) => "math"
  }
}
