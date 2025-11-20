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
  guard checked_stmts is [.., { kind: ExprStmt(expr) }] else {
    checked_stmts.push({
      kind: ExprStmt({
        kind: ApplyExpr({ kind: AtomExpr({ kind: Unit, ty: Unit }), ty: Unit }),
        ty: Unit,
      }),
    })
    { stmts: checked_stmts, ty: Unit }
  }
  // if checked_stmts is [.., { kind: ReturnStmt(ret) }] {
  //   { stmts: checked_stmts, ty: ret.ty }
  // } else if checked_stmts is [.., stmt1, stmt2] &&
  //   stmt2.kind is ExprStmt({ ty: Unit, .. }) &&
  //   stmt1.kind is ReturnStmt(ret) {
  //   { stmts: checked_stmts, ty: ret.ty }
  // } else {
  { stmts: checked_stmts, ty: expr.ty }
  // }
}
