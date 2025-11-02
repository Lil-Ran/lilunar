///|
suberror ParseError String

///|
pub(all) enum Type {
  Unit
  Bool
  Int
  Double
  Array(Type)
  Tuple(Array[Type])
  Function(Array[Type], Type)
  UserDefined(String)
  Generic(String, Type)
} derive(Show)

///|
enum Literal {
  Unit
  Bool(Bool)
  Int(Int)
  Double(Double)
} derive(Show)

///|
enum AddSubOp {
  Add
  Sub
} derive(Show)

///|
enum MulDivRemOp {
  Mul
  Div
  Rem
} derive(Show)

///|
struct Block(Array[Stmt], Expr?) derive(Show)

///|
enum Pattern {
  Wildcard
  Identifier(String)
  Literal(Literal)
  Tuple(Array[Pattern])
  Enum(String?, String, Array[Pattern])
} derive(Show)

///|
enum Expr {
  Or(Expr, Expr)
  And(Expr, Expr)
  Compare(CompareOperator, Expr, Expr)
  AddSub(AddSubOp, Expr, Expr)
  MulDivRem(MulDivRemOp, Expr, Expr)
  Neg(Expr)
  Not(Expr)
  If(Expr, Expr, Expr?)
  Match(Expr, Array[(Pattern, Expr)])
  IndexAccess(Expr, Expr)
  FieldAccess(Expr, String)
  FunctionCall(Expr, Array[Expr])
  ArrayMake(Expr, Expr)
  StructConstruct(String, Array[(String, Expr)])
  EnumConstruct(String?, String, Array[Expr])
  Literal(Literal)
  Tuple(Array[Expr])
  Array(Array[Expr])
  Identifier(String)
  Block(Block)
} derive(Show)

///|
struct Function {
  id : String
  user_defined_type : Type?
  params : Array[(String, Type?)]
  return_type : Type?
  body : Block
} derive(Show)

///|
enum Binding {
  Identifier(String)
  Wildcard
} derive(Show)

///|
enum Stmt {
  Let(Binding, Type?, Expr)
  LetTuple(Array[Binding], Type?, Expr)
  LetMut(String, Type?, Expr)
  Assign(Expr, Expr)
  While(Expr, Array[Stmt])
  Expr(Expr)
  Return(Expr?)
  LocalFunction(Function)
} derive(Show)

///|
struct TopLet {
  id : String
  type_ : Type?
  expr : Expr
} derive(Show)

///|
struct StructDef {
  id : String
  user_defined_type : Type?
  fields : Array[(String, Type)]
} derive(Show)

///|
struct EnumDef {
  id : String
  user_defined_type : Type?
  variants : Array[(String, Array[Type])]
} derive(Show)

///|
struct Program {
  top_lets : Map[String, TopLet]
  top_functions : Map[String, Function]
  struct_defs : Map[String, StructDef]
  enum_defs : Map[String, EnumDef]
} derive(Show)

///|
fn parse_type(
  tokens : ArrayView[Token],
) -> (Type, ArrayView[Token]) raise ParseError {
  match tokens {
    [Unit, .. rest] => (Unit, rest)
    [Bool, .. rest] => (Bool, rest)
    [Int, .. rest] => (Int, rest)
    [Double, .. rest] => (Double, rest)
    [Array, LBracket, .. rest] => {
      let (elem_type, rest) = parse_type(rest)
      guard rest is [RBracket, .. rest] else {
        raise ParseError("Expected ']' after array type")
      }
      (Array(elem_type), rest)
    }
    [LParen, .. rest] => {
      // XXX: function_type has at least one type in the argument list?
      let (first_type, rest) = parse_type(rest)
      let types = [first_type]
      loop rest {
        [Comma, .. r] => {
          let (next_type, r) = parse_type(r)
          types.push(next_type)
          continue r
        }
        [RParen, Arrow, .. r] => {
          let (return_type, r) = parse_type(r)
          (Function(types, return_type), r)
        }
        [RParen, .. r] => (Tuple(types), r)
        _ =>
          raise ParseError(
            "Expected ',' or ')' or ')' '->' in tuple/function type",
          )
      }
    }
    [UpperIdentifier(name), LBracket, .. rest] => {
      let (type_arg, rest) = parse_type(rest)
      guard rest is [RBracket, .. rest] else {
        raise ParseError("Expected ']' after generic type argument")
      }
      (Generic(name, type_arg), rest)
    }
    [UpperIdentifier(name), .. rest] => (UserDefined(name), rest)
    _ => raise ParseError("Unexpected token while parsing type")
  }
}

