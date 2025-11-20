///|
pub(all) suberror ParseError String derive(Show)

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
pub(all) enum Literal {
  Unit
  Bool(Bool)
  Int(Int)
  Double(Double)
} derive(Show)

///|
pub(all) enum AddSubOp {
  Add
  Sub
} derive(Show)

///|
pub(all) enum MulDivRemOp {
  Mul
  Div
  Rem
} derive(Show)

///|
pub(all) enum Pattern {
  Wildcard
  Identifier(String)
  Literal(Literal)
  Tuple(Array[Pattern])
  Enum(String?, String, Array[Pattern])
} derive(Show)

///|
pub(all) enum Expr {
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
  Block(Array[Stmt])
} derive(Show)

///|
pub(all) struct Function {
  id : String
  user_defined_type : Type?
  params : Array[(String, Type?)]
  return_type : Type?
  body : Array[Stmt]
} derive(Show)

///|
pub(all) enum Binding {
  Identifier(String)
  Wildcard
  Tuple(Array[Binding])
} derive(Show)

///|
pub(all) enum Stmt {
  Let(Binding, Type?, Expr)
  LetMut(String, Type?, Expr)
  Assign(Expr, Expr)
  While(Expr, Array[Stmt])
  Expr(Expr)
  Return(Expr)
  LocalFunction(Function)
} derive(Show)

///|
pub(all) struct TopLet {
  id : String
  type_ : Type?
  expr : Expr
} derive(Show)

///|
pub(all) struct StructDef {
  id : String
  user_defined_type : Type?
  fields : Array[(String, Type)]
} derive(Show)

///|
pub(all) struct EnumDef {
  id : String
  user_defined_type : Type?
  variants : Array[(String, Array[Type])]
} derive(Show)

///|
pub(all) struct Program {
  top_lets : Map[String, TopLet]
  top_functions : Map[String, Function]
  struct_defs : Map[String, StructDef]
  enum_defs : Map[String, EnumDef]
} derive(Show)

///|
pub fn parse_type(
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
        raise ParseError("Expected ']' after array type, got \{rest[0]}")
      }
      (Array(elem_type), rest)
    }
    [LParen, .. rest] => {
      let types = []
      loop rest {
        [RParen, Arrow, .. r] => {
          let (return_type, r) = parse_type(r)
          (Function(types, return_type), r)
        }
        [RParen, .. r] => (Tuple(types), r)
        r => {
          let (type_, r) = parse_type(r)
          types.push(type_)
          match r {
            [Comma, .. r] => continue r
            [RParen, ..] => continue r
            _ =>
              raise ParseError(
                "Expected ',' or ')' or ')' '->' in tuple/function type, got \{r[0]}",
              )
          }
          continue r
        }
      }
    }
    [UpperIdentifier(name), LBracket, .. rest] => {
      let (type_arg, rest) = parse_type(rest)
      guard rest is [RBracket, .. rest] else {
        raise ParseError(
          "Expected ']' after generic type argument, got \{rest[0]}",
        )
      }
      (Generic(name, type_arg), rest)
    }
    [UpperIdentifier(name), .. rest] => (UserDefined(name), rest)
    tokens =>
      raise ParseError("Unexpected token while parsing type: \{tokens[0]}")
  }
}

///|
pub fn parse_struct_decl(
  tokens : ArrayView[Token],
) -> (StructDef, ArrayView[Token]) raise ParseError {
  guard tokens is [Struct, UpperIdentifier(id), .. rest] else {
    raise ParseError(
      "Expected upper case struct name after 'struct', got \{tokens[1]}",
    )
  }
  let (user_defined_type, rest) = if rest
    is [LBracket, UpperIdentifier(type_), RBracket, .. r] {
    (Some(UserDefined(type_)), r)
  } else {
    (None, rest)
  }
  guard rest is [LCurlyBracket, .. rest] else {
    raise ParseError("Expected '{' after struct name, got \{rest[0]}")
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
        _ =>
          raise ParseError(
            "Expected ';' or '}' after struct field, got \{r[0]}",
          )
      }
    }
    rest =>
      raise ParseError("Unexpected token in struct field list, got \{rest[0]}")
  }
}

