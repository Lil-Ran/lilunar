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
  Struct(Struct)
  Enum(Enum)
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
      program.push(TopLetDecl(id, type_, expr))
      continue rest
    }
    [Let, LowerIdentifier(id) | UpperIdentifier(id), Assign, .. rest] => {
      let (expr, rest) = parse_expr(rest)
      program.push(TopLetDecl(id, None, expr))
      continue rest
    }
    [Fn, LowerIdentifier("main"), ..] => ...
    [Fn, ..] => ...
    [Struct, ..] => ...
    [Enum, ..] => ...
    _ => raise ParseError("Unexpected token at top level")
  }
}