///|
fn parse_struct_decl(
  tokens : ArrayView[Token],
) -> (StructDef, ArrayView[Token]) raise ParseError {
  guard tokens is [Struct, UpperIdentifier(id), .. rest] else {
    raise ParseError("Expected upper case struct name after 'struct'")
  }
  let (user_defined_type, rest) = if rest
    is [LBracket, UpperIdentifier(type_), RBracket, .. r] {
    (Some(UserDefined(type_)), r)
  } else {
    (None, rest)
  }
  guard rest is [LCurlyBracket, .. rest] else {
    raise ParseError("Expected '{' after struct name")
  }
  let fields = []
  loop rest {
    [RCurlyBracket, .. r] => ({ id, user_defined_type, fields }, r)
    [UpperIdentifier(field_name) | LowerIdentifier(field_name), Colon, .. r] => {
      let (field_type, r) = parse_type(r)
      fields.push((field_name, field_type))
      match r {
        [Semicolon, .. r] => continue r
        [RCurlyBracket, ..] => continue r
        _ => raise ParseError("Expected ';' or '}' after struct field")
      }
    }
    _ => raise ParseError("Unexpected token in struct field list")
  }
}

///|
fn parse_enum_decl(
  tokens : ArrayView[Token],
) -> (EnumDef, ArrayView[Token]) raise ParseError {
  guard tokens is [Enum, UpperIdentifier(id), .. rest] else {
    raise ParseError("Expected upper case enum name after 'enum'")
  }
  let (user_defined_type, rest) = if rest
    is [LBracket, UpperIdentifier(type_), RBracket, .. r] {
    (Some(UserDefined(type_)), r)
  } else {
    (None, rest)
  }
  guard rest is [LCurlyBracket, .. rest] else {
    raise ParseError("Expected '{' after enum name")
  }
  let variants = []
  loop rest {
    [RCurlyBracket, .. r] => ({ id, user_defined_type, variants }, r)
    [UpperIdentifier(variant_name), .. r] => {
      let variant_types = []
      if r is [LParen, .. r] {
        loop r {
          [RParen, ..] => break
          r => {
            let (variant_type, r) = parse_type(r)
            variant_types.push(variant_type)
            match r {
              [Comma, .. r] => continue r
              [RParen, ..] => break
              _ =>
                raise ParseError(
                  "Expected ',' or ')' in enum variant type list",
                )
            }
          }
        }
      }
      variants.push((variant_name, variant_types))
      match r {
        [Semicolon, .. r] => continue r
        [RCurlyBracket, ..] => continue r
        _ => raise ParseError("Expected ';' or '}' after enum variant")
      }
    }
    _ => raise ParseError("Unexpected token in enum variant list")
  }
}

///|
fn parse_if_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  guard tokens is [If, .. rest] else {
    raise ParseError("Expected 'if' at start of if expression")
  }
  let (cond, rest) = parse_expr(rest)
  let (then_branch, rest) = parse_block_expr(rest)
  let (else_branch, rest) = match rest {
    [Else, If, ..] => {
      let (if_expr, r) = parse_if_expr(rest[1:])
      (Some(if_expr), r)
    }
    [Else, LCurlyBracket, ..] => {
      let (block_expr, r) = parse_block_expr(rest[1:])
      (Some(block_expr), r)
    }
    _ => (None, rest)
  }
  (If(cond, then_branch, else_branch), rest)
}

