///|
test "parse_type" {
  inspect(parse_type([Unit, EOF]), content="(Unit, [EOF])")
  inspect(parse_type([Bool, EOF]), content="(Bool, [EOF])")
  inspect(parse_type([Int, EOF]), content="(Int, [EOF])")
  inspect(parse_type([Double, EOF]), content="(Double, [EOF])")
  inspect(
    parse_type([Array, LBracket, Int, RBracket, EOF]),
    content="(Array(Int), [EOF])",
  )
  inspect(
    parse_type([LParen, Int, Comma, Bool, RParen, EOF]),
    content="(Tuple([Int, Bool]), [EOF])",
  )
  inspect(
    parse_type([LParen, Int, RParen, EOF]),
    content="(Tuple([Int]), [EOF])",
  )
  inspect(
    parse_type([LParen, Int, Comma, Bool, RParen, Arrow, Double, EOF]),
    content="(Function([Int, Bool], Double), [EOF])",
  )
  inspect(
    parse_type([UpperIdentifier("MyType"), EOF]),
    content=(
      #|(UserDefined("MyType"), [EOF])
    ),
  )
  inspect(
    parse_type([
      UpperIdentifier("A"),
      LBracket,
      UpperIdentifier("B"),
      RBracket,
      EOF,
    ]),
    content=(
      #|(Generic("A", UserDefined("B")), [EOF])
    ),
  )
  inspect(
    parse_type([
      UpperIdentifier("A"),
      LBracket,
      UpperIdentifier("B"),
      LBracket,
      UpperIdentifier("C"),
      RBracket,
      RBracket,
      EOF,
    ]),
    content=(
      #|(Generic("A", Generic("B", UserDefined("C"))), [EOF])
    ),
  )
}

///|
test "parse_struct_decl" {
  inspect(
    parse_struct_decl([
      Struct,
      UpperIdentifier("Point"),
      LCurlyBracket,
      LowerIdentifier("x"),
      Colon,
      Int,
      Semicolon,
      LowerIdentifier("y"),
      Colon,
      Int,
      Semicolon,
      RCurlyBracket,
      EOF,
    ]),
    content=(
      #|({id: "Point", user_defined_type: None, fields: [("x", Int), ("y", Int)]}, [EOF])
    ),
  )
}

///|
test "parse_enum_decl" {
  inspect(
    parse_enum_decl([
      Enum,
      UpperIdentifier("Color"),
      LCurlyBracket,
      UpperIdentifier("Red"),
      Semicolon,
      UpperIdentifier("RGB"),
      LParen,
      Int,
      Comma,
      Int,
      Comma,
      Int,
      RParen,
      Semicolon,
      RCurlyBracket,
      EOF,
    ]),
    content=(
      #|({id: "Color", user_defined_type: None, variants: [("Red", []), ("RGB", [Int, Int, Int])]}, [EOF])
    ),
  )
}

///|
test "parse_optional_type_annotation" {
  inspect(
    parse_optional_type_annotation([Colon, Int, EOF]),
    content="(Some(Int), [EOF])",
  )
  inspect(parse_optional_type_annotation([EOF]), content="(None, [EOF])")
}

///|
test "parse_let_stmt_type_expr" {
  inspect(
    parse_let_stmt_type_expr([Colon, Int, Assign, IntLiteral(1), Semicolon, EOF]),
    content="(Some(Int), Literal(Int(1)), [EOF])",
  )
  inspect(
    parse_let_stmt_type_expr([Assign, IntLiteral(1), Semicolon, EOF]),
    content="(None, Literal(Int(1)), [EOF])",
  )
}

///|
test "parse_stmt_or_expr_end" {
  inspect(
    parse_stmt_or_expr_end([
      Let,
      LowerIdentifier("x"),
      Assign,
      IntLiteral(1),
      Semicolon,
      EOF,
    ]),
    content=(
      #|(Let(Identifier("x"), None, Literal(Int(1))), false, [EOF])
    ),
  )
}

///|
test "parse_block_expr" {
  inspect(
    parse_block_expr([
      LCurlyBracket,
      IntLiteral(1),
      Semicolon,
      RCurlyBracket,
      EOF,
    ]),
    content="(Block([Expr(Literal(Int(1))), Expr(Literal(Unit))]), [EOF])",
  )
}

///|
test "parse_if_expr" {
  inspect(
    parse_if_expr([
      If,
      IntLiteral(1),
      LCurlyBracket,
      IntLiteral(2),
      RCurlyBracket,
      Else,
      If,
      IntLiteral(3),
      LCurlyBracket,
      IntLiteral(4),
      RCurlyBracket,
      Else,
      LCurlyBracket,
      IntLiteral(5),
      RCurlyBracket,
      EOF,
    ]),
    content="(If(Literal(Int(1)), Block([Expr(Literal(Int(2)))]), Some(If(Literal(Int(3)), Block([Expr(Literal(Int(4)))]), Some(Block([Expr(Literal(Int(5)))]))))), [EOF])",
  )
}

