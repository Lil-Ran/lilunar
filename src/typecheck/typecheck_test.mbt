///|
test "TypeCheck Normal Type Test" {
  let ctx = Context::new()
  let code =
    #|Unit Int Bool Double
    #|(Int, Bool) Array[Int]
    #|Array[(Int, Double)]
    #|(Int, Bool) -> Double
  let tokens = @parser.tokenize(code)
  let (t, tok_view) = @parser.parse_type(tokens)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Unit)
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Int)
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Bool)
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Double)
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Tuple([t1, t2]) && t1 is Int && t2 is Bool)
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Array(t1) && t1 is Int)
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(
    t.kind is Array(t1) && t1 is Tuple([t2, t3]) && t2 is Int && t3 is Double,
  )
  let (t, _) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(
    t.kind is Function([t1, t2], t3) && t1 is Int && t2 is Bool && t3 is Double,
  )
}

///|
test "TypeCheck Defined Type Test" {
  let ctx = Context::new()
  ctx.struct_defs.set("Point", { name: "Point", fields: [] })
  ctx.struct_defs.set("Circle", { name: "Circle", fields: [] })
  ctx.struct_defs.set("Rectangle", { name: "Rectangle", fields: [] })
  // Note: No Triangle
  let code =
    #|Point Circle Rectangle Triangle
    #|Array[Point] (Point, Circle)
    #|(Rectangle, Point) -> Circle
    #|Array[Triangle]
  let tokens = @parser.tokenize(code)
  let (t, tok_view) = @parser.parse_type(tokens)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Struct("Point"))
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Struct("Circle"))
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Struct("Rectangle"))
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = try? ctx.check_parser_type(t)
  assert_true(t is Err(_)) // Triangle is not defined
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(t.kind is Array(t1) && t1 is Struct("Point"))
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(
    t.kind is Tuple([t1, t2]) && t1 is Struct("Point") && t2 is Struct("Circle"),
  )
  let (t, tok_view) = @parser.parse_type(tok_view)
  let t = ctx.check_parser_type(t)
  assert_true(
    t.kind is Function([t1, t2], t3) &&
    t1 is Struct("Rectangle") &&
    t2 is Struct("Point") &&
    t3 is Struct("Circle"),
  )
  let (t, _) = @parser.parse_type(tok_view)
  let t = try? ctx.check_parser_type(t)
  assert_true(t is Err(_)) // Triangle is not defined
}

///|
test "Struct Definition Typecheck" {
  let code =
    #|struct Point { x: Int; y: Int; }
    #|struct Queue { data: Array[Int]; front: Int; back: Int; }
  let tokens = @parser.tokenize(code)
  let ctx = Context::new()
  // Parse
  let (struct_def, tok_view) = @parser.parse_struct_decl(tokens[:])
  // Typecheck for `struct Point { x: Int; y: Int }`
  let struct_def = ctx.check_struct_def(struct_def)
  assert_true(struct_def.name is "Point")
  assert_true(struct_def.fields.length() is 2)
  assert_true(
    struct_def.fields is [f1, f2] &&
    f1 is { name: "x", ty: { kind: Int, mutable: false } } &&
    f2 is { name: "y", ty: { kind: Int, mutable: false } },
  )
  // Typecheck for `struct Queue { data: Array[Int]; front: Int; back: Int }`
  let (struct_def, _) = @parser.parse_struct_decl(tok_view)
  let struct_def = ctx.check_struct_def(struct_def)
  assert_true(struct_def.name is "Queue")
  assert_true(struct_def.fields.length() is 3)
  assert_true(
    struct_def.fields is [f1, f2, f3] &&
    f1 is { name: "data", ty: { kind: Array(Int), mutable: false } } &&
    f2 is { name: "front", ty: { kind: Int, mutable: false } } &&
    f3 is { name: "back", ty: { kind: Int, mutable: false } },
  )
}