///|
fn parse_value_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  match tokens {

    // array_make_expr
    [Array, DoubleColon, LowerIdentifier("make"), LParen, .. rest] => {
      let (size_expr, rest) = parse_expr(rest)
      guard rest is [Comma, .. rest] else {
        raise ParseError("Expected ',' after size expression in array make")
      }
      let (init_expr, rest) = parse_expr(rest)
      guard rest is [RParen, .. rest] else {
        raise ParseError("Expected ')' after init expression in array make")
      }
      (ArrayMake(size_expr, init_expr), rest)
    }

    // struct_construct_expr
    [UpperIdentifier(struct_type), DoubleColon, LCurlyBracket, .. rest] => {
      let fields = []
      loop rest {
        [RCurlyBracket, .. r] => (StructConstruct(struct_type, fields), r)
        [LowerIdentifier(field_name) | UpperIdentifier(field_name), Colon, .. r] => {
          let (field_expr, r) = parse_expr(r)
          fields.push((field_name, field_expr))
          match r {
            [Comma, .. r] => continue r
            [RCurlyBracket, ..] => continue r
            _ => raise ParseError("Expected ',' or '}' after struct field")
          }
        }
        _ => raise ParseError("Unexpected token in struct construction")
      }
    }

    // TODO: enum_construct_expr

    // unit_expr, bool_expr, int_expr, floating_point_expr
    [LParen, RParen, .. rest] => (Literal(Unit), rest)
    [BoolLiteral(value), .. rest] => (Literal(Bool(value)), rest)
    [IntLiteral(value), .. rest] => (Literal(Int(value)), rest)
    [DoubleLiteral(value), .. rest] => (Literal(Double(value)), rest)

    // neg_expr, not_expr
    [Sub, .. rest] => {
      let (expr, rest) = parse_value_level_expr(rest)
      (Neg(expr), rest)
    }
    [Not, .. rest] => {
      let (expr, rest) = parse_expr(rest)
      (Not(expr), rest)
    }

    // group_expr, tuple_expr
    [LParen, .. r] => {
      let (first_expr, r) = parse_expr(r)
      let exprs = [first_expr]
      loop r {
        [Comma, .. r] => {
          let (next_expr, r) = parse_expr(r)
          exprs.push(next_expr)
          continue r
        }
        [RParen, .. r] =>
          if exprs.length() == 1 {
            (exprs[0], r)
          } else {
            (Tuple(exprs), r)
          }
        _ =>
          raise ParseError("Expected ',' or ')' in tuple or grouped expression")
      }
    }

    // array_expr
    [LBracket, .. r] => {
      let elements = []
      loop r {
        [RBracket, .. r] => (Array(elements), r)
        r => {
          let (element, r) = parse_expr(r)
          elements.push(element)
          match r {
            [Comma, .. r] => continue r
            [RBracket, ..] => (Array(elements), r)
            _ =>
              raise ParseError(
                "Expected ',' or ']' in array literal expression",
              )
          }
        }
      }
    }

    // block_expr
    [LCurlyBracket, ..] => parse_block_expr(tokens)

    // identifier_expr
    [LowerIdentifier(name) | UpperIdentifier(name), .. rest] =>
      (Identifier(name), rest)
  }
}

///|
fn parse_get_or_apply_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (value, rest) = parse_value_level_expr(tokens)
  let mut result = value
  loop rest {
    [LBracket, .. r] => {
      let (index, r) = parse_expr(r)
      guard r is [RBracket, .. r] else {
        raise ParseError("Expected ']' after index expression")
      }
      result = IndexAccess(result, index)
      continue r
    }
    [LParen, .. r] => ...
    [Dot, UpperIdentifier(field_name) | LowerIdentifier(field_name), .. r] => {
      result = FieldAccess(result, field_name)
      continue r
    }
    r => break (result, r)
  }
}

///|
fn parse_if_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  match tokens {
    [If, ..] => parse_if_expr(tokens)
    [Match, ..] => ...
    _ => parse_get_or_apply_level_expr(tokens)
  }
}

