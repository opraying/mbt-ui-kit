///|
/// Pure MoonBit TeX math AST and recursive-descent parser.
#derive(Eq, Debug)
pub(all) enum MathNode {
  Row(Array[MathNode])
  Text(String)
  Op(String)
  Frac(num~ : MathNode, den~ : MathNode)
  Sqrt(index~ : MathNode?, body~ : MathNode)
  SupSub(base~ : MathNode, sup~ : MathNode?, sub~ : MathNode?)
  BigOp(op~ : String, lower~ : MathNode?, upper~ : MathNode?, body~ : MathNode?)
  Delim(left~ : String, right~ : String, body~ : MathNode)
  Matrix(rows~ : Array[Array[MathNode]], left~ : String, right~ : String)
  Accent(kind~ : String, body~ : MathNode)
  Space(Double)
}

///|
priv struct TexParser {
  chars : Array[Char]
  mut pos : Int32
}

///|
fn TexParser::eof(self : TexParser) -> Bool {
  self.pos >= self.chars.length()
}

///|
fn TexParser::peek(self : TexParser) -> Char? {
  if self.pos < self.chars.length() {
    Some(self.chars[self.pos])
  } else {
    None
  }
}

///|
fn TexParser::skip_ws(self : TexParser) -> Unit {
  while self.pos < self.chars.length() {
    let c = self.chars[self.pos]
    if c == ' ' || c == '\t' || c == '\n' || c == '\r' {
      self.pos = self.pos + 1
    } else {
      break
    }
  }
}

