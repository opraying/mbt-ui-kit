///|
fn numeric_linear(
  min : Double,
  max : Double,
  step : Double,
) -> @element.NumericRange {
  @element.NumericRange::new(min, max, step, Linear)
}

///|
fn numeric_near(a : Double, b : Double) -> Bool {
  (a - b).abs() < 1.0e-9
}

///|
test "numeric values snap to steps counted from min" {
  let r = numeric_linear(0.0, 100.0, 1.0)
  assert_eq(r.snap(49.4), 49.0)
  assert_eq(r.snap(49.5), 50.0)
  // From `min`, not from 0: 1, 3, 5, ...
  let odd = numeric_linear(1.0, 9.0, 2.0)
  assert_eq(odd.snap(2.2), 3.0)
  assert_eq(odd.snap(1.9), 1.0)
  assert_eq(odd.snap(8.9), 9.0)
  // Decimals of the step only.
  let tenths = numeric_linear(0.0, 1.0, 0.1)
  assert_eq(tenths.snap(0.1 + 0.2), 0.3)
  assert_eq(tenths.snap(0.74), 0.7)
}

///|
test "numeric max is reachable when the last step is shorter" {
  let r = numeric_linear(0.0, 10.0, 3.0)
  assert_eq(r.snap(8.0), 9.0)
  assert_eq(r.snap(9.4), 9.0)
  assert_eq(r.snap(9.6), 10.0)
  assert_eq(r.snap(12.0), 10.0)
}

///|
test "numeric values outside the range are held to it" {
  let r = numeric_linear(-5.0, 5.0, 1.0)
  assert_eq(r.snap(-50.0), -5.0)
  assert_eq(r.snap(0.0 / 0.0), -5.0)
  assert_eq(r.clamp(7.0), 5.0)
  // A max below min is min.
  let flat = numeric_linear(3.0, 1.0, 1.0)
  assert_eq(flat.max(), 3.0)
  assert_eq(flat.fraction(3.0), 0.0)
  // No step: any value in the range.
  let free = numeric_linear(0.0, 1.0, 0.0)
  assert_eq(free.snap(0.123), 0.123)
  assert_eq(free.step(), 0.0)
  assert_eq(numeric_linear(0.0, 1.0, -1.0).step(), 0.0)
}

///|
test "numeric linear scale maps evenly" {
  let r = numeric_linear(0.0, 200.0, 1.0)
  assert_eq(r.fraction(50.0), 0.25)
  assert_eq(r.value_at(0.75), 150.0)
  assert_eq(r.value_at(2.0), 200.0)
}

///|
test "numeric logarithmic scale maps by orders of magnitude" {
  let r = @element.NumericRange::new(1.0, 1000.0, 0.0, Logarithmic)
  assert_true(numeric_near(r.fraction(10.0), 1.0 / 3.0))
  assert_true(numeric_near(r.value_at(2.0 / 3.0), 100.0))
  assert_eq(r.value_at(0.0), 1.0)
  assert_true(numeric_near(r.value_at(1.0), 1000.0))
  // Without a positive min it is linear.
  let zero = @element.NumericRange::new(0.0, 100.0, 1.0, Logarithmic)
  assert_eq(zero.fraction(50.0), 0.5)
  assert_eq(@element.NumericScale::of_text("logarithmic"), Logarithmic)
  assert_eq(@element.NumericScale::of_text("log"), Linear)
}

///|
test "numeric keys move by a step and a page" {
  let r = numeric_linear(0.0, 100.0, 1.0)
  assert_eq(r.step_by(40.0, 1.0), 41.0)
  assert_eq(r.step_by(0.0, -1.0), 0.0)
  assert_eq(r.page(40.0, 1.0), 50.0)
  assert_eq(r.page(95.0, 1.0), 100.0)
  assert_eq(r.page(40.0, -1.0), 30.0)
  // A value off the grid steps onto it first.
  let fives = numeric_linear(0.0, 100.0, 5.0)
  assert_eq(fives.step_by(42.0, 1.0), 45.0)
  assert_eq(fives.step_by(42.0, -1.0), 40.0)
  // A page smaller than a step moves one step.
  let coarse = numeric_linear(0.0, 10.0, 5.0)
  assert_eq(coarse.page(0.0, 1.0), 5.0)
  // No step: a hundredth of the range.
  let free = numeric_linear(0.0, 1.0, 0.0)
  assert_true(numeric_near(free.step_by(0.5, 1.0), 0.51))
}

///|
test "numeric page follows the scale" {
  let r = @element.NumericRange::new(1.0, 1000.0, 1.0, Logarithmic)
  // A tenth of three orders of magnitude: about 2x.
  assert_eq(r.page(10.0, 1.0), 20.0)
}

///|
test "numeric values read with the step's decimals" {
  assert_eq(numeric_linear(0.0, 10.0, 0.5).format(2.5), "2.5")
  assert_eq(numeric_linear(0.0, 10.0, 0.5).format(3.0), "3")
  assert_eq(numeric_linear(0.0, 100.0, 1.0).format(40.0), "40")
  assert_eq(numeric_linear(0.0, 1.0, 0.01).format(0.3), "0.3")
  assert_eq(numeric_linear(-1.0, 1.0, 1.0).format(-0.0), "0")
  assert_eq(numeric_linear(-10.0, 10.0, 0.25).format(-2.75), "-2.75")
}

