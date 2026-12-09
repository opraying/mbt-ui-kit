///|
fn register_table_parts(reg : @element.Registry) -> Unit {
  ignore(@element.Table::register(reg))
  ignore(@element.TableHeader::register(reg))
  ignore(@element.TableBody::register(reg))
  ignore(@element.TableFooter::register(reg))
  ignore(@element.TableRow::register(reg))
  ignore(@element.TableHead::register(reg))
  ignore(@element.TableCell::register(reg))
  ignore(@element.TableCaption::register(reg))
}

///|
fn create_mounted(
  reg : @element.Registry,
  name : String,
  id : Int32,
) -> @element.Instance raise {
  match reg.create(name) {
    Err(e) => fail(e)
    Ok(inst) => {
      inst.mount({ alloc: () => id + 1, emit: _ => (), }, id~)
      inst
    }
  }
}

///|
test "table part Table creates table role and children slot" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "Table", 1)
  assert_eq(inst.element.role, @core.AX_ROLE_TABLE)
  assert_true(inst.slot("children") is Some(_))
  match inst.set_prop("accessibilityLabel", Some(@element.String("Scores"))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
}

///|
test "table part TableHeader creates row group role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableHeader", 2)
  assert_eq(inst.element.role, @core.AX_ROLE_ROW_GROUP)
  assert_true(inst.slot("children") is Some(_))
}

///|
test "table part TableBody creates row group role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableBody", 3)
  assert_eq(inst.element.role, @core.AX_ROLE_ROW_GROUP)
  assert_true(inst.slot("children") is Some(_))
}

///|
test "table part TableFooter creates row group role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableFooter", 4)
  assert_eq(inst.element.role, @core.AX_ROLE_ROW_GROUP)
  assert_true(inst.slot("children") is Some(_))
}

///|
test "table part TableRow creates row role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableRow", 5)
  assert_eq(inst.element.role, @core.AX_ROLE_ROW)
  assert_true(inst.slot("children") is Some(_))
}

///|
test "table part TableHead creates column header role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableHead", 6)
  assert_eq(inst.element.role, @core.AX_ROLE_COLUMN_HEADER)
  assert_true(inst.slot("children") is Some(_))
}

///|
test "table part TableCell creates cell role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableCell", 7)
  assert_eq(inst.element.role, @core.AX_ROLE_CELL)
  assert_true(inst.slot("children") is Some(_))
}

///|
test "table part TableCaption creates none role" {
  let reg = @element.Registry::new()
  register_table_parts(reg)
  let inst = create_mounted(reg, "TableCaption", 8)
  assert_eq(inst.element.role, @core.AX_ROLE_NONE)
  assert_true(inst.slot("children") is Some(_))
}
