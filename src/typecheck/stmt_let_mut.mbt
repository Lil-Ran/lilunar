///|
pub(all) struct LetMutStmt {
  name : String
  ty : Type
  expr : Expr
} derive(Show)

///|
pub fn Context::check_let_mut_stmt(
  self : Context,
  stmt : @parser.Stmt,
) -> LetMutStmt raise TypeCheckError {
  guard stmt is LetMut(name, ty, expr) else {
    raise TypeCheckError("Expected LetMutStmt.")
  }
  let expr_typed = self.check_expr(expr)
  let mut result_ty = expr_typed.ty
  if ty is Some(ty) {
    result_ty = self.check_parser_type(ty).kind
    guard self.is_type_compatible(result_ty, expr_typed.ty) else {
      raise TypeCheckError(
        "Type annotation does not match expression type for variable '\{name}'.",
      )
    }
  }
  result_ty = self.deref_type_var(result_ty)
  self.type_env.set(name, { kind: result_ty, mutable: true })
  { name, ty: { kind: result_ty, mutable: true }, expr: expr_typed }
}
