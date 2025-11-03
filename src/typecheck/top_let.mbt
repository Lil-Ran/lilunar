///|
pub(all) struct TopLet {
  name : String
  ty : Type
  expr : Expr
} derive(Show)

///|
pub fn Context::check_top_let(
  self : Context,
  top_let : @parser.TopLet,
) -> TopLet raise TypeCheckError {
  let { id: name, type_: ty, expr } = top_let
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
  self.type_env.set(name, { kind: result_ty, mutable: false })
  { name, ty: { kind: result_ty, mutable: false }, expr: expr_typed }
}