///|
test "Type Var Test - 1" {
  let ctx = Context::new()
  ctx.type_vars.set(0, TypeVar(0))
  ctx.type_vars.set(1, TypeVar(1))
  ctx.type_vars.set(2, TypeVar(2))
  ctx.type_vars.set(3, TypeVar(3))
  // TVar(0) = Double
  let t1 = ctx.is_type_compatible(TypeVar(0), Double)
  assert_true(t1 is true)
  assert_true(ctx.type_vars.get(0).unwrap() is Double)
  // TVar(1) = TVar(0)
  let t2 = ctx.is_type_compatible(TypeVar(1), TypeVar(0))
  assert_true(t2 is true)
  assert_true(ctx.type_vars.get(1).unwrap() is Double)
  // TVar(2) = TVar(3)
  let t3 = ctx.is_type_compatible(TypeVar(2), TypeVar(3))
  assert_true(t3 is true)
  // TVAr(3) = Int, therefore TVar(2) = Int
  let t4 = ctx.is_type_compatible(TypeVar(3), Int)
  assert_true(t4 is true)
  assert_true(ctx.type_vars.get(2).unwrap() is Int)
  assert_true(ctx.type_vars.get(3).unwrap() is Int)
  let t5 = ctx.is_type_compatible(TypeVar(2), Double)
  assert_true(t5 is false)
}

///|
///
/// 0 == 1 == 2 == 3
/// 2 == (Double, Int)
///
/// 0, 1, 2, 3 should all resolve to (Double, Int)
test "Type Var Test - 2" {
  let ctx = Context::new()
  ctx.type_vars.set(0, TypeVar(0))
  ctx.type_vars.set(1, TypeVar(1))
  ctx.type_vars.set(2, TypeVar(2))
  ctx.type_vars.set(3, TypeVar(3))
  //
  let _ = ctx.is_type_compatible(TypeVar(0), TypeVar(1))
  let _ = ctx.is_type_compatible(TypeVar(1), TypeVar(2))
  let _ = ctx.is_type_compatible(TypeVar(2), TypeVar(3))
  let _ = ctx.is_type_compatible(TypeVar(3), TypeVar(0))
  let _ = ctx.is_type_compatible(TypeVar(2), Tuple([Double, Int]))
  let t0 = ctx.type_vars.get(0).unwrap()
  let t1 = ctx.type_vars.get(1).unwrap()
  let t2 = ctx.type_vars.get(2).unwrap()
  let t3 = ctx.type_vars.get(3).unwrap()
  assert_true(t0 is Tuple([Double, Int]))
  assert_true(t1 is Tuple([Double, Int]))
  assert_true(t2 is Tuple([Double, Int]))
  assert_true(t3 is Tuple([Double, Int]))
}

///|
test "Simple Atom Expression Type Check" {
  let code = "42 3.14 true x y"
  let ctx = Context::new()
  ctx.type_env.set("x", { kind: Double, mutable: false })
  ctx.type_env.set("y", { kind: Bool, mutable: false })
  // Parse
  let tokens = @parser.tokenize(code)
  // Type of 42
  let (a, tok_view) = @parser.parse_expr(tokens[:])
  let a = ctx.check_atom_expr(a)
  assert_true(a.ty is Int)
  // Type of 3.14
  let (a, tok_view) = @parser.parse_expr(tok_view)
  let a = ctx.check_atom_expr(a)
  assert_true(a.ty is Double)
  // Type of true
  let (a, tok_view) = @parser.parse_expr(tok_view)
  let a = ctx.check_atom_expr(a)
  assert_true(a.ty is Bool)
  // Type of x
  let (a, tok_view) = @parser.parse_expr(tok_view)
  let a = ctx.check_atom_expr(a)
  assert_true(a.ty is Double)
  // Type of y
  let (a, _) = @parser.parse_expr(tok_view)
  let a = ctx.check_atom_expr(a)
  assert_true(a.ty is Bool)
}

///|
test "Simple Apply Expression Type Check" {
  let code =
    #|42 3.14 true x y
  let ctx = Context::new()
  ctx.type_env.set("x", { kind: Double, mutable: false })
  ctx.type_env.set("y", { kind: Bool, mutable: false })
  // Parse
  let tokens = @parser.tokenize(code)
  // Type of 42
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tokens[:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Int)
  // Type of 3.14
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view)
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Double)
  // Type of true
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view)
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Bool)
  // Type of x
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view)
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Double)
  // Type of y
  let (a, _) = @parser.parse_get_or_apply_level_expr(tok_view)
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Bool)
}