///|
pub fn parse_enum_decl(
  tokens : ArrayView[Token],
) -> (EnumDef, ArrayView[Token]) raise ParseError {
  guard tokens is [Enum, UpperIdentifier(id), .. rest] else {
    raise ParseError(
      "Expected upper case enum name after 'enum', got \{tokens[1]}",
    )
  }
  let (user_defined_type, rest) = if rest
    is [LBracket, UpperIdentifier(type_), RBracket, .. r] {
    (Some(UserDefined(type_)), r)
  } else {
    (None, rest)
  }
  guard rest is [LCurlyBracket, .. rest] else {
    raise ParseError("Expected '{' after enum name, got \{rest[0]}")
  }
  let variants = []
  loop rest {
    [RCurlyBracket, .. r] => ({ id, user_defined_type, variants }, r)
    [UpperIdentifier(variant_name), .. r] => {
      let variant_types = []
      let r = if r is [LParen, .. r] {
        loop r {
          [RParen, .. r] => r
          r => {
            let (variant_type, r) = parse_type(r)
            variant_types.push(variant_type)
            match r {
              [Comma, .. r] => continue r
              [RParen, ..] => continue r
              _ =>
                raise ParseError(
                  "Expected ',' or ')' in enum variant type list, got \{r[0]}",
                )
            }
          }
        }
      } else {
        r
      }
      variants.push((variant_name, variant_types))
      match r {
        [Semicolon, .. r] => continue r
        [RCurlyBracket, ..] => continue r
        _ =>
          raise ParseError(
            "Expected ';' or '}' after enum variant, got \{r[0]}",
          )
      }
    }
    rest =>
      raise ParseError("Unexpected token in enum variant list, got \{rest[0]}")
  }
}

///|
pub fn parse_optional_type_annotation(
  tokens : ArrayView[Token],
) -> (Type?, ArrayView[Token]) raise ParseError {
  if tokens is [Colon, .. r] {
    let (t, r) = parse_type(r)
    (Some(t), r)
  } else {
    (None, tokens)
  }
}

///|
pub fn parse_let_stmt_type_expr(
  tokens : ArrayView[Token],
) -> (Type?, Expr, ArrayView[Token]) raise ParseError {
  let (type_, rest) = parse_optional_type_annotation(tokens)
  guard rest is [Assign, .. rest] else {
    raise ParseError(
      "Expected '=' after identifier or type annotation in let declaration, got \{rest[0]}",
    )
  }
  let (expr, rest) = parse_expr(rest)
  guard rest is [Semicolon, .. rest] else {
    raise ParseError("Expected ';' after let statement, got \{rest[0]}")
  }
  (type_, expr, rest)
}

