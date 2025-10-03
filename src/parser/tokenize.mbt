///|
pub(all) enum CompareOperator {
  Equal
  NotEqual
  GreaterEqual
  LessEqual
  Greater
  Less
} derive(Show)

///|
pub(all) enum Token {
  EOF
  BoolLiteral(Bool)
  Unit
  Bool
  Int
  Double
  Array
  Not
  If
  Else
  Fn
  Let
  Struct
  Enum
  Number(Int)
  UpperIdentifier(String)
  LowerIdentifier(String)
  Wildcard
  CompareOperator(CompareOperator)
  And
  Or
  Dot
  Add
  Sub
  Mul
  Div
  Assign
  LParen
  RParen
  LBracket
  RBracket
  LCurlyBracket
  RCurlyBracket
  Arrow
  Colon
  Semicolon
  Comma
} derive(Show)

///|
pub fn tokenize(input : String) -> Array[Token] {
  let tokens = []
  loop input[:] {
    [' ' | '\n' | '\r' | '\t', .. rest] => continue rest
    [.. "//", .. rest] => {
      let rest = loop rest {
        ['\n' | '\r', .. r] => r
        [_, .. r] => continue r
        [] => []
      }
      continue rest
    }
    ['0'..='9', ..] as pattern => {
      let number_str = StringBuilder::new()
      let rest = loop pattern {
        ['0'..='9' as c, .. r] => {
          number_str.write_char(c)
          continue r
        }
        r => {
          let number = try! @strconv.parse_int(number_str.to_string())
          tokens.push(Number(number))
          r
        }
      }
      continue rest
    }
    ['A'..='Z', ..] as pattern => {
      let ident_str = StringBuilder::new()
      let rest = loop pattern {
        ['a'..='z' | 'A'..='Z' | '0'..='9' | '_' as c, .. r] => {
          ident_str.write_char(c)
          continue r
        }
        r => {
          let ident : Token = match ident_str.to_string() {
            "Unit" => Unit
            "Bool" => Bool
            "Int" => Int
            "Double" => Double
            "Array" => Array
            s => UpperIdentifier(s)
          }
          tokens.push(ident)
          r
        }
      }
      continue rest
    }
    ['a'..='z', ..] | ['_', ..] as pattern => {
      let ident_str = StringBuilder::new()
      let rest = loop pattern {
        ['a'..='z' | 'A'..='Z' | '0'..='9' | '_' as c, .. r] => {
          ident_str.write_char(c)
          continue r
        }
        r => {
          let ident = match ident_str.to_string() {
            "_" => Wildcard
            "true" => BoolLiteral(true)
            "false" => BoolLiteral(false)
            "not" => Not
            "if" => If
            "else" => Else
            "fn" => Fn
            "let" => Let
            "struct" => Struct
            "enum" => Enum
            s => LowerIdentifier(s)
          }
          tokens.push(ident)
          r
        }
      }
      continue rest
    }
    [.. "->", .. rest] => {
      tokens.push(Arrow)
      continue rest
    }
    [.. "==", .. rest] => {
      tokens.push(CompareOperator(Equal))
      continue rest
    }
    [.. "!=", .. rest] => {
      tokens.push(CompareOperator(NotEqual))
      continue rest
    }
    [.. ">=", .. rest] => {
      tokens.push(CompareOperator(GreaterEqual))
      continue rest
    }
    [.. "<=", .. rest] => {
      tokens.push(CompareOperator(LessEqual))
      continue rest
    }
    ['>', .. rest] => {
      tokens.push(CompareOperator(Greater))
      continue rest
    }
    ['<', .. rest] => {
      tokens.push(CompareOperator(Less))
      continue rest
    }
    [.. "&&", .. rest] => {
      tokens.push(And)
      continue rest
    }
    [.. "||", .. rest] => {
      tokens.push(Or)
      continue rest
    }
    ['.', .. rest] => {
      tokens.push(Dot)
      continue rest
    }
    ['+', .. rest] => {
      tokens.push(Add)
      continue rest
    }
    ['-', .. rest] => {
      tokens.push(Sub)
      continue rest
    }
    ['*', .. rest] => {
      tokens.push(Mul)
      continue rest
    }
    ['/', .. rest] => {
      tokens.push(Div)
      continue rest
    }
    ['=', .. rest] => {
      tokens.push(Assign)
      continue rest
    }
    ['(', .. rest] => {
      tokens.push(LParen)
      continue rest
    }
    [')', .. rest] => {
      tokens.push(RParen)
      continue rest
    }
    ['[', .. rest] => {
      tokens.push(LBracket)
      continue rest
    }
    [']', .. rest] => {
      tokens.push(RBracket)
      continue rest
    }
    ['{', .. rest] => {
      tokens.push(LCurlyBracket)
      continue rest
    }
    ['}', .. rest] => {
      tokens.push(RCurlyBracket)
      continue rest
    }
    [':', .. rest] => {
      tokens.push(Colon)
      continue rest
    }
    [';', .. rest] => {
      tokens.push(Semicolon)
      continue rest
    }
    [',', .. rest] => {
      tokens.push(Comma)
      continue rest
    }
    [] => tokens.push(EOF)
    [c, ..] => abort("Unexpected character: " + c.to_string())
  }
  tokens
}

///|
test "tokenize" {
  let input =
    #| let x = 42  // A comment.
    #| if x > 0 {
    #|   x = x - 1
    #| } else { x = 0 }
  inspect(
    tokenize(input),
    content=(
      #|[Let, LowerIdentifier("x"), Assign, Number(42), If, LowerIdentifier("x"), CompareOperator(Greater), Number(0), LCurlyBracket, LowerIdentifier("x"), Assign, LowerIdentifier("x"), Sub, Number(1), RCurlyBracket, Else, LCurlyBracket, LowerIdentifier("x"), Assign, Number(0), RCurlyBracket, EOF]
    ),
  )
}
