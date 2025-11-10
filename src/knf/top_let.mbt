///|
pub(all) struct KnfTopLet {
  name : Name
  ty : Type
  expr : KnfExpr
  init_stmts : Array[KnfStmt]
}

///|
pub fn Context::top_let_to_knf(
  self : Context,
  top_let : @typecheck.TopLet,
) -> KnfTopLet raise KnfTransformError {
  let { name, ty, expr } = top_let
  let (init_stmts, expr) = self.expr_to_knf(expr)
  let ty = self.type_to_knf(ty)
  let name = self.add_new_name(name, ty)
  self.globals.set(top_let.name, ty)
  { name, ty, expr, init_stmts }
}

///|
pub impl Show for KnfTopLet with output(self, logger) {
  let { name, ty, expr, init_stmts } = self
  for stmt in init_stmts {
    logger.write_string("  \{stmt};")
  }
  logger.write_string("let \{name} : \{ty} = \{expr};")
}
