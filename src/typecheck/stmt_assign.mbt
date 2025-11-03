///|
pub(all) struct LeftValue {
  kind : LeftValueKind
  ty : Type
} derive(Show)

///|
pub(all) enum LeftValueKind {
  Ident(String)
  ArrayAccess(LeftValue, Expr)
  FieldAccess(LeftValue, String)
} derive(Show)

///|
pub(all) struct AssignStmt {
  left_value : LeftValue
  expr : Expr
} derive(Show)

///|
pub fn Context::check_left_value(
  self : Context,
  lv : @parser.Expr,
) -> LeftValue raise TypeCheckError {
  match lv {
    Identifier(name) => {
      guard self.lookup_type(name) is Some(var_info) else {
        raise TypeCheckError("Undefined variable '\{name}'.")
      }
      { kind: Ident(name), ty: var_info }
    }
    IndexAccess(base, index_expr) => {
      let base_typed = self.check_left_value(base)
      let index_typed = self.check_expr(index_expr)
      guard index_typed.ty is Int else {
        raise TypeCheckError("Array index must be of type Int.")
      }
      guard base_typed.ty.kind is Array(elem_type) else {
        raise TypeCheckError("Base of array access is not an array.")
      }
      {
        kind: ArrayAccess(base_typed, index_typed),
        ty: { kind: elem_type, mutable: true }, // MiniMoonBit Array elements are always mutable
      }
    }
    FieldAccess(base, field_name) => {
      let base_typed = self.check_left_value(base)
      guard base_typed.ty.kind is Struct(name) else {
        raise TypeCheckError("Base of field access is not a struct.")
      }
      let field_type = self.struct_defs
        .get(name)
        .or_error(TypeCheckError("Undefined struct: \{name}"))
        .get_field_type(field_name)
        .or_error(TypeCheckError("Struct has no field named '\{field_name}'."))
      {
        kind: FieldAccess(base_typed, field_name),
        ty: { kind: field_type.kind, mutable: base_typed.ty.mutable },
      }
    }
    lv => raise TypeCheckError("Invalid left value expression: \{lv}")
  }
}

///|
pub fn Context::check_assign_stmt(
  self : Context,
  assign_stmt : @parser.Stmt,
) -> AssignStmt raise TypeCheckError {
  guard assign_stmt is Assign(left_value, expr) else {
    raise TypeCheckError("Expected AssignStmt.")
  }
  let left_value_typed = self.check_left_value(left_value)
  guard left_value_typed.ty.mutable else {
    raise TypeCheckError("Cannot assign to immutable left value \{left_value}.")
  }
  let expr_typed = self.check_expr(expr)
  guard self.is_type_compatible(expr_typed.ty, left_value_typed.ty.kind) else {
    raise TypeCheckError(
      "Cannot assign value of type \{expr_typed.ty} to variable of type \{left_value_typed.ty}.",
    )
  }
  { left_value: left_value_typed, expr: expr_typed }
}
