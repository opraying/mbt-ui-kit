///|
test "surface dispose retires owners and rejects reentrant mounting and allocator capture" {
  let s = match ComponentSurface::with_button() {
    Ok(s) => s
    Err(e) => abort(e)
  }
  assert_true(s.create(123, "Button") is Ok(_))
  let inst = match s.nodes.get(123) {
    Some(i) => i
    None => abort("instance")
  }
  let calls : Ref[Int32] = { val: 0, }
  let rejected : Ref[Bool] = { val: false, }
  s.registry.graph.run_with_owner(inst.owner, () => {
    s.registry.graph.on_cleanup(() => {
      calls.val += 1
      s.dispose()
      s.set_alloc(() => 999)
      rejected.val = s.create(124, "Button") is Err(_)
    })
  })
  s.dispose()
  s.dispose()
  assert_eq(calls.val, 1)
  assert_true(rejected.val)
  assert_eq(s.nodes.length(), 0)
  assert_false(inst.is_live())
  assert_true(s.alloc is None)
  assert_eq(s.take_ops().length(), 0)
}
