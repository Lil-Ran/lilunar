///|
pub(all) struct IfExpr {
  cond : Expr
  then_block : BlockExpr
  else_block : Expr?
  ty : TypeKind
} derive(Show)

///|
pub fn Context::check_if_expr(
  self : Context,
  if_expr : @parser.Expr,
) -> IfExpr raise TypeCheckError {
  guard if_expr is If(cond, then_block, else_block) else {
    raise TypeCheckError("Expected if expression")
  }
  let cond = self.check_expr(cond)
  guard self.is_type_compatible(cond.ty, Bool) else {
    raise TypeCheckError("if condition must be of type Bool, got \{cond.ty}")
  }
  guard self.check_expr(then_block) is { kind: BlockExpr(then_block), .. } else {
    raise TypeCheckError("then block must be a block expression")
  }
  let else_block = match else_block {
    Some(else_expr) => {
      let checked_else = self.check_expr(else_expr)
      guard self.is_type_compatible(checked_else.ty, then_block.ty) else {
        raise TypeCheckError(
          "else block type \{checked_else.ty} does not match then block type \{then_block.ty}",
        )
      }
      Some(checked_else)
    }
    None => {
      guard self.is_type_compatible(then_block.ty, Unit) else {
        raise TypeCheckError(
          "if expression without else block must have then block of type Unit, got \{then_block.ty}",
        )
      }
      None
    }
  }
  let ty = self.deref_type_var(then_block.ty)
  { cond, then_block, else_block, ty }
}
