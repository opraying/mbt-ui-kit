///|
/// Keyed rows for a dynamic region: the region follows a
/// list of items, keeps the row of every key that stays (its bindings
/// state and host view), moves rows whose order changed, deletes rows whose
/// key went, and builds rows for new keys. Each row runs under its own root
/// owner, so rebuilding the list does not tear down the rows that stay.

///|
/// Replaces the rows with `next`, keeping the mounted rows that are in it
/// (by identity): removed rows are unmounted and deleted, new rows created,
/// and kept rows moved only when their order changed (the fewest moves, by
/// a longest increasing run of their old positions).
pub fn Region::reconcile(self : Region, next : Array[Element]) -> Unit {
  let s = match self.sink {
    Some(s) => s
    None => {
      self.rows = next
      return
    }
  }
  let old = self.rows
  if next.is_empty() {
    for el in old {
      el.unmount()
      (s.emit)(Delete(id=el.id))
    }
    self.rows = next
    return
  }
  if old.is_empty() {
    self.rows = next
    let end_b : Int32 = self.end_before()
    for el in next {
      self.mount_row_before(s, el, end_b)
    }
    return
  }
  // Old position of each mounted row, by host id.
  let old_at : Map[Int32, Int32] = Map([])
  for i, el in old {
    if el.id > 0 {
      old_at[el.id] = i
    }
  }
  // For each next row: its old position, or -1 when it is new.
  let from : Array[Int32] = []
  let kept : Map[Int32, Bool] = Map([])
  for el in next {
    match old_at.get(el.id) {
      Some(i) if el.id > 0 && physical_equal(old[i], el) => {
        from.push(i)
        kept[el.id] = true
      }
      _ => from.push(-1)
    }
  }
  for el in old {
    if !kept.contains(el.id) {
      el.unmount()
      (s.emit)(Delete(id=el.id))
    }
  }
  let stay = region_stable_rows(from)
  self.rows = next
  let mut before : Int32 = self.end_before()
  for i = next.length() - 1; i >= 0; i = i - 1 {
    let el = next[i]
    if from[i] < 0 {
      self.mount_row_before(s, el, before)
    } else if !stay[i] {
      (s.emit)(Insert(parent=self.parent_id, child=el.id, before~))
    }
    before = el.id
  }
}

///|
fn Region::mount_row_before(
  self : Region,
  s : MountSink,
  row : Element,
  before : Int32,
) -> Unit {
  let cid = (s.alloc)()
  (s.emit)(Create(id=cid, kind=row.kind))
  let slots = match self.slots {
    Some(m) => m
    None => abort("region is not mounted")
  }
  let on_ax = self.on_ax
  row.mount(s, id=cid, slots, on_ax?, part=true)
  (s.emit)(Insert(parent=self.parent_id, child=cid, before~))
}

///|
/// Which kept rows stay where they are: a longest run of increasing old
/// positions (`from[i] >= 0`). The other kept rows move.
fn region_stable_rows(from : Array[Int32]) -> Array[Bool] {
  @reactive.longest_increasing_subsequence(from)
}

///|
priv struct EachRow[T] {
  key : String
  el : Element
  owner : @reactive.Owner
  item : @reactive.Signal[T]
  index : @reactive.Signal[Int32]
}

///|
/// The region follows `items`: one row per distinct `key`, built by `row`
/// from the item and its index (both tracked: a kept row sees a changed
/// item or a new position through them, and is not rebuilt). A later
/// duplicate key is skipped. Rows go when their key goes and all go when
/// the owner that called `each` (the instance) is disposed.
pub fn[T : Eq] Region::each(
  self : Region,
  cx : Scope,
  items : () -> Array[T],
  key~ : (T) -> String,
  row~ : (() -> T, () -> Int32) -> Element,
) -> Unit {
  let g = cx.graph
  let base = match g.current_owner() {
    Some(o) => Some(o)
    None => cx.owner
  }
  let live : Map[String, EachRow[T]] = Map([])
  let drop_all = () => {
    for _, r in live {
      r.owner.dispose()
    }
    live.clear()
  }
  let install = () => {
    g.on_cleanup(drop_all)
    ignore(
      g.render_effect(() => {
        let list = items()
        g.untrack(() => {
          g.batch(() => {
            let seen : Map[String, Bool] = Map([])
            let next : Array[EachRow[T]] = []
            for it in list {
              let k = key(it)
              if seen.contains(k) {
                continue
              }
              seen[k] = true
              let idx = next.length()
              match live.get(k) {
                Some(r) => {
                  ignore(r.item.set(it))
                  ignore(r.index.set(idx))
                  next.push(r)
                }
                None => {
                  let make = () => {
                    g.root(() => {
                      let item = g.signal(it)
                      let index = g.signal(idx)
                      let el = row(() => item.get(), () => index.get())
                      (item, index, el)
                    })
                  }
                  let (owner, (item, index, el)) = match base {
                    Some(o) => g.run_with_owner(o, make)
                    None => make()
                  }
                  next.push({ key: k, el, owner, item, index, })
                }
              }
            }
            for k, r in live {
              if !seen.contains(k) {
                r.owner.dispose()
              }
            }
            live.clear()
            for r in next {
              live[r.key] = r
            }
            self.reconcile(next.map(r => r.el))
          })
        })
      }),
    )
  }
  match (g.current_owner(), base) {
    (None, Some(o)) => g.run_with_owner(o, install)
    _ => install()
  }
}