///|
fn parse_mul_div_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (first, rest) = parse_if_level_expr(tokens)
  let mut result = first
  loop rest {
    [Mul, .. r] => {
      let (next, r) = parse_if_level_expr(r)
      result = MulDivRem(Mul, result, next)
      continue r
    }
    [Div, .. r] => {
      let (next, r) = parse_if_level_expr(r)
      result = MulDivRem(Div, result, next)
      continue r
    }
    [Rem, .. r] => {
      let (next, r) = parse_if_level_expr(r)
      result = MulDivRem(Rem, result, next)
      continue r
    }
    r => (result, r)
  }
}

///|
fn parse_add_sub_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (first, rest) = parse_mul_div_level_expr(tokens)
  let mut result = first
  loop rest {
    [Add, .. r] => {
      let (next, r) = parse_mul_div_level_expr(r)
      result = AddSub(Add, result, next)
      continue r
    }
    [Sub, .. r] => {
      let (next, r) = parse_mul_div_level_expr(r)
      result = AddSub(Sub, result, next)
      continue r
    }
    r => break (result, r)
  }
}

///|
fn parse_compare_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (first, rest) = parse_add_sub_level_expr(tokens)
  match rest {
    [CompareOperator(op), .. r] => {
      let (next, r) = parse_add_sub_level_expr(r)
      (Compare(op, first, next), r)
    }
    r => (first, r)
  }
}

///|
fn parse_and_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (first, rest) = parse_compare_level_expr(tokens)
  let mut result = first
  loop rest {
    [And, .. r] => {
      let (next, r) = parse_compare_level_expr(r)
      result = And(result, next)
      continue r
    }
    r => break (result, r)
  }
}

///|
fn parse_or_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (first, rest) = parse_and_level_expr(tokens)
  let mut result = first
  loop rest {
    [Or, .. r] => {
      let (next, r) = parse_and_level_expr(r)
      result = Or(result, next)
      continue r
    }
    r => break (result, r)
  }
}

///|
fn parse_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  parse_or_level_expr(tokens)
}

///|
pub fn parse_program(tokens : Array[Token]) -> Program raise ParseError {
  let top_lets = Map::new()
  let top_functions = Map::new()
  let struct_defs = Map::new()
  let enum_defs = Map::new()
  loop tokens[:] {
    [EOF] => { top_lets, top_functions, struct_defs, enum_defs }
    [Let, LowerIdentifier(id) | UpperIdentifier(id), .. rest] => {
      let (type_, rest) = match rest {
        [Colon, .. r] => {
          let (t, r) = parse_type(r)
          (Some(t), r)
        }
        [Assign, ..] => (None, rest)
        _ =>
          raise ParseError(
            "Expected ':' or '=' after identifier in let declaration",
          )
      }
      guard rest is [Assign, .. rest] else {
        raise ParseError(
          "Expected '=' after type annotation in let declaration",
        )
      }
      let (expr, rest) = parse_expr(rest)
      top_lets[id] = { id, type_, expr }
      guard rest is [Semicolon, .. rest] else {
        raise ParseError("Expected ';' after top let declaration")
      }
      continue rest
    }
    [Fn, LowerIdentifier("main"), ..] => {
      let (body, rest) = parse_block_expr(tokens)
      top_functions["main"] = {
        id: "main",
        user_defined_type: None,
        params: [],
        return_type: Some(Unit),
        body,
      }
      continue rest
    }
    [Fn, ..] => ...
    [Struct, ..] as tokens => {
      let (struct_, rest) = parse_struct_decl(tokens)
      struct_defs[struct_.id] = struct_
      continue rest
    }
    [Enum, ..] as tokens => {
      let (enum_, rest) = parse_enum_decl(tokens)
      enum_defs[enum_.id] = enum_
      continue rest
    }
    [] => raise ParseError("Unexpected end of token stream")
    [t, ..] => raise ParseError("Unexpected token: \{t} at top level")
  }
}
