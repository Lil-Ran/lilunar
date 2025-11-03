///|
pub(all) struct LetStmt {
  pattern : Pattern
  ty : TypeKind
  expr : Expr
} derive(Show)

///|
pub(all) struct Pattern {
  kind : PatternKind
} derive(Show, Eq)

///|
pub(all) enum PatternKind {
  Wildcard
  Ident(String)
  Tuple(Array[Pattern])
} derive(Show, Eq)

///|
pub fn Context::check_let_stmt(
  self : Context,
  let_stmt : @parser.Stmt,
) -> LetStmt raise TypeCheckError {
  guard let_stmt is Let(pattern, ty, expr) else {
    raise TypeCheckError("Expected LetStmt.")
  }
  let expr_typed = self.check_expr(expr)
  let mut result_ty = expr_typed.ty
  if ty is Some(ty) {
    result_ty = self.check_parser_type(ty).kind
    guard self.is_type_compatible(result_ty, expr_typed.ty) else {
      raise TypeCheckError(
        "Type annotation does not match expression type for pattern '\{pattern}'.",
      )
    }
  }
  let pattern = parser_pattern_map(pattern)
  result_ty = self.deref_type_var(result_ty)
  self.set_pattern_types(pattern, result_ty)
  { pattern, ty: result_ty, expr: expr_typed }
}

///|
pub fn Context::set_pattern_types(
  self : Context,
  pattern : Pattern,
  ty : TypeKind,
) -> Unit raise TypeCheckError {
  match pattern.kind {
    Ident(name) => self.type_env.set(name, { kind: ty, mutable: false })
    Wildcard => ()
    Tuple(patterns) => {
      guard ty is Tuple(elem_types) else {
        raise TypeCheckError("Type mismatch for tuple pattern.")
      }
      guard patterns.length() == elem_types.length() else {
        raise TypeCheckError("Tuple pattern length does not match type.")
      }
      for i in 0..<patterns.length() {
        self.set_pattern_types(patterns[i], elem_types[i])
      }
    }
  }
}

///|
pub fn parser_pattern_map(pattern : @parser.Binding) -> Pattern {
  match pattern {
    Identifier(name) => { kind: Ident(name) }
    Wildcard => { kind: Wildcard }
    Tuple(bindings) => {
      let patterns = bindings.map(binding => parser_pattern_map(binding))
      { kind: Tuple(patterns) }
    }
  }
}
