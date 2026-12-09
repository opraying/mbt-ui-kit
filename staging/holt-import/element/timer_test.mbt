///|
test "a timeout runs once at its deadline" {
  let cx = @element.Scope::new()
  let hits : Ref[Int32] = { val: 0, }
  let t = cx.set_timeout(100.0, () => hits.val += 1)
  assert_eq(cx.host.timers.wait_ms(0.0), Some(100.0))
  ignore(cx.host.timers.tick(99.0))
  assert_eq(hits.val, 0)
  assert_true(t.pending())
  ignore(cx.host.timers.tick(100.0))
  assert_eq(hits.val, 1)
  assert_false(t.pending())
  ignore(cx.host.timers.tick(500.0))
  assert_eq(hits.val, 1)
  assert_eq(cx.host.timers.wait_ms(500.0), None)
}

///|
test "an interval repeats without piling up late runs" {
  let cx = @element.Scope::new()
  let hits : Ref[Int32] = { val: 0, }
  let t = cx.set_interval(50.0, () => hits.val += 1)
  ignore(cx.host.timers.tick(50.0))
  ignore(cx.host.timers.tick(100.0))
  assert_eq(hits.val, 2)
  // A long stall runs it once, then the period counts from now.
  ignore(cx.host.timers.tick(1000.0))
  assert_eq(hits.val, 3)
  assert_eq(cx.host.timers.wait_ms(1000.0), Some(50.0))
  t.cancel()
  ignore(cx.host.timers.tick(2000.0))
  assert_eq(hits.val, 3)
  assert_eq(cx.host.timers.pending(), 0)
}

///|
test "disposing the owner that started a timer cancels it" {
  let g = @reactive.Graph::new()
  let hits : Ref[Int32] = { val: 0, }
  let (owner, cx) = g.root(() => {
    let cx = @element.Scope::new(graph=g)
    ignore(cx.set_timeout(10.0, () => hits.val += 1))
    cx
  })
  owner.dispose()
  ignore(cx.host.timers.tick(10.0))
  assert_eq(hits.val, 0)
}

///|
test "a timer started from a listener belongs to the scope's instance" {
  let g = @reactive.Graph::new()
  let hits : Ref[Int32] = { val: 0, }
  let (owner, cx) = g.root(() => @element.Scope::new(graph=g))
  // Outside any owner, as a press listener runs.
  ignore(cx.set_timeout(10.0, () => hits.val += 1))
  owner.dispose()
  ignore(cx.host.timers.tick(10.0))
  assert_eq(hits.val, 0)
}

///|
test "a timer's writes are batched and timers it starts wait a tick" {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let a = g.signal(0)
  let b = g.signal(0)
  let seen : Array[(Int32, Int32)] = []
  ignore(g.render_effect(() => seen.push((a.get(), b.get()))))
  ignore(
    cx.set_timeout(0.0, () => {
      ignore(a.set(1))
      ignore(b.set(1))
      ignore(cx.set_timeout(0.0, () => ignore(a.set(2))))
    }),
  )
  assert_eq(cx.host.timers.tick(0.0), 1)
  assert_eq(seen, [(0, 0), (1, 1)])
  assert_eq(cx.host.timers.tick(0.0), 1)
  assert_eq(seen, [(0, 0), (1, 1), (2, 1)])
}

///|
test "the book counts a new timer from its clock, not the last tick" {
  let cx = @element.Scope::new()
  let now : Ref[Double] = { val: 0.0, }
  cx.host.timers.set_clock(() => now.val)
  now.val = 5000.0
  ignore(cx.set_timeout(100.0, () => ()))
  assert_eq(cx.host.timers.wait_ms(5000.0), Some(100.0))
  assert_eq(cx.now_ms(), 5000.0)
}

///|
test "frame, flush and answer jobs run once at their point of the host's turn" {
  let cx = @element.Scope::new()
  let book = cx.host.timers
  let log : Array[String] = []
  ignore(cx.next_frame(() => log.push("frame")))
  ignore(cx.after_flush(() => log.push("flush")))
  let answer = cx.after_answer(() => log.push("answer"))
  assert_true(book.jobs_pending())
  assert_eq(book.run_flush_jobs(), 1)
  assert_eq(log, ["flush"])
  // An answer job waits for its events to reach the guest.
  assert_eq(book.run_answer_jobs(), 0)
  book.arm_answer_jobs()
  assert_true(answer.pending())
  assert_eq(book.run_answer_jobs(), 1)
  assert_false(answer.pending())
  assert_eq(book.run_frame_jobs(), 1)
  assert_eq(log, ["flush", "answer", "frame"])
  assert_eq(book.run_frame_jobs(), 0)
  assert_false(book.jobs_pending())
  // A job a job queues waits for the next frame.
  ignore(cx.next_frame(() => ignore(cx.next_frame(() => log.push("again")))))
  assert_eq(book.run_frame_jobs(), 1)
  assert_eq(book.run_frame_jobs(), 1)
  assert_eq(log.last(), Some("again"))
}

///|
test "a cancelled job or one whose owner went does not run" {
  let g = @reactive.Graph::new()
  let hits : Ref[Int32] = { val: 0, }
  let (owner, cx) = g.root(() => {
    let cx = @element.Scope::new(graph=g)
    ignore(cx.next_frame(() => hits.val += 1))
    cx
  })
  let t = cx.after_flush(() => hits.val += 1)
  t.cancel()
  owner.dispose()
  assert_eq(cx.host.timers.run_frame_jobs(), 0)
  assert_eq(cx.host.timers.run_flush_jobs(), 0)
  assert_eq(hits.val, 0)
}