///|
/// Returns `(Stmt, is_end_expr, rest_tokens)`.
/// Semicolon is consumed for statements.
/// End expr is wrapped in `Stmt::Expr`.
pub fn parse_stmt_or_expr_end(
  tokens : ArrayView[Token],
) -> (Stmt, Bool, ArrayView[Token]) raise ParseError {
  match tokens {

    // let_tuple_stmt
    [Let, LParen, .. rest] => {
      let bindings : Array[Binding] = []
      let rest = loop rest {
        [RParen, .. r] => r
        [LowerIdentifier(_) | UpperIdentifier(_) | Wildcard as binding, .. r] => {
          bindings.push(
            match binding {
              LowerIdentifier(name) | UpperIdentifier(name) => Identifier(name)
              Wildcard => Wildcard
              _ => panic()
            },
          )
          match r {
            [Comma, .. r] => continue r
            [RParen, ..] => continue r
            _ =>
              raise ParseError(
                "Expected ',' or ')' after let binding, got \{r[0]}",
              )
          }
        }
        rest =>
          raise ParseError(
            "Unexpected token in let tuple binding list, got \{rest[0]}",
          )
      }
      let (type_, expr, rest) = parse_let_stmt_type_expr(rest)
      (Let(Tuple(bindings), type_, expr), false, rest)
    }

    // let_mut_stmt
    [Let, Mut, LowerIdentifier(id) | UpperIdentifier(id), .. rest] => {
      let (type_, expr, rest) = parse_let_stmt_type_expr(rest)
      (LetMut(id, type_, expr), false, rest)
    }

    // let_stmt
    [Let, LowerIdentifier(_) | UpperIdentifier(_) | Wildcard as b, .. rest] => {
      let binding : Binding = match b {
        LowerIdentifier(name) | UpperIdentifier(name) => Identifier(name)
        Wildcard => Wildcard
        _ => panic()
      }
      let (type_, expr, rest) = parse_let_stmt_type_expr(rest)
      (Let(binding, type_, expr), false, rest)
    }

    // nontop_fn_decl
    [Fn, LowerIdentifier(id) | UpperIdentifier(id), LParen, .. rest] => {
      let params = []
      let rest = loop rest {
        [RParen, .. r] => r
        [LowerIdentifier(param_name) | UpperIdentifier(param_name), .. r] => {
          let (param_type, r) = parse_optional_type_annotation(r)
          params.push((param_name, param_type))
          match r {
            [Comma, .. r] => continue r
            [RParen, ..] => continue r
            _ =>
              raise ParseError(
                "Expected ',' or ')' after function parameter, got \{r[0]}",
              )
          }
        }
        rest =>
          raise ParseError(
            "Unexpected token in function parameter list, got \{rest[0]}",
          )
      }
      let (return_type, rest) = if rest is [Arrow, .. r] {
        let (t, r) = parse_type(r)
        (Some(t), r)
      } else {
        (None, rest)
      }
      guard parse_block_expr(rest) is (Block(body), rest)
      (
        LocalFunction({ id, user_defined_type: None, params, return_type, body }),
        false,
        rest,
      )
    }

    // return_stmt
    [Return, Semicolon, .. rest] => (Return(Literal(Unit)), false, rest)
    [Return, .. rest] => {
      let (expr, rest) = parse_expr(rest)
      guard rest is [Semicolon, .. rest] else {
        raise ParseError("Expected ';' after return statement, got \{rest[0]}")
      }
      (Return(expr), false, rest)
    }

    // while_stmt
    [While, .. rest] => {
      let (cond_expr, rest) = parse_expr(rest)
      let stmts = []
      guard rest is [LCurlyBracket, .. rest] else {
        raise ParseError("Expected '{' after while condition, got \{rest[0]}")
      }
      loop rest {
        [RCurlyBracket, .. r] => {
          stmts.push(Expr(Literal(Unit)))
          (While(cond_expr, stmts), false, r)
        }
        r => {
          let (stmt, is_end_expr, rest) = parse_stmt_or_expr_end(r)
          if is_end_expr {
            raise ParseError(
              "Unexpected end expression \{stmt} in while statement body",
            )
          }
          stmts.push(stmt)
          continue rest
        }
      }
    }

    // assign_stmt, expr_stmt, end_expr
    _ => {
      let (expr, rest) = parse_expr(tokens)
      match rest {
        [Assign, .. r] => {
          let valid_left_value = loop expr {
            Identifier(_) => true
            FieldAccess(base, _) => continue base
            IndexAccess(base, _) => continue base
            _ => false
          }
          guard valid_left_value else {
            raise ParseError("Invalid left-hand side in assignment: \{expr}")
          }
          let (rhs_expr, r) = parse_expr(r)
          guard r is [Semicolon, .. r] else {
            raise ParseError(
              "Expected ';' after assignment statement, got \{r[0]}",
            )
          }
          (Assign(expr, rhs_expr), false, r)
        }
        [Semicolon, .. r] => (Expr(expr), false, r)
        [RCurlyBracket, ..] => (Expr(expr), true, rest)
        rest =>
          raise ParseError(
            "Expected ';' or '}' after expression statement, got \{rest[0]}",
          )
      }
    }
  }
}