///|
test "Simple Expression Type Check" {
  let code =
    #|42 ; 3.14 ; true ;
    #|!true ; !false ; !x ;
    #|-42 ; -3.14 ; -y ;
    #|1 + 3; 4 - 5 ; 6 * 7; 8.0 / 2.0; 9 % 4;
    #|1 > 2; 42.0 >= y; x == true ;
  let ctx = Context::new()
  ctx.type_env.set("x", { kind: Bool, mutable: false })
  ctx.type_env.set("y", { kind: Double, mutable: false })
  // Parse
  let tokens = @parser.tokenize(code)
  // Type of 42
  let (a, tok_view) = @parser.parse_expr(tokens[:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of 3.14
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Double)
  // Type of true
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  // Type of !true
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  // Type of !false
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  // Type of !x
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  // Type of -42
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of -3.14
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Double)
  // Type of -y
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Double)
  // Type of 1 + 3
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of 4 - 5
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of 6 * 7
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of 8.0 / 2.0
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Double)
  // Type of 9 % 4
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  //// Type of 1 > 2
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  //// Type of 42 == y
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  //// Type of x == true
  let (a, _) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
}

///|
test "Atom Expression Type Check" {
  let code =
    #|[1, 2+3, 3+4+5, 6*7+8] (1+3, !y) Array::make(5, 0) []
  let ctx = Context::new()
  ctx.type_env.set("x", { kind: Double, mutable: false })
  ctx.type_env.set("y", { kind: Bool, mutable: false })
  // Parse
  let tokens = @parser.tokenize(code)
  // Type of [1, 2+3, 3+4+5, 6*7+8]
  let (a, tok_view) = @parser.parse_value_level_expr(tokens[:])
  let a = ctx.check_atom_expr(a)
  assert_true(a.ty is Array(Int))
  // Type of (1+3, !y)
  let (b, tok_view) = @parser.parse_value_level_expr(tok_view)
  let b = ctx.check_atom_expr(b)
  assert_true(b.ty is Tuple([Int, Bool]))
  // Type of Array::make(5, 0)
  let (c, tok_view) = @parser.parse_value_level_expr(tok_view)
  let c = ctx.check_atom_expr(c)
  assert_true(c.ty is Array(Int))
  // Type of []
  let (d, _) = @parser.parse_value_level_expr(tok_view)
  let d = ctx.check_atom_expr(d)
  assert_true(d.ty is Array(TypeVar(_)))
}

