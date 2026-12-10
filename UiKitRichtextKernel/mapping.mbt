///|
/// Position mapping (`StepMap`, `Mapping`, `MapResult`).
const DEL_BEFORE : Int32 = 1

///|
const DEL_AFTER : Int32 = 2

///|
const DEL_ACROSS : Int32 = 4

///|
const DEL_SIDE : Int32 = 8

///|
#derive(Eq, Debug)
pub(all) struct MapResult {
  pos : Int32
  deleted : Bool
  deleted_before : Bool
  deleted_after : Bool
  deleted_across : Bool
  del_info : Int32
  recover : (Int32, Int32)?
}

///|
fn MapResult::make(
  pos : Int32,
  del_info : Int32,
  recover : (Int32, Int32)?,
) -> MapResult {
  {
    pos,
    deleted: (del_info & DEL_SIDE) != 0,
    deleted_before: (del_info & (DEL_BEFORE | DEL_ACROSS)) != 0,
    deleted_after: (del_info & (DEL_AFTER | DEL_ACROSS)) != 0,
    deleted_across: (del_info & DEL_ACROSS) != 0,
    del_info,
    recover,
  }
}

///|
#derive(Eq, Debug)
pub(all) struct StepMap {
  ranges : Array[Int32] // [start, old_size, new_size, ...]
  inverted : Bool
}

///|
pub fn StepMap::empty() -> StepMap {
  { ranges: [], inverted: false, }
}

///|
pub fn StepMap::new(ranges : Array[Int32], inverted~ : Bool = false) -> StepMap {
  { ranges, inverted, }
}

///|
pub fn StepMap::offset(n : Int32) -> StepMap {
  if n == 0 {
    StepMap::empty()
  } else if n < 0 {
    StepMap::new([0, -n, 0])
  } else {
    StepMap::new([0, 0, n])
  }
}

///|
pub fn StepMap::invert(self : StepMap) -> StepMap {
  { ranges: self.ranges, inverted: !self.inverted, }
}

///|
fn StepMap::recover(self : StepMap, rec : (Int32, Int32)) -> Int32 {
  let (index, offset) = rec
  let mut diff = 0
  if !self.inverted {
    let mut i = 0
    while i < index {
      diff = diff + self.ranges[i * 3 + 2] - self.ranges[i * 3 + 1]
      i = i + 1
    }
  }
  self.ranges[index * 3] + diff + offset
}

///|
pub fn StepMap::map_result(
  self : StepMap,
  pos : Int32,
  assoc~ : Int32 = 1,
) -> MapResult {
  let mut diff = 0
  let old_index = if self.inverted { 2 } else { 1 }
  let new_index = if self.inverted { 1 } else { 2 }
  let mut i = 0
  while i < self.ranges.length() {
    let start = self.ranges[i] - (if self.inverted { diff } else { 0 })
    if start > pos {
      break
    }
    let old_size = self.ranges[i + old_index]
    let new_size = self.ranges[i + new_index]
    let end = start + old_size
    if pos <= end {
      let side = if old_size == 0 {
        assoc
      } else if pos == start {
        -1
      } else if pos == end {
        1
      } else {
        assoc
      }
      let result = start + diff + (if side < 0 { 0 } else { new_size })
      let edge = if assoc < 0 { start } else { end }
      let recover = if pos == edge { None } else { Some((i / 3, pos - start)) }
      let mut del = 0
      if old_size != 0 {
        del = del |
          (if pos == start {
            DEL_AFTER
          } else if pos == end {
            DEL_BEFORE
          } else {
            DEL_ACROSS
          })
        if (if assoc < 0 { pos != start } else { pos != end }) {
          del = del | DEL_SIDE
        }
      }
      return MapResult::make(result, del, recover)
    }
    diff = diff + new_size - old_size
    i = i + 3
  }
  MapResult::make(pos + diff, 0, None)
}

///|
pub fn StepMap::map(self : StepMap, pos : Int32, assoc~ : Int32 = 1) -> Int32 {
  self.map_result(pos, assoc~).pos
}

///|
/// Sequence of `StepMap`s with optional mirror pairs for undo/redo recovery.
#derive(Eq, Debug)
pub(all) struct Mapping {
  maps : Array[StepMap]
  mirrors : Array[(Int32, Int32)] // (map_index, mirror_index)
  from : Int32
  mut to : Int32
}

///|
pub fn Mapping::new() -> Mapping {
  { maps: [], mirrors: [], from: 0, to: 0, }
}

///|
pub fn Mapping::from_maps(maps : Array[StepMap]) -> Mapping {
  { maps, mirrors: [], from: 0, to: maps.length(), }
}

///|
pub fn Mapping::append_map(
  self : Mapping,
  map : StepMap,
  mirrors? : Int32,
) -> Unit {
  let idx = self.maps.length()
  self.maps.push(map)
  self.to = self.maps.length()
  match mirrors {
    Some(m) => {
      self.mirrors.push((idx, m))
      self.mirrors.push((m, idx))
    }
    None => ()
  }
}

///|
pub fn Mapping::append_mapping(self : Mapping, other : Mapping) -> Unit {
  let base = self.maps.length()
  let mut i = other.from
  while i < other.to {
    let mut mirror : Int32? = None
    for pair in other.mirrors {
      if pair.0 == i && pair.1 < i {
        mirror = Some(base + (pair.1 - other.from))
        break
      }
    }
    self.append_map(other.maps[i], mirrors?=mirror)
    i = i + 1
  }
}

///|
fn Mapping::get_mirror(self : Mapping, n : Int32) -> Int32? {
  for pair in self.mirrors {
    if pair.0 == n {
      return Some(pair.1)
    }
  }
  None
}

///|
pub fn Mapping::invert(self : Mapping) -> Mapping {
  let out = Mapping::new()
  let mut i = self.to - 1
  while i >= self.from {
    out.append_map(self.maps[i].invert())
    i = i - 1
  }
  out
}

///|
pub fn Mapping::slice(
  self : Mapping,
  from~ : Int32 = 0,
  to? : Int32,
) -> Mapping {
  let end = match to {
    Some(t) => t
    None => self.to
  }
  { maps: self.maps, mirrors: self.mirrors, from, to: end, }
}

///|
pub fn Mapping::map_result(
  self : Mapping,
  pos : Int32,
  assoc~ : Int32 = 1,
) -> MapResult {
  let mut cur = pos
  let mut del_info = 0
  let mut i = self.from
  while i < self.to {
    let res = self.maps[i].map_result(cur, assoc~)
    match res.recover {
      Some(rec) =>
        match self.get_mirror(i) {
          Some(m) if m > i && m < self.to => {
            i = m
            cur = self.maps[m].recover(rec)
            i = i + 1
            continue
          }
          _ => ()
        }
      None => ()
    }
    del_info = del_info | res.del_info
    cur = res.pos
    i = i + 1
  }
  MapResult::make(cur, del_info, None)
}

///|
pub fn Mapping::map(self : Mapping, pos : Int32, assoc~ : Int32 = 1) -> Int32 {
  self.map_result(pos, assoc~).pos
}