///|
pub fn parse_block_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  guard tokens is [LCurlyBracket, .. rest] else {
    raise ParseError(
      "Expected '{' at start of block expression, got \{tokens[0]}",
    )
  }
  let stmts = []
  let rest = loop rest {
    [RCurlyBracket, .. r] => {
      stmts.push(Expr(Literal(Unit)))
      break r
    }
    r => {
      let (stmt, is_end_expr, r) = parse_stmt_or_expr_end(r)
      stmts.push(stmt)
      if is_end_expr {
        guard r is [RCurlyBracket, .. r] else {
          raise ParseError(
            "Expected '}' at end of block expression, got \{r[0]}",
          )
        }
        break r
      } else if r is [RCurlyBracket, .. r] {
        // Ref: syntax.typ:123-125
        // - 一个Block 块可以有返回值，块内的最后一条语句可以是一个expr，也可以是一个`stmt`，如果块的最后一个语句是一个`expr`，则该块的值就是这个 `expr` 的值。如果块的最后一个语句是一个 `stmt`，且这个块是一个`expr_stmt`，则该块的值就是这个 `stmt` 的值。
        // 例如， ```rust let a = 1; { let b = 2; a + b }``` 的值是 `3`，```rust let a = 1; { let b = 2; a + b; }``` 的值是 `3`，而```rust let a = 1; { let b = 2; let _ = a + b; }``` 的值是 `()`。
        if !(stmts is [.., Expr(_)]) {
          stmts.push(Expr(Literal(Unit)))
        }
        break r
      }
      continue r
    }
  }
  (Block(stmts), rest)
}

///|
pub fn parse_if_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  guard tokens is [If, .. rest] else {
    raise ParseError(
      "Expected 'if' at start of if expression, got \{tokens[0]}",
    )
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
pub fn parse_value_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  match tokens {

    // array_make_expr
    [Array, DoubleColon, LowerIdentifier("make"), LParen, .. rest] => {
      let (size_expr, rest) = parse_expr(rest)
      guard rest is [Comma, .. rest] else {
        raise ParseError(
          "Expected ',' after size expression in array make, got \{rest[0]}",
        )
      }
      let (init_expr, rest) = parse_expr(rest)
      guard rest is [RParen, .. rest] else {
        raise ParseError(
          "Expected ')' after init expression in array make, got \{rest[0]}",
        )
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
            _ =>
              raise ParseError(
                "Expected ',' or '}' after struct field, got \{r[0]}",
              )
          }
        }
        rest =>
          raise ParseError(
            "Unexpected token in struct construction, got \{rest[0]}",
          )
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
        r =>
          raise ParseError(
            "Expected ',' or ')' in tuple or grouped expression, got \{r[0]}",
          )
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
            [RBracket, ..] => continue r
            _ =>
              raise ParseError(
                "Expected ',' or ']' in array literal expression, got \{r[0]}",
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
    tokens =>
      raise ParseError("Unsupported value level expression: \{tokens[:3]}")
  }
}

///|
pub fn parse_get_or_apply_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  let (value, rest) = parse_value_level_expr(tokens)
  let mut result = value
  loop rest {
    [LBracket, .. r] => {
      let (index, r) = parse_expr(r)
      guard r is [RBracket, .. r] else {
        raise ParseError("Expected ']' after index expression, got \{r[0]}")
      }
      result = IndexAccess(result, index)
      continue r
    }
    [LParen, .. r] => {
      let args = []
      let rest = loop r {
        [RParen, .. r] => r
        r => {
          let (arg, r) = parse_expr(r)
          args.push(arg)
          match r {
            [Comma, .. r] => continue r
            [RParen, ..] => continue r
            _ =>
              raise ParseError(
                "Expected ',' or ')' in function call args, got \{r[0]}",
              )
          }
        }
      }
      result = FunctionCall(result, args)
      continue rest
    }
    [Dot, UpperIdentifier(field_name) | LowerIdentifier(field_name), .. r] => {
      result = FieldAccess(result, field_name)
      continue r
    }
    r => break (result, r)
  }
}

