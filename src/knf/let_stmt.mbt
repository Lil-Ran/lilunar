///|
pub fn Context::let_mut_stmt_to_knf(
  self : Context,
  let_mut_stmt : @typecheck.LetMutStmt,
) -> Array[KnfStmt] raise KnfTransformError {
  let { name, ty, expr } = let_mut_stmt
  let stmts = []
  let (init_stmts, init_knf_expr) = self.expr_to_knf(expr)
  stmts.append(init_stmts)
  let ty = self.type_to_knf(ty)
  let name = self.add_new_name(name, ty)
  stmts.push(LetMut(name, ty, init_knf_expr))
  stmts
}

///|
pub fn Context::let_stmt_to_knf(
  self : Context,
  let_stmt : @typecheck.LetStmt,
) -> Array[KnfStmt] raise KnfTransformError {
  let { pattern, ty, expr } = let_stmt
  let stmts = []
  let (init_stmts, init_knf_expr) = self.expr_to_knf(expr)
  stmts.append(init_stmts)
  let ty = self.typekind_to_knf(ty)
  match pattern.kind {
    Ident(name) => {
      let name = self.add_new_name(name, ty)
      stmts.push(Let(name, ty, init_knf_expr))
      stmts
    }
    Wildcard => {
      let name = Name::wildcard()
      stmts.push(Let(name, ty, init_knf_expr))
      stmts
    }
    Tuple(names) => {
      guard ty is Tuple(types) else {
        raise KnfTransformError("tuple pattern requires tuple type")
      }
      if init_knf_expr is TupleLiteral(elem_names) {
        guard names.length() == elem_names.length() else {
          raise KnfTransformError("tuple pattern length mismatch")
        }
        for i in 0..<names.length() {
          let elem_name = match names[i].kind {
            Ident(s) => self.add_new_name(s, types[i])
            Wildcard => Name::wildcard()
            Tuple(_) => panic()
          }
          let elem_ty = types[i]
          let value_expr = KnfExpr::Ident(elem_names[i])
          stmts.push(Let(elem_name, elem_ty, value_expr))
        }
      } else {
        // Handle non-tuple expression case
        let tmp_name = self.add_temp(ty)
        for i in 0..<names.length() {
          let elem_name = match names[i].kind {
            Ident(s) => self.add_new_name(s, types[i])
            Wildcard => Name::wildcard()
            Tuple(_) => panic()
          }
          let elem_ty = types[i]
          let value_expr = KnfExpr::ArrayAccess(
            tmp_name,
            self.expr_to_knf_name(Int(i), Int, stmts),
          )
          stmts.push(Let(elem_name, elem_ty, value_expr))
        }
      }
      stmts
    }
  }
}
