///|
fn[Msg] dump_icon_vnode(
  vn : @Ui.ViewNode[Msg, @Ui.NoEnv],
  sb : StringBuilder,
) -> Unit {
  fn walk(n : @Ui.VNode[Msg]) -> Unit {
    match n {
      Element(tag~, props~, children~, ..) => {
        sb.write_string("tag:" + tag + "\n")
        for p in props {
          match p.1 {
            Str(s) => sb.write_string("prop:" + p.0 + "=" + s + "\n")
            Bytes(bs) =>
              sb.write_string(
                "prop:" + p.0 + "=bytes(" + bs.length().to_string() + ")\n",
              )
            _ => ()
          }
        }
        for c in children {
          walk(c)
        }
      }
      _ => ()
    }
  }
  walk(vn.to_vnode())
}

///|
test "UiKitIcons icon_view and icon_by_name render HDB1 canvas" {
  let sb = StringBuilder()
  let icon : @Ui.ViewNode[Unit, @Ui.NoEnv] = @icons.icon_by_name(
    "search",
    size=20.0,
    prefer_native_symbol=true,
  )
  dump_icon_vnode(icon, sb)
  let snap = sb.to_string()
  assert_true(snap.contains("ui:custom:canvas"))
  assert_true(snap.contains("prop:batch=bytes("))
  assert_true(snap.contains("iconName=search"))
  let _ : @Ui.ViewNode[Unit, @Ui.NoEnv] = @icons.icon_view(
    @icons.IconId::Check,
    size=16.0,
  )
  assert_eq(@icons.icon_bag_def().spec().js_name, "Icon")
}

///|
test "the kit draws the icons of items from this set" {
  let icon : (String) -> @Ui.ViewNode[Unit, @Ui.NoEnv]? = fn(name) {
    @UiKitAuthoring.item_icon(name)
  }
  assert_true(icon("mail") is Some(_))
  assert_true(icon("pencil") is Some(_))
  assert_true(icon("") is None)
  assert_true(icon("no-such-icon") is None)
}