///|
pub fn parse_if_level_expr(
  tokens : ArrayView[Token],
) -> (Expr, ArrayView[Token]) raise ParseError {
  match tokens {
    [If, ..] => parse_if_expr(tokens)
    [Match, ..] => ...
    _ => parse_get_or_apply_level_expr(tokens)
  }
}

///|
pub fn parse_mul_div_level_expr(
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
pub fn parse_add_sub_level_expr(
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
pub fn parse_compare_level_expr(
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
pub fn parse_and_level_expr(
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
#alias(parse_expr)
pub fn parse_or_level_expr(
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
pub fn parse_program(tokens : Array[Token]) -> Program raise ParseError {
  let top_lets = Map::new()
  let top_functions = Map::new()
  let struct_defs = Map::new()
  let enum_defs = Map::new()
  loop tokens[:] {
    [EOF] => { top_lets, top_functions, struct_defs, enum_defs }
    [Let, LowerIdentifier(id) | UpperIdentifier(id), .. rest] => {
      let (type_, rest) = parse_optional_type_annotation(rest)
      guard rest is [Assign, .. rest] else {
        raise ParseError(
          "Expected '=' after identifier or type annotation in let declaration, got \{rest[0]}",
        )
      }
      let (expr, rest) = parse_expr(rest)
      top_lets[id] = { id, type_, expr }
      guard rest is [Semicolon, .. rest] else {
        raise ParseError(
          "Expected ';' after top let declaration, got \{rest[0]}",
        )
      }
      continue rest
    }
    [Fn, LowerIdentifier("main"), .. rest] => {
      guard parse_block_expr(rest) is (Block(body), rest)
      top_functions["main"] = {
        id: "main",
        user_defined_type: None,
        params: [],
        return_type: Some(Unit),
        body,
      }
      continue rest
    }
    [Fn, .. rest] => {
      let (user_defined_type, id, rest) = match rest {
        [
          LBracket,
          UpperIdentifier(type_),
          RBracket,
          UpperIdentifier(id)
          | LowerIdentifier(id),
          LParen,
          .. r,
        ] => {
          let user_defined_type = Some(UserDefined(type_))
          (user_defined_type, id, r)
        }
        [UpperIdentifier(id) | LowerIdentifier(id), LParen, .. r] =>
          (None, id, r)
        rest =>
          raise ParseError(
            "Expected function name (with optional type) after 'fn', got \{rest[0]}",
          )
      }
      let params = []
      let rest = loop rest {
        [RParen, .. r] => r
        [LowerIdentifier(param_name) | UpperIdentifier(param_name), Colon, .. r] => {
          let (param_type, r) = parse_type(r)
          params.push((param_name, Some(param_type)))
          match r {
            [Comma, .. r] => continue r
            [RParen, ..] => continue r
            _ =>
              raise ParseError(
                "Expected ',' or ')' after function parameter, got \{r[0]}",
              )
          }
        }
        rest =>
          raise ParseError(
            "Unexpected token in function parameter list, got \{rest[0]}",
          )
      }
      guard rest is [Arrow, .. rest] else {
        raise ParseError(
          "Expected '->' after function parameter list, got \{rest[0]}",
        )
      }
      let (return_type, rest) = parse_type(rest)
      guard parse_block_expr(rest) is (Block(body), rest)
      top_functions[id] = {
        id,
        user_defined_type,
        params,
        return_type: Some(return_type),
        body,
      }
      continue rest
    }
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