///|
fn TexParser::starts_with(self : TexParser, s : String) -> Bool {
  let pat = s.to_array()
  if self.pos + pat.length() > self.chars.length() {
    return false
  }
  let mut i = 0
  while i < pat.length() {
    if self.chars[self.pos + i] != pat[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
fn is_tex_letter(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
}

///|
fn TexParser::read_command(self : TexParser) -> String {
  // Assumes current char is '\\'
  self.pos = self.pos + 1
  if self.eof() {
    return "\\"
  }
  let first = self.chars[self.pos]
  if !is_tex_letter(first) {
    self.pos = self.pos + 1
    return first.to_string()
  }
  let sb = StringBuilder()
  while self.pos < self.chars.length() && is_tex_letter(self.chars[self.pos]) {
    sb.write_char(self.chars[self.pos])
    self.pos = self.pos + 1
  }
  sb.to_string()
}

///|
fn TexParser::read_braced_text(self : TexParser) -> String {
  self.skip_ws()
  if self.peek() != Some('{') {
    return ""
  }
  self.pos = self.pos + 1
  let sb = StringBuilder()
  let mut depth = 1
  while self.pos < self.chars.length() && depth > 0 {
    let c = self.chars[self.pos]
    self.pos = self.pos + 1
    if c == '{' {
      depth = depth + 1
      sb.write_char(c)
    } else if c == '}' {
      depth = depth - 1
      if depth > 0 {
        sb.write_char(c)
      }
    } else {
      sb.write_char(c)
    }
  }
  sb.to_string()
}

///|
fn tex_symbol_glyph(cmd : String) -> String? {
  match cmd {
    "alpha" => Some("α")
    "beta" => Some("β")
    "gamma" => Some("γ")
    "delta" => Some("δ")
    "epsilon" | "varepsilon" => Some("ε")
    "zeta" => Some("ζ")
    "eta" => Some("η")
    "theta" | "vartheta" => Some("θ")
    "iota" => Some("ι")
    "kappa" => Some("κ")
    "lambda" => Some("λ")
    "mu" => Some("μ")
    "nu" => Some("ν")
    "xi" => Some("ξ")
    "pi" | "varpi" => Some("π")
    "rho" => Some("ρ")
    "sigma" | "varsigma" => Some("σ")
    "tau" => Some("τ")
    "upsilon" => Some("υ")
    "phi" | "varphi" => Some("φ")
    "chi" => Some("χ")
    "psi" => Some("ψ")
    "omega" => Some("ω")
    "Gamma" => Some("Γ")
    "Delta" => Some("Δ")
    "Theta" => Some("Θ")
    "Lambda" => Some("Λ")
    "Xi" => Some("Ξ")
    "Pi" => Some("Π")
    "Sigma" => Some("Σ")
    "Phi" => Some("Φ")
    "Psi" => Some("Ψ")
    "Omega" => Some("Ω")
    "infty" => Some("∞")
    "partial" => Some("∂")
    "nabla" => Some("∇")
    "forall" => Some("∀")
    "exists" => Some("∃")
    "emptyset" | "varnothing" => Some("∅")
    "in" => Some("∈")
    "notin" => Some("∉")
    "subset" => Some("⊂")
    "subseteq" => Some("⊆")
    "cup" => Some("∪")
    "cap" => Some("∩")
    "cdot" => Some("·")
    "times" => Some("×")
    "div" => Some("÷")
    "pm" => Some("±")
    "mp" => Some("∓")
    "leq" | "le" => Some("≤")
    "geq" | "ge" => Some("≥")
    "neq" | "ne" => Some("≠")
    "approx" => Some("≈")
    "equiv" => Some("≡")
    "to" | "rightarrow" => Some("→")
    "leftarrow" => Some("←")
    "Rightarrow" => Some("⇒")
    "Leftarrow" => Some("⇐")
    "leftrightarrow" => Some("↔")
    "Leftrightarrow" => Some("⇔")
    "dots" | "ldots" => Some("…")
    "cdots" => Some("⋯")
    "vdots" => Some("⋮")
    "{" => Some("{")
    "}" => Some("}")
    "|" => Some("‖")
    _ => None
  }
}

///|
fn big_op_glyph(cmd : String) -> String? {
  match cmd {
    "sum" => Some("∑")
    "prod" => Some("∏")
    "coprod" => Some("∐")
    "int" => Some("∫")
    "iint" => Some("∬")
    "oint" => Some("∮")
    "bigcup" => Some("⋃")
    "bigcap" => Some("⋂")
    "lim" => Some("lim")
    "sup" => Some("sup")
    "inf" => Some("inf")
    "max" => Some("max")
    "min" => Some("min")
    _ => None
  }
}

///|
fn matrix_delims(env : String) -> (String, String) {
  match env {
    "pmatrix" => ("(", ")")
    "bmatrix" => ("[", "]")
    "Bmatrix" => ("{", "}")
    "vmatrix" => ("|", "|")
    "Vmatrix" => ("‖", "‖")
    "cases" => ("{", "")
    _ => ("", "")
  }
}

///|
fn TexParser::read_delim_char(self : TexParser) -> String {
  self.skip_ws()
  match self.peek() {
    None => ""
    Some('.') => {
      self.pos = self.pos + 1
      ""
    }
    Some('\\') => {
      let cmd = self.read_command()
      match tex_symbol_glyph(cmd) {
        Some(g) => g
        None => "\\" + cmd
      }
    }
    Some(c) => {
      self.pos = self.pos + 1
      c.to_string()
    }
  }
}

///|
fn TexParser::parse_group_or_atom(self : TexParser) -> MathNode {
  self.skip_ws()
  match self.peek() {
    None => Row([])
    Some('{') => {
      self.pos = self.pos + 1
      let node = self.parse_seq_until(
        stop_at_brace=true,
        stop_at_right=false,
        stop_at_env="",
      )
      if self.peek() == Some('}') {
        self.pos = self.pos + 1
      }
      node
    }
    _ => self.parse_atom()
  }
}

///|
fn TexParser::parse_bracket_arg(self : TexParser) -> MathNode? {
  self.skip_ws()
  if self.peek() != Some('[') {
    return None
  }
  self.pos = self.pos + 1
  let items : Array[MathNode] = []
  while !self.eof() && self.peek() != Some(']') {
    items.push(self.parse_scripted_atom())
    self.skip_ws()
  }
  if self.peek() == Some(']') {
    self.pos = self.pos + 1
  }
  Some(if items.length() == 1 { items[0] } else { Row(items) })
}

///|
fn TexParser::parse_matrix(self : TexParser, env : String) -> MathNode {
  let (left, right) = matrix_delims(env)
  let rows : Array[Array[MathNode]] = []
  let mut cur_row : Array[MathNode] = []
  let mut cur_cell : Array[MathNode] = []
  let end_tag = "\\end{" + env + "}"
  while !self.eof() {
    self.skip_ws()
    if self.starts_with(end_tag) {
      self.pos = self.pos + end_tag.length()
      break
    }
    if self.starts_with("\\\\") {
      self.pos = self.pos + 2
      cur_row.push(
        if cur_cell.length() == 1 {
          cur_cell[0]
        } else {
          Row(cur_cell)
        },
      )
      rows.push(cur_row)
      cur_row = []
      cur_cell = []
      continue
    }
    if self.peek() == Some('&') {
      self.pos = self.pos + 1
      cur_row.push(
        if cur_cell.length() == 1 {
          cur_cell[0]
        } else {
          Row(cur_cell)
        },
      )
      cur_cell = []
      continue
    }
    cur_cell.push(self.parse_scripted_atom())
  }
  if cur_cell.length() > 0 || cur_row.length() > 0 {
    cur_row.push(
      if cur_cell.length() == 1 {
        cur_cell[0]
      } else {
        Row(cur_cell)
      },
    )
    rows.push(cur_row)
  }
  Matrix(rows~, left~, right~)
}

///|
fn TexParser::parse_atom(self : TexParser) -> MathNode {
  self.skip_ws()
  match self.peek() {
    None => Row([])
    Some('{') => {
      self.pos = self.pos + 1
      let node = self.parse_seq_until(
        stop_at_brace=true,
        stop_at_right=false,
        stop_at_env="",
      )
      if self.peek() == Some('}') {
        self.pos = self.pos + 1
      }
      node
    }
    Some('\\') => {
      let cmd = self.read_command()
      match cmd {
        "frac" | "dfrac" | "tfrac" => {
          let num = self.parse_group_or_atom()
          let den = self.parse_group_or_atom()
          Frac(num~, den~)
        }
        "sqrt" => {
          let idx = self.parse_bracket_arg()
          let body = self.parse_group_or_atom()
          Sqrt(index=idx, body~)
        }
        "left" => {
          let left = self.read_delim_char()
          let body = self.parse_seq_until(
            stop_at_brace=false,
            stop_at_right=true,
            stop_at_env="",
          )
          let mut right = ""
          if self.starts_with("\\right") {
            self.pos = self.pos + 6
            right = self.read_delim_char()
          }
          Delim(left~, right~, body~)
        }
        "begin" => {
          let env = self.read_braced_text()
          self.parse_matrix(env)
        }
        "hat" | "bar" | "vec" | "tilde" | "dot" | "overline" => {
          let body = self.parse_group_or_atom()
          Accent(kind=cmd, body~)
        }
        "text" | "mathrm" | "mathbf" | "mathit" | "operatorname" => {
          let txt = self.read_braced_text()
          Text(txt)
        }
        "," => Space(0.18)
        ";" => Space(0.28)
        ":" => Space(0.22)
        "quad" => Space(1.0)
        "qquad" => Space(2.0)
        " " => Space(0.25)
        _ =>
          match big_op_glyph(cmd) {
            Some(op) => {
              let mut lower : MathNode? = None
              let mut upper : MathNode? = None
              let mut steps = 0
              while steps < 2 {
                self.skip_ws()
                if self.peek() == Some('_') && lower is None {
                  self.pos = self.pos + 1
                  lower = Some(self.parse_group_or_atom())
                } else if self.peek() == Some('^') && upper is None {
                  self.pos = self.pos + 1
                  upper = Some(self.parse_group_or_atom())
                } else {
                  break
                }
                steps = steps + 1
              }
              BigOp(op~, lower~, upper~, body=None)
            }
            None =>
              match tex_symbol_glyph(cmd) {
                Some(g) => Text(g)
                None => Text(cmd)
              }
          }
      }
    }
    Some(c) => {
      self.pos = self.pos + 1
      if c == '+' || c == '-' || c == '=' || c == '<' || c == '>' {
        Op(c.to_string())
      } else {
        Text(c.to_string())
      }
    }
  }
}

///|
fn TexParser::parse_scripted_atom(self : TexParser) -> MathNode {
  let base = self.parse_atom()
  let mut sup : MathNode? = None
  let mut sub : MathNode? = None
  let mut steps = 0
  while steps < 2 {
    self.skip_ws()
    if self.peek() == Some('^') && sup is None {
      self.pos = self.pos + 1
      sup = Some(self.parse_group_or_atom())
    } else if self.peek() == Some('_') && sub is None {
      self.pos = self.pos + 1
      sub = Some(self.parse_group_or_atom())
    } else {
      break
    }
    steps = steps + 1
  }
  match (sup, sub) {
    (None, None) => base
    _ => SupSub(base~, sup~, sub~)
  }
}

///|
fn TexParser::parse_seq_until(
  self : TexParser,
  stop_at_brace~ : Bool,
  stop_at_right~ : Bool,
  stop_at_env~ : String,
) -> MathNode {
  let items : Array[MathNode] = []
  while !self.eof() {
    self.skip_ws()
    match self.peek() {
      None => break
      Some('}') if stop_at_brace => break
      _ => ()
    }
    if stop_at_right && self.starts_with("\\right") {
      break
    }
    if stop_at_env != "" && self.starts_with("\\end{" + stop_at_env + "}") {
      break
    }
    items.push(self.parse_scripted_atom())
  }
  if items.length() == 1 {
    items[0]
  } else {
    Row(items)
  }
}

///|
/// Parse a TeX math expression into a `MathNode` AST.
pub fn parse_tex_math(source : String) -> MathNode {
  let p : TexParser = { chars: source.to_array(), pos: 0, }
  p.parse_seq_until(stop_at_brace=false, stop_at_right=false, stop_at_env="")
}
