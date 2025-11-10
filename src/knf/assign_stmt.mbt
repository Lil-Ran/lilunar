///|
pub fn Context::assign_stmt_to_knf(
  self : Context,
  assign_stmt : @typecheck.AssignStmt,
) -> Array[KnfStmt] raise KnfTransformError {
  let { left_value, expr } = assign_stmt
  let stmts = []
  let (expr_stmts, expr_knf_expr) = self.expr_to_knf(expr)
  stmts.append(expr_stmts)
  let expr_ty = self.typekind_to_knf(expr.ty)
  let (left_value_stmts, left_value_knf_expr) = self.left_value_to_knf(
    left_value,
  )
  stmts.append(left_value_stmts)
  match left_value_knf_expr {
    Ident(name) => stmts.push(Assign(name, expr_knf_expr))
    ArrayAccess(array_name, index_name) =>
      stmts.push(ArrayPut(array_name, index_name, expr_knf_expr))
    FieldAccess(struct_name, field_name) =>
      stmts.push(
        StructFieldSet(
          struct_name,
          field_name,
          self.expr_to_knf_name(expr_knf_expr, expr_ty, stmts),
        ),
      )
    _ => panic() // left_value_to_knf should not produce other kinds
  }
  stmts
}

///|
pub fn Context::left_value_to_knf(
  self : Context,
  left_value : @typecheck.LeftValue,
) -> (Array[KnfStmt], KnfExpr) raise KnfTransformError {
  match left_value.kind {
    Ident(name_str) => {
      let (name, _) = self
        .lookup_name(name_str)
        .or_error(
          KnfTransformError("undefined identifier in left value: \{name_str}"),
        )
      ([], Ident(name))
    }
    ArrayAccess(array_expr, index_expr) => {
      let stmts = []
      let (array_stmts, array_knf_expr) = self.left_value_to_knf(array_expr)
      stmts.append(array_stmts)
      let array_ty = self.type_to_knf(array_expr.ty)
      let array_name = self.expr_to_knf_name(array_knf_expr, array_ty, stmts)
      let (index_stmts, index_knf_expr) = self.expr_to_knf(index_expr)
      stmts.append(index_stmts)
      let index_ty = self.typekind_to_knf(index_expr.ty)
      let index_name = self.expr_to_knf_name(index_knf_expr, index_ty, stmts)
      (stmts, ArrayAccess(array_name, index_name))
    }
    FieldAccess(struct_expr, field_name) => {
      let stmts = []
      let (struct_stmts, struct_knf_expr) = self.left_value_to_knf(struct_expr)
      stmts.append(struct_stmts)
      let struct_ty = self.type_to_knf(struct_expr.ty)
      let struct_name = self.expr_to_knf_name(struct_knf_expr, struct_ty, stmts)
      (stmts, FieldAccess(struct_name, field_name))
    }
  }
}