///|
test "numeric whether a step moves is known without its text" {
  let texts = ["", "-", "0", "0.5", "-3", "9.99", "10", "100", "1e"]
  let bounds : Array[Double?] = [None, Some(0.0), Some(10.0), Some(-5.0)]
  let opt_str = (x : Double?) => {
    match x {
      Some(v) => v.to_string()
      None => "None"
    }
  }
  for text in texts {
    for up in [true, false] {
      for step in [1.0, 0.25, 20.0] {
        for min in bounds {
          for max in bounds {
            assert_eq(
              @element.numeric_can_step_text(text, up, step, min, max),
              @element.numeric_step_text(text, up, step, min, max) is Some(_),
              msg="\{text} up \{up} by \{step} in \{opt_str(min)}..\{opt_str(max)}",
            )
          }
        }
      }
    }
  }
}

///|
test "numeric steps keep the decimals and go the way they are pressed" {
  let up = (t : String, step : Double, min : Double?, max : Double?) => {
    @element.numeric_step_text(t, true, step, min, max)
  }
  let down = (t : String, step : Double, min : Double?, max : Double?) => {
    @element.numeric_step_text(t, false, step, min, max)
  }
  // From an empty text, or one on the way to a number: from 0.
  assert_eq(up("", 1.0, None, None), Some("1"))
  assert_eq(down("", 1.0, None, None), Some("-1"))
  assert_eq(up("-", 1.0, None, None), Some("1"))
  assert_eq(up("1", 1.0, None, None), Some("2"))
  assert_eq(up("-2", 1.0, None, None), Some("-1"))
  // No float noise: 0.1 + 0.2 is 0.3.
  assert_eq(up("0.1", 0.2, None, None), Some("0.3"))
  assert_eq(down("0.3", 0.1, None, None), Some("0.2"))
  // The text's decimals stay.
  assert_eq(up("1.25", 1.0, None, None), Some("2.25"))
  // From empty, into the range both ways.
  assert_eq(up("", 1.0, Some(10.0), None), Some("10"))
  assert_eq(down("", 1.0, Some(10.0), None), Some("10"))
  // Held to the bounds, with the decimals of the text or the bound.
  assert_eq(up("99.5", 1.0, None, Some(100.0)), Some("100.0"))
  assert_eq(down("1000", 1.0, None, Some(100.0)), Some("100"))
  assert_eq(down("1", 1.0, Some(0.25), None), Some("0.25"))
  assert_eq(down("5", 10.0, Some(0.0), None), Some("0"))
  // Nothing at a bound, nor against the way pressed.
  assert_eq(down("10", 1.0, Some(10.0), None), None)
  assert_eq(up("100", 1.0, None, Some(100.0)), None)
  assert_eq(down("5", 1.0, Some(10.0), None), None)
  assert_eq(up("1000", 1.0, None, Some(100.0)), None)
  // No sign on zero.
  assert_eq(up("-0.5", 0.5, None, None), Some("0.0"))
  assert_eq(down("0.3", 0.3, None, None), Some("0.0"))
}

///|
test "numeric number texts take what is on the way to a number" {
  for
    ok in [
      "", "-", "+", ".", "-.", "1.", "-1.", ".5", "-.5", "+1234567.89", "007",
    ] {
    assert_true(@element.is_number_text(ok), msg=ok)
  }
  for
    bad in [
      "+-", "-+", "+-1", "12-3", "1.2.3", "1..", "+1.-", "1e5", "abc", "1 2", "1,5",
    ] {
    assert_false(@element.is_number_text(bad), msg=bad)
  }
  assert_eq(@element.parse_number("1."), Some(1.0))
  assert_eq(@element.parse_number(".5"), Some(0.5))
  assert_eq(@element.parse_number("+3"), Some(3.0))
  assert_eq(@element.parse_number(" 0.3 "), Some(0.3))
  assert_eq(@element.parse_number("-12.75"), Some(-12.75))
  assert_eq(@element.parse_number("-"), None)
  assert_eq(@element.parse_number("."), None)
  assert_eq(@element.parse_number(""), None)
  assert_eq(@element.parse_number("inf"), None)
  assert_eq(@element.parse_number("NaN"), None)
}

///|
test "numeric other keyboards' digits and signs read as ascii" {
  assert_eq(
    @element.normalize_number_text("０１２３４５６７８９"),
    "0123456789",
  )
  assert_eq(@element.normalize_number_text("＋1．5"), "+1.5")
  assert_eq(@element.normalize_number_text("−1.5"), "-1.5")
  assert_eq(@element.normalize_number_text("12。5"), "12.5")
  assert_eq(@element.normalize_number_text("ab 中 1"), "ab 中 1")
  // A decimal comma, while the text has no point.
  assert_eq(@element.normalize_number_text("1,5"), "1.5")
  assert_eq(@element.normalize_number_text("－1，5"), "-1.5")
  assert_eq(@element.normalize_number_text("1,234.5"), "1,234.5")
  assert_eq(@element.normalize_number_text("1,2,3"), "1,2,3")
}

///|
test "numeric values read as their shortest text" {
  assert_eq(@element.number_text(0.3), "0.3")
  assert_eq(@element.number_text(12.0), "12")
  assert_eq(@element.number_text(-0.0), "0")
  assert_eq(@element.number_text(-2.5), "-2.5")
  assert_eq(@element.numeric_clamp_to(5.0, Some(10.0), None), 10.0)
  assert_eq(@element.numeric_clamp_to(500.0, None, Some(100.0)), 100.0)
  assert_eq(@element.numeric_clamp_to(50.0, None, None), 50.0)
  assert_eq(@element.numeric_steps(0.3, 10.0), 3.0)
  assert_eq(@element.numeric_steps(0.01, 10.0), 0.1)
  assert_eq(@element.numeric_steps(5.0, 10.0), 50.0)
  assert_eq(@element.numeric_offset(0.1, 0.2), 0.3)
  assert_eq(@element.numeric_offset(0.15, -0.1), 0.05)
  assert_eq(@element.numeric_decimals(0.25), 2)
}
