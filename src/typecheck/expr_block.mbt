///|
pub(all) struct BlockExpr {
  stmts : Array[Stmt]
  ty : TypeKind
} derive(Show)

///|
pub fn Context::check_block_expr(
  self : Context,
  block_expr : @parser.Expr,
) -> BlockExpr raise TypeCheckError {
  guard block_expr is Block(stmts) else {
    raise TypeCheckError("Expected block expression")
  }
  self.enter_scope()
  let checked_stmts = stmts.map(stmt => self.check_stmt(stmt))
  self.exit_scope()
  let stmts_count = checked_stmts.length()
  guard stmts_count > 0 && checked_stmts[stmts_count - 1].kind is ExprStmt(expr) else {
    return { stmts: checked_stmts, ty: Unit }
  }
  { stmts: checked_stmts, ty: expr.ty }
}
