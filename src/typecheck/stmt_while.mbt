///|
pub(all) struct WhileStmt {
  cond : Expr
  body : BlockExpr
} derive(Show)

///|
pub fn Context::check_while_stmt(
  self : Context,
  while_stmt : @parser.Stmt,
) -> WhileStmt raise TypeCheckError {
  guard while_stmt is While(cond_expr, body_expr) else {
    raise TypeCheckError("Expected while statement")
  }
  let cond = self.check_expr(cond_expr)
  guard self.is_type_compatible(cond.ty, Bool) else {
    raise TypeCheckError("while condition must be of type Bool, got \{cond.ty}")
  }
  guard self.check_expr(Block(body_expr)) is { kind: BlockExpr(body_block), .. } else {
    raise TypeCheckError("while body must be a block expression")
  }
  { cond, body: body_block }
}