///|
test "parse_value_level_expr" {
  inspect(
    parse_value_level_expr([
      LParen,
      IntLiteral(1),
      Comma,
      IntLiteral(2),
      RParen,
      EOF,
    ]),
    content="(Tuple([Literal(Int(1)), Literal(Int(2))]), [EOF])",
  )
}

///|
test "parse_get_or_apply_level_expr" {
  inspect(
    parse_get_or_apply_level_expr([
      LowerIdentifier("f"),
      LParen,
      IntLiteral(1),
      RParen,
      EOF,
    ]),
    content=(
      #|(FunctionCall(Identifier("f"), [Literal(Int(1))]), [RParen, EOF])
    ),
  )
}

///|
test "parse_if_level_expr" {
  inspect(
    parse_if_level_expr([
      If,
      IntLiteral(0),
      LCurlyBracket,
      IntLiteral(1),
      Semicolon,
      RCurlyBracket,
      EOF,
    ]),
    content="(If(Literal(Int(0)), Block([Expr(Literal(Int(1))), Expr(Literal(Unit))]), None), [EOF])",
  )
}

///|
test "parse_mul_div_level_expr" {
  inspect(
    parse_mul_div_level_expr([
      IntLiteral(6),
      Div,
      IntLiteral(3),
      Mul,
      IntLiteral(2),
      EOF,
    ]),
    content="(MulDivRem(Mul, MulDivRem(Div, Literal(Int(6)), Literal(Int(3))), Literal(Int(2))), [EOF])",
  )
}

///|
test "parse_add_sub_level_expr" {
  inspect(
    parse_add_sub_level_expr([
      IntLiteral(1),
      Add,
      IntLiteral(2),
      Sub,
      IntLiteral(3),
      EOF,
    ]),
    content="(AddSub(Sub, AddSub(Add, Literal(Int(1)), Literal(Int(2))), Literal(Int(3))), [EOF])",
  )
}

///|
test "parse_compare_level_expr" {
  inspect(
    parse_compare_level_expr([IntLiteral(1), Add, IntLiteral(2), EOF]),
    content="(AddSub(Add, Literal(Int(1)), Literal(Int(2))), [EOF])",
  )
}

///|
test "parse_and_level_expr" {
  inspect(
    parse_and_level_expr([BoolLiteral(true), And, BoolLiteral(false), EOF]),
    content="(And(Literal(Bool(true)), Literal(Bool(false))), [EOF])",
  )
}

///|
test "parse_or_level_expr" {
  inspect(
    parse_or_level_expr([BoolLiteral(true), Or, BoolLiteral(false), EOF]),
    content="(Or(Literal(Bool(true)), Literal(Bool(false))), [EOF])",
  )
}

///|
test "parse_expr" {
  inspect(
    parse_expr([IntLiteral(1), Add, IntLiteral(2), Mul, IntLiteral(3), EOF]),
    content="(AddSub(Add, Literal(Int(1)), MulDivRem(Mul, Literal(Int(2)), Literal(Int(3)))), [EOF])",
  )
}

///|
test "if_if_else" {
  inspect(
    parse_block_expr([
      LCurlyBracket,
      If,
      BoolLiteral(true),
      LCurlyBracket,
      IntLiteral(1),
      RCurlyBracket,
      Semicolon,
      If,
      BoolLiteral(false),
      LCurlyBracket,
      IntLiteral(2),
      RCurlyBracket,
      Else,
      LCurlyBracket,
      IntLiteral(3),
      RCurlyBracket,
      RCurlyBracket,
      EOF,
    ]),
    content="(Block([Expr(If(Literal(Bool(true)), Block([Expr(Literal(Int(1)))]), None)), Expr(If(Literal(Bool(false)), Block([Expr(Literal(Int(2)))]), Some(Block([Expr(Literal(Int(3)))]))))]), [EOF])",
  )
}

///|
test "parse_program" {
  inspect(
    parse_program([
      Let,
      LowerIdentifier("x"),
      Assign,
      IntLiteral(1),
      Semicolon,
      Fn,
      LowerIdentifier("main"),
      LCurlyBracket,
      IntLiteral(0),
      Semicolon,
      RCurlyBracket,
      EOF,
    ]),
    content=(
      #|{top_lets: {"x": {id: "x", type_: None, expr: Literal(Int(1))}}, top_functions: {"main": {id: "main", user_defined_type: None, params: [], return_type: Some(Unit), body: [Expr(Literal(Int(0))), Expr(Literal(Unit))]}}, struct_defs: {}, enum_defs: {}}
    ),
  )
}
