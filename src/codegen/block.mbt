///|
pub fn Context::block_codegen(
  self : Self,
  block : @knf.KnfBlock,
) -> &@llvm.Value? raise {
  guard block.stmts is [.. stmts, ExprStmt(expr)] else {
    raise CodegenError("Block must end with an expression statement")
  }
  for stmt in stmts {
    self.stmt_codegen(stmt)
  }
  self.expr_codegen(expr)
}
