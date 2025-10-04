///|
suberror ParseError String

// region Context

// region Type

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

// region Components

///|
pub(all) enum Literal {
  Unit
  Bool(Bool)
  Int(Int)
  Double(Double)
} derive(Show)

///|
enum LeftValue {
  Identifier(String)
  FieldAccess(LeftValue, String)
  IndexAccess(LeftValue, Expr)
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
enum Expr {
  Or(Expr, Expr)
  And(Expr, Expr)
  Compare(CompareOperator, Expr, Expr)
  AddSub(AddSubOp, Expr, Expr)
  MulDivRem(MulDivRemOp, Expr, Expr)
  If(Expr, Expr, Expr?)
  Match(Expr, Array[(Pattern, Expr)])
} derive(Show)

///|
enum TopLevel {
  TopLetDecl(id~ : String, type_~ : Type?, expr~ : Expr)
  TopFn(Function)
  Struct(
    id~ : String,
    user_defined_type~ : Type?,
    fields~ : Array[(String, Type)]
  )
  Enum(
    id~ : String,
    user_defined_type~ : Type?,
    variants~ : Array[(String, Array[Type])]
  )
}

///|
struct Program(Array[TopLevel])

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
fn parse_struct(
  tokens : ArrayView[Token],
) -> (TopLevel, ArrayView[Token]) raise ParseError {
  guard tokens is [Struct, UpperIdentifier(id), .. rest] else {
    raise ParseError("Expected 'struct' followed by struct name")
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
    [RCurlyBracket, .. r] => (Struct(id~, user_defined_type~, fields~), r)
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
fn parse_enum(
  tokens : ArrayView[Token],
) -> (TopLevel, ArrayView[Token]) raise ParseError {
  guard tokens is [Enum, UpperIdentifier(id), .. rest] else {
    raise ParseError("Expected 'enum' followed by enum name")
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
    [RCurlyBracket, .. r] => (Enum(id~, user_defined_type~, variants~), r)
    [UpperIdentifier(variant_name), .. r] => {
      let variant_types = []
      if r is [LParen, .. r] {
        loop r {
          [RParen, ..] => break
          r => {
            let (variant_type, r) = parse_type(r)
            variant_types.push(variant_type)
            match r {
              [Comma, RParen, ..] =>
                raise ParseError(
                  "Trailing comma in enum variant type list is not allowed",
                )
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
pub fn parse_program(tokens : Array[Token]) -> Program raise ParseError {
  let program = []
  loop tokens[:] {
    [EOF] => program
    [Let, LowerIdentifier(id) | UpperIdentifier(id), Colon, .. rest] => {
      let (type_, rest) = parse_type(rest)
      guard rest is [Assign, .. rest] else {
        raise ParseError(
          "Expected '=' after type annotation in let declaration",
        )
      }
      let (expr, rest) = parse_expr(rest)
      program.push(TopLetDecl(id~, type_=Some(type_), expr~))
      continue rest
    }
    [Let, LowerIdentifier(id) | UpperIdentifier(id), Assign, .. rest] => {
      let (expr, rest) = parse_expr(rest)
      program.push(TopLetDecl(id~, type_=None, expr~))
      continue rest
    }
    [Fn, LowerIdentifier("main"), ..] => ...
    [Fn, ..] => ...
    [Struct, ..] as tokens => {
      let (struct_, rest) = parse_struct(tokens)
      program.push(struct_)
      continue rest
    }
    [Enum, ..] as tokens => {
      let (enum_, rest) = parse_enum(tokens)
      program.push(enum_)
      continue rest
    }
    _ => raise ParseError("Unexpected token at top level")
  }
}