///|
test "Apply Expression Type Check" {
  let code =
    #|arr[3] ; fact(5) ;
    #|mat[3][4] ; sum(arr); max(x, y);
    #|arr.push(10); mat.length();
  let ctx = Context::new()
  ctx.type_env.set("arr", { kind: Array(Int), mutable: false })
  ctx.type_env.set("mat", { kind: Array(Array(Int)), mutable: false })
  ctx.type_env.set("fact", { kind: Function([Int], Int), mutable: false })
  ctx.type_env.set("sum", { kind: Function([Array(Int)], Int), mutable: false })
  // Note: max is local function without type annotations
  // like: fn max(a, b) { ... }
  ctx.type_env.set("max", {
    kind: Function([TypeVar(0), TypeVar(0)], TypeVar(0)),
    mutable: false,
  })
  ctx.type_env.set("x", { kind: Double, mutable: true })
  ctx.type_env.set("y", { kind: Double, mutable: true })
  ctx.type_vars.set(0, TypeVar(0))
  // Parse
  let tokens = @parser.tokenize(code)
  // Type of arr[3]
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tokens[:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Int)
  // Type of fact(5)
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view[1:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Int)
  // Type of mat[3][4]
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view[1:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Int)
  // Type of sum(arr)
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view[1:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Int)
  // Type of max(x, y)
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view[1:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Double)
  // Type of arr.push(10)
  let (a, tok_view) = @parser.parse_get_or_apply_level_expr(tok_view[1:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Unit)
  // Type of mat.length()
  let (a, _) = @parser.parse_get_or_apply_level_expr(tok_view[1:])
  let a = ctx.check_apply_expr(a)
  assert_true(a.ty is Int)
}

///|
test "Let Mut Stmt Type Check" {
  let code =
    #|let mut x : Double = 42.0;
    #|let mut y = 10;
    #|let mut z = [];
    #|let _ = z.push(3.14);
    #|let _ = z.push(false); // Should fail
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  // Type check for `let mut x : Double = 42.0;`
  let (let_mut_stmt1, _, tok_view) = @parser.parse_stmt_or_expr_end(tokens[:])
  let checked_let_mut_stmt1 = ctx.check_let_mut_stmt(let_mut_stmt1)
  assert_true(checked_let_mut_stmt1.ty.kind is Double)
  // Type check for `let mut y = 10;`
  let (let_mut_stmt2, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let checked_let_mut_stmt2 = ctx.check_let_mut_stmt(let_mut_stmt2)
  assert_true(checked_let_mut_stmt2.ty.kind is Int)
  // Type check for `let mut z = [];`
  let (let_mut_stmt3, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let checked_let_mut_stmt3 = ctx.check_let_mut_stmt(let_mut_stmt3)
  assert_true(checked_let_mut_stmt3.ty.kind is Array(TypeVar(_)))
  // Type check for `let _ = z.push(3.14);`
  // Parse Let Stmt
  let (let_stmt4, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let checked_let_stmt4 = ctx.check_let_stmt(let_stmt4)
  assert_true(checked_let_stmt4.ty is Unit)
  assert_true(ctx.lookup_type("z") is Some({ kind: Array(Double), .. }))
  // Type check for `let _ = z.push("Hello");` - Should fail
  let (let_stmt5, _, _) = @parser.parse_stmt_or_expr_end(tok_view)
  let check_result = try? ctx.check_let_stmt(let_stmt5)
  assert_true(check_result is Err(_))
}

///|
test "Top Let Stmt Type Check" {
  let code =
    #|let x : Int = 42;
    #|let y = true;
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  let { top_lets, .. } = @parser.parse_program(tokens)
  // Type check for `let x : Int = 42;`
  let checked_top_let1 = ctx.check_top_let(top_lets["x"])
  assert_true(checked_top_let1.ty.kind is Int)
  let ty1 = ctx.lookup_type("x")
  assert_true(ty1 is Some(t) && t.kind is Int && t.mutable == false)

  // Type check for `let y = true;`
  let checked_top_let2 = ctx.check_top_let(top_lets["y"])
  assert_true(checked_top_let2.ty.kind is Bool)
  let ty2 = ctx.lookup_type("y")
  assert_true(ty2 is Some(t) && t.kind is Bool && t.mutable == false)
}

///|
test "Let Stmt Type Check" {
  let code =
    #|let x : Double = 42.0;
    #|let (x, y) = (1, 2);
    #|let z = [];
    #|let mat = [[1, 2], z];
    #|let _ = z.push(true);
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  // Type check for `let x : Int = 42;`
  let (let_stmt1, _, tok_view) = @parser.parse_stmt_or_expr_end(tokens[:])
  let checked_let_stmt1 = ctx.check_let_stmt(let_stmt1)
  assert_true(checked_let_stmt1.ty is Double)
  // Type check for `let (x, y) = (1, 2);`
  let (let_stmt2, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let checked_let_stmt2 = ctx.check_let_stmt(let_stmt2)
  assert_true(checked_let_stmt2.ty is Tuple([Int, Int]))
  assert_true(ctx.lookup_type("x") is Some({ kind: Int, .. }))
  assert_true(ctx.lookup_type("y") is Some({ kind: Int, .. }))
  // Type check for `let z = [];`
  let (let_stmt3, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let checked_let_stmt3 = ctx.check_let_stmt(let_stmt3)
  assert_true(checked_let_stmt3.ty is Array(TypeVar(_)))
  // Type check for `let mat = [[1, 2], z];`
  let (let_stmt4, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let checked_let_stmt4 = ctx.check_let_stmt(let_stmt4)
  assert_true(checked_let_stmt4.ty is Array(Array(Int)))
  assert_true(ctx.lookup_type("mat") is Some({ kind: Array(Array(Int)), .. }))
  let zty = ctx.lookup_type("z")
  assert_true(
    ctx.lookup_type("z") is Some({ kind: Array(Int), .. }),
    msg="Type of z is \{zty}",
  )
  // Type check for `let _ = z.push(true);`
  // Should fail
  let (let_stmt5, _, _) = @parser.parse_stmt_or_expr_end(tok_view)
  let check_result = try? ctx.check_let_stmt(let_stmt5)
  assert_true(check_result is Err(_))
}

///|
test "Assign Stmt Type Check" {
  let code =
    #|let mut x = 10;
    #|x = 5;
    #|let arr = [1, 2, 3];
    #|arr[0] = 10;
    #|x = x + true;  // Should fail
    #|let mut a = xxx;  // xxx's type is typevar
    #|a = a + 33;  // `a` and `xxx` should be inferred as Int
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  // Type of let mut x = 10; x = 5; 
  let (s, _, tok_view) = @parser.parse_stmt_or_expr_end(tokens[:])
  let _ = ctx.check_let_mut_stmt(s)
  let (a, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let a = ctx.check_assign_stmt(a)
  assert_true(a.left_value.ty.kind is Int)
  assert_true(a.expr.ty is Int)
  // Type of `let arr = [1, 2, 3]; arr[0] = 10;`
  let (s, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let _ = ctx.check_let_stmt(s)
  let (a, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let a = ctx.check_assign_stmt(a)
  assert_true(a.left_value.ty.kind is Int)
  assert_true(a.left_value.ty.mutable is true)
  assert_true(a.expr.ty is Int)
  // Type of `x += true;` should fail
  let (a, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let t = try? ctx.check_assign_stmt(a)
  assert_true(t is Err(_))
  // Type of `let mut a = xxx; a += 33;`
  ctx.type_vars.set(0, TypeVar(0))
  ctx.type_env.set("xxx", { kind: TypeVar(0), mutable: false })
  let (s, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let _ = ctx.check_let_mut_stmt(s)
  let (a, _, _) = @parser.parse_stmt_or_expr_end(tok_view)
  let _ = ctx.check_assign_stmt(a)
  assert_true(ctx.lookup_type("a") is Some({ kind: Int, .. }))
  assert_true(ctx.lookup_type("xxx") is Some({ kind: Int, .. }))
}

///|
test "Block Expr TypeCheck Test" {
  let code =
    #|let arr = [];
    #|
    #|{
    #|  let (x, y) = (1, 2);
    #|  let mut z = x + y;
    #|  z = z + 10;
    #|  arr.push(z);
    #|}
    #|
    #|{
    #|  let (x, y) = (1.0, 2.0);
    #|  let z = x * y;
    #|  let arr = [1.0, z, 5.0];
    #|  arr[2] = arr[1];
    #|  arr[2]
    #|}
    #|
    #|{ arr[0] = 1.0; } // should cause type error
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  let (let_stmt, _, tok_view) = @parser.parse_stmt_or_expr_end(tokens[:])
  let _ = ctx.check_let_stmt(let_stmt)
  // TypeCheck first block expr
  let (block_expr1, tok_view) = @parser.parse_block_expr(tok_view)
  let checked_block1 = ctx.check_block_expr(block_expr1)
  assert_true(checked_block1.stmts.length() is 5) // Lilunar adds an implicit Expr(Unit) at the end
  assert_true(checked_block1.ty is Unit)
  // TypeCheck second block expr
  let (block_expr2, tok_view) = @parser.parse_block_expr(tok_view)
  let checked_block2 = ctx.check_block_expr(block_expr2)
  assert_true(checked_block2.stmts.length() is 5)
  assert_true(checked_block2.ty is Double)
  // TypeCheck third block expr (should raise type error)
  assert_true(ctx.lookup_type("arr") is Some({ kind: Array(Int), .. }))
  let (block_expr3, _) = @parser.parse_block_expr(tok_view)
  let checked_block3 = try? ctx.check_block_expr(block_expr3)
  assert_true(checked_block3 is Err(_))
}

///|
test "Expr TypeCheck Test" {
  let code =
    #|arr[3] + arr[5] ; fact(5) + fib(10) ;
    #|mat.data[3][4] ; sum(arr); 3.0 > max(x, y);
  let ctx = Context::new()
  ctx.struct_defs.set("Matrix", {
    name: "Matrix",
    fields: [{ name: "data", ty: { kind: Array(Array(Int)), mutable: false } }],
  })
  ctx.type_env.set("arr", { kind: Array(Int), mutable: false })
  ctx.type_env.set("mat", { kind: Struct("Matrix"), mutable: false })
  // Note: Matrix struct has a field `data` of type Array(Array(Int))
  ctx.type_env.set("fact", { kind: Function([TypeVar(0)], Int), mutable: false })
  ctx.type_env.set("fib", { kind: Function([Int], Int), mutable: false })
  ctx.type_env.set("sum", { kind: Function([Array(Int)], Int), mutable: false })
  // Note: max is local function without type annotations
  ctx.type_env.set("max", {
    kind: Function([TypeVar(1), TypeVar(2)], TypeVar(3)),
    mutable: false,
  })
  ctx.type_env.set("x", { kind: Double, mutable: true })
  ctx.type_env.set("y", { kind: Double, mutable: true })
  ctx.type_vars.set(0, TypeVar(0))
  ctx.type_vars.set(1, TypeVar(1))
  ctx.type_vars.set(2, TypeVar(1))
  ctx.type_vars.set(3, TypeVar(1))

  // Parse
  let tokens = @parser.tokenize(code)
  // Type of arr[3] + arr[5]
  let (a, tok_view) = @parser.parse_expr(tokens[:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of fact(5) + fib(10)
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of mat.data[3][4]
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of sum(arr)
  let (a, tok_view) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Int)
  // Type of 3.0 > max(x, y)
  let (a, _) = @parser.parse_expr(tok_view[1:])
  let a = ctx.check_expr(a)
  assert_true(a.ty is Bool)
  assert_true(ctx.lookup_type("x") is Some({ kind: Double, .. }))
  assert_true(ctx.lookup_type("y") is Some({ kind: Double, .. }))
}

///|
test "If Expr TypeCheck Test" {
  let code =
    #|let arr = [];
    #|
    #|if a > b {
    #|  arr.push(1);
    #|} else {
    #|  arr.push(2);
    #|}
    #|
    #|if a < b {
    #|  arr.push(a);
    #|  a
    #|}else if a == b {
    #|  arr.push(1);
    #|  a - b
    #|} else {
    #|  arr.push(b);
    #|  b
    #|}
    #|
  let ctx = Context::new()
  ctx.type_env.set("a", { kind: Int, mutable: false })
  ctx.type_env.set("b", { kind: Int, mutable: false })
  // Parse
  let tokens = @parser.tokenize(code)
  let (let_stmt, _, tok_view) = @parser.parse_stmt_or_expr_end(tokens[:])
  let _ = ctx.check_let_stmt(let_stmt)
  // TypeCheck first if expr
  let (if_expr1, tok_view) = @parser.parse_if_expr(tok_view)
  let checked_if1 = ctx.check_if_expr(if_expr1)
  assert_true(checked_if1.ty is Unit)
  assert_true(ctx.lookup_type("arr") is Some({ kind: Array(Int), .. }))
  // TypeCheck second if expr
  let (if_expr2, _) = @parser.parse_if_expr(tok_view)
  let checked_if2 = ctx.check_if_expr(if_expr2)
  assert_true(checked_if2.ty is Int)
  assert_true(ctx.lookup_type("a") is Some({ kind: Int, .. }))
  assert_true(ctx.lookup_type("b") is Some({ kind: Int, .. }))
}

///|
test "While Stmt TypeCheck Test" {
  let code =
    #|let mut i = 0;
    #|while i < 10 {
    #|  i = i + 1;
    #|}
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  let (let_stmt, _, tok_view) = @parser.parse_stmt_or_expr_end(tokens[:])
  let _ = ctx.check_let_mut_stmt(let_stmt)
  let (while_stmt, _, _) = @parser.parse_stmt_or_expr_end(tok_view)
  let _ = ctx.check_while_stmt(while_stmt)

}

///|
test "Local Function Type Check Test" {
  let code =
    #|fn max(a, b) {
    #|  if a > b { a } else { b }
    #|}
    #|
    #|let _ = max(10, 20);
    #|let _ = max(1.0, 2.0); // This should raise a type error
  let ctx = Context::new()
  // Parse
  let tokens = @parser.tokenize(code)
  guard @parser.parse_stmt_or_expr_end(tokens[:])
    is (LocalFunction(local_func), false, tok_view)
  // TypeCheck
  let _ = ctx.check_local_function(local_func)
  // parse and check let statement
  let (let_stmt, _, tok_view) = @parser.parse_stmt_or_expr_end(tok_view)
  let let_stmt = ctx.check_let_stmt(let_stmt)
  assert_true(let_stmt.ty is Int)
  let (let_stmt2, _, _) = @parser.parse_stmt_or_expr_end(tok_view)
  let let_stmt2 = try? ctx.check_let_stmt(let_stmt2)
  assert_true(let_stmt2 is Err(_))
}

///|
test "Struct Construct TypeCheck Test" {
  let code =
    #|struct Point { x: Int; y: Int; }
    #|fn main {
    #|  let p1 = Point::{ x: 1, y: 2 };
    #|  let p2 = Point::{ x: 1, y: true };
    #|}
  let tokens = @parser.tokenize(code)
  let ctx = Context::new()
  let program = @parser.parse_program(tokens)
  let struct_def = program.struct_defs["Point"]
  guard program.top_functions["main"].body is [let_stmt1, let_stmt2, ..]

  // 1. Parse and check the struct definition to populate the context
  ctx.struct_defs.set("Point", ctx.check_struct_def(struct_def)) // Assumes check_struct_def works

  // 2. Parse and check the valid `let p1 = ...` statement
  let _ = ctx.check_let_stmt(let_stmt1)
  let p1_type = ctx.lookup_type("p1")
  assert_true(p1_type is Some({ kind: Struct("Point"), .. }))

  // 3. Parse and check the invalid `let p2 = ...` statement
  let result = try? ctx.check_let_stmt(let_stmt2)
  assert_true(result is Err(_))
}

///|
test "Top Function TypeCheck Test" {
  let code =
    #|fn fib(n : Int) -> Int {
    #|  if n <= 1 {
    #|    return n;
    #|  } else {
    #|    return fib(n - 1) + fib(n - 2);
    #|  };
    #|  0
    #|}
  let ctx = Context::new()
  ctx.func_types.set("fib", Function([Int], Int))
  ctx.type_env.set("fib", { kind: Function([Int], Int), mutable: false })
  // parse
  let tokens = @parser.tokenize(code)
  let program = @parser.parse_program(tokens)
  let _ = ctx.check_top_function_body(program.top_functions["fib"])

}

///|
test "Program TypeCheck Test" {
  let code =
    #|let a = 3;
    #|let b = 4;
    #|fn fold(arr: Array[Int], f: (Int, Int) -> Int, init: Int) -> Int { 
    #|  let mut result = init;
    #|  let mut i = 0; 
    #|  while i < arr.length() {
    #|    result = f(result, arr[i]);
    #|  }
    #|  result
    #|}
    #|
    #|fn main {
    #|  fn max(a, b) { if a > b { a } else { b } }
    #|  fn min(a, b) { if a < b { a } else { b } }
    #|  let numbers = [a, 1, b, 1, 5, 9, 2, 6, 5];
    #|  let maximum = fold(numbers, max, -1000);
    #|  let minimum = fold(numbers, min, 1000);
    #|  let max_min_diff = maximum - minimum;
    #|  print_int(max_min_diff);
    #|}
  let ctx = Context::new()
  ctx.type_env.set("print_int", { kind: Function([Int], Unit), mutable: false })
  ctx.func_types.set("print_int", Function([Int], Unit))
  // Type check the program
  let tokens = @parser.tokenize(code)
  let program = @parser.parse_program(tokens)
  let _ = ctx.check_program(program)

}

///|
test "TypeCheck Test" {
  let code =
    #|let a = 3;
    #|let b = 4;
    #|fn fold(arr: Array[Int], f: (Int, Int) -> Int, init: Int) -> Int { 
    #|  let mut result = init;
    #|  let mut i = 0; 
    #|  while i < arr.length() {
    #|    result = f(result, arr[i]);
    #|  }
    #|  result
    #|}
    #|
    #|fn main {
    #|  fn max(a, b) { if a > b { a } else { b } }
    #|  fn min(a, b) { if a < b { a } else { b } }
    #|  let numbers = [a, 1, b, 1, 5, 9, 2, 6, 5];
    #|  let maximum = fold(numbers, max, -1000);
    #|  let minimum = fold(numbers, min, 1000);
    #|  let max_min_diff = maximum - minimum;
    #|}
  let tokens = @parser.tokenize(code)
  let program = @parser.parse_program(tokens)
  let program = typecheck(program)
  let program_str = program.to_string()
  assert_false(program_str.contains("TypeVar"))
}
