///|
pub fn Context::apply_expr_to_knf(
  self : Context,
  apply_expr : @typecheck.ApplyExpr,
) -> (Array[KnfStmt], KnfExpr) raise KnfTransformError {
  match apply_expr.kind {
    AtomExpr(atom_expr) => self.atom_expr_to_knf(atom_expr)
    ArrayAccess(array_expr, index_expr) => {
      let stmts = []
      let (array_stmts, array_knf_expr) = self.apply_expr_to_knf(array_expr)
      stmts.append(array_stmts)
      let array_name = self.expr_to_knf_name(
        array_knf_expr,
        self.typekind_to_knf(array_expr.ty),
        stmts,
      )
      let (index_stmts, index_knf_expr) = self.expr_to_knf(index_expr)
      stmts.append(index_stmts)
      let index_name = self.expr_to_knf_name(
        index_knf_expr,
        self.typekind_to_knf(index_expr.ty),
        stmts,
      )
      let knf_expr = ArrayAccess(array_name, index_name)
      (stmts, knf_expr)
    }
    FieldAccess(struct_expr, field_name) => {
      let stmts = []
      let (struct_stmts, struct_knf_expr) = self.apply_expr_to_knf(struct_expr)
      stmts.append(struct_stmts)
      let struct_name = self.expr_to_knf_name(
        struct_knf_expr,
        self.typekind_to_knf(struct_expr.ty),
        stmts,
      )
      let knf_expr = FieldAccess(struct_name, field_name)
      (stmts, knf_expr)
    }
    Call(callee_expr, arg_exprs) => {
      let stmts = []
      let (callee_stmts, callee_knf_expr) = self.apply_expr_to_knf(callee_expr)
      stmts.append(callee_stmts)
      let callee_name = self.expr_to_knf_name(
        callee_knf_expr,
        self.typekind_to_knf(callee_expr.ty),
        stmts,
      )
      let arg_names = []
      for arg_expr in arg_exprs {
        let (arg_stmts, arg_knf_expr) = self.expr_to_knf(arg_expr)
        stmts.append(arg_stmts)
        let arg_name = self.expr_to_knf_name(
          arg_knf_expr,
          self.typekind_to_knf(arg_expr.ty),
          stmts,
        )
        arg_names.push(arg_name)
      }
      let knf_expr = Call(callee_name, arg_names)
      (stmts, knf_expr)
    }
  }
}

///|
pub fn Context::atom_expr_to_knf(
  self : Context,
  atom_expr : @typecheck.AtomExpr,
) -> (Array[KnfStmt], KnfExpr) raise KnfTransformError {
  let { kind, ty } = atom_expr
  match kind {
    Int(v) => ([], Int(v))
    Double(v) => ([], Double(v))
    Bool(v) => ([], Bool(v))
    Unit => ([], Unit)
    Ident(s) => {
      guard self.lookup_name(s) is Some((name, _)) else {
        raise KnfTransformError("undefined identifier in atom expression: \{s}")
      }
      ([], Ident(name))
    }
    Array(elems) => {
      guard ty is Array(elem_ty) else {
        raise KnfTransformError("expected array type in array literal")
      }
      let stmts = []
      let elem_names = []
      for elem in elems {
        let (elem_stmts, elem_expr) = self.expr_to_knf(elem)
        stmts.append(elem_stmts)
        let elem_name = self.expr_to_knf_name(
          elem_expr,
          self.typekind_to_knf(elem.ty),
          stmts,
        )
        elem_names.push(elem_name)
      }
      (stmts, ArrayLiteral(self.typekind_to_knf(elem_ty), elem_names))
    }
    Tuple(elems) => {
      let stmts = []
      let elem_names = []
      for elem in elems {
        let (elem_stmts, elem_expr) = self.expr_to_knf(elem)
        stmts.append(elem_stmts)
        let elem_name = self.expr_to_knf_name(
          elem_expr,
          self.typekind_to_knf(elem.ty),
          stmts,
        )
        elem_names.push(elem_name)
      }
      (stmts, TupleLiteral(elem_names))
    }
    ArrayMake(size_expr, init_expr) => {
      let stmts = []
      let (size_stmts, size_knf_expr) = self.expr_to_knf(size_expr)
      stmts.append(size_stmts)
      let size_name = self.expr_to_knf_name(
        size_knf_expr,
        self.typekind_to_knf(size_expr.ty),
        stmts,
      )
      let (init_stmts, init_knf_expr) = self.expr_to_knf(init_expr)
      stmts.append(init_stmts)
      let init_name = self.expr_to_knf_name(
        init_knf_expr,
        self.typekind_to_knf(init_expr.ty),
        stmts,
      )
      (stmts, ArrayMake(size_name, init_name))
    }
    StructConstruct({ name, fields }) => {
      let stmts = []
      let init_names = []
      for field in fields {
        let (field_name, field_expr) = field
        let (field_stmts, field_knf_expr) = self.expr_to_knf(field_expr)
        stmts.append(field_stmts)
        let field_name_knf = self.expr_to_knf_name(
          field_knf_expr,
          self.typekind_to_knf(field_expr.ty),
          stmts,
        )
        init_names.push((field_name, field_name_knf))
      }
      (stmts, CreateStruct(name, init_names))
    }
  }
}
