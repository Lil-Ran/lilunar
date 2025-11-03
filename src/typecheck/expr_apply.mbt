///|
pub(all) struct ApplyExpr {
  kind : ApplyExprKind
  ty : TypeKind
} derive(Show)

///|
pub(all) enum ApplyExprKind {
  AtomExpr(AtomExpr)
  ArrayAccess(ApplyExpr, Expr)
  FieldAccess(ApplyExpr, String)
  Call(ApplyExpr, Array[Expr])
} derive(Show)

///|
pub fn Context::check_apply_expr(
  self : Self,
  apply_expr : @parser.Expr,
) -> ApplyExpr raise TypeCheckError {
  match apply_expr {
    Literal(_)
    | Identifier(_)
    | Tuple(_)
    | Array(_)
    | ArrayMake(_)
    | StructConstruct(_) => {
      let atom_expr = self.check_atom_expr(apply_expr)
      { kind: AtomExpr(atom_expr), ty: atom_expr.ty }
    }
    IndexAccess(base_expr, index_expr) => {
      let base_typed = self.check_apply_expr(base_expr)
      guard base_typed.ty is Array(elem_type) else {
        raise TypeCheckError("Attempting to index a non-array type.")
      }
      let index_typed = self.check_expr(index_expr)
      guard index_typed.ty is Int else {
        raise TypeCheckError("Array index must be of type Int.")
      }
      { kind: ArrayAccess(base_typed, index_typed), ty: elem_type }
    }
    FieldAccess(base_expr, field_name) => {
      let base_typed = self.check_apply_expr(base_expr)
      match base_typed.ty {
        Array(t) =>
          {
            kind: FieldAccess(base_typed, field_name),
            ty: match field_name {
              "length" => Function([], Int)
              "push" => Function([t], Unit)
              _ => raise TypeCheckError("Array has no method '\{field_name}'.")
            },
          }
        Struct(struct_name) => {
          let struct_def = self.struct_defs.get(struct_name).unwrap()
          let field_type = struct_def
            .get_field_type(field_name)
            .or_error(
              TypeCheckError(
                "Struct '\{struct_name}' has no field '\{field_name}'.",
              ),
            )
          { kind: FieldAccess(base_typed, field_name), ty: field_type.kind }
        }
        t => raise TypeCheckError("Attempting to access field of type '\{t}'.")
      }
    }
    FunctionCall(callee_expr, arg_exprs) => {
      let callee_typed = self.check_apply_expr(callee_expr)
      guard callee_typed.ty is Function(param_types, return_type) else {
        raise TypeCheckError("Attempting to call a non-function type.")
      }
      let args_count = arg_exprs.length()
      guard param_types.length() == args_count else {
        raise TypeCheckError(
          "Function called with incorrect number of arguments.",
        )
      }
      let args_typed = []
      for i in 0..<args_count {
        let arg_typed = self.check_expr(arg_exprs[i])
        guard self.is_type_compatible(param_types[i], arg_typed.ty) else {
          raise TypeCheckError(
            "Type of argument \{i + 1} does not match function parameter type.",
          )
        }
        args_typed.push(arg_typed)
      }
      {
        kind: Call(callee_typed, args_typed),
        ty: self.deref_type_var(return_type),
      }
    }
    e => raise TypeCheckError("Unsupported apply expression \{e}")
  }
}
