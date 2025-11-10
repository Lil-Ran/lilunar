///|
pub(all) struct AtomExpr {
  kind : AtomExprKind
  ty : TypeKind
} derive(Show)

///|
pub(all) enum AtomExprKind {
  Int(Int) // 1, 42, etc
  Double(Double) // 1.0, 3.14, etc
  Bool(Bool) // true | false
  Unit // ()
  Ident(String) // var
  Tuple(Array[Expr]) // (expr, expr, ...)
  Array(Array[Expr]) // [expr, expr, ...]
  ArrayMake(Expr, Expr) // Array::make(size, init)
  StructConstruct(StructConstructExpr) // StructName::{ field: expr, ... }
} derive(Show)

///|
pub(all) struct StructConstructExpr {
  name : String
  fields : Array[(String, Expr)]
} derive(Show)

///|
pub fn Context::check_atom_expr(
  self : Self,
  atom_expr : @parser.Expr,
) -> AtomExpr raise TypeCheckError {
  match atom_expr {
    Literal(Int(v)) => { kind: Int(v), ty: Int }
    Literal(Double(v)) => { kind: Double(v), ty: Double }
    Literal(Bool(v)) => { kind: Bool(v), ty: Bool }
    Literal(Unit) => { kind: Unit, ty: Unit }
    Identifier(name) => {
      let var_type = self.lookup_type(name)
      match var_type {
        Some(ty) => { kind: Ident(name), ty: ty.kind }
        None => raise TypeCheckError("Undefined variable: \{name}")
      }
    }
    Tuple(elems) => {
      let exprs = []
      let types = []
      for expr in elems {
        let typed_expr = self.check_expr(expr)
        exprs.push(typed_expr)
        types.push(typed_expr.ty)
      }
      { kind: Tuple(exprs), ty: Tuple(types) }
    }
    Array([]) => { kind: Array([]), ty: Array(self.new_type_var()) }
    Array([first_elem, .. other_elems]) => {
      let first_elem = self.check_expr(first_elem)
      let elem_type = first_elem.ty
      let exprs = [first_elem]
      for expr in other_elems {
        let typed_expr = self.check_expr(expr)
        if !self.is_type_compatible(elem_type, typed_expr.ty) {
          raise TypeCheckError(
            "Incompatible types in array expression: \{typed_expr.ty} is not \{elem_type}",
          )
        }
        exprs.push(typed_expr)
      }
      { kind: Array(exprs), ty: Array(elem_type) }
    }
    ArrayMake(size_expr, init_expr) => {
      let size_typed = self.check_expr(size_expr)
      guard size_typed.ty is Int else {
        raise TypeCheckError("Array size must be of type Int.")
      }
      let init_typed = self.check_expr(init_expr)
      { kind: ArrayMake(size_typed, init_typed), ty: Array(init_typed.ty) }
    }
    StructConstruct(name, fields) => {
      let def = self.struct_defs
        .get(name)
        .or_error(TypeCheckError("Undefined struct: \{name}"))
      let field_exprs = []
      for field in fields {
        let (field_name, field_expr) = field
        for existing_field in field_exprs {
          let (existing_field_name, _) = existing_field
          if existing_field_name == field_name {
            raise TypeCheckError(
              "Duplicate field '\{field_name}' in struct '\{name}' construction.",
            )
          }
        }
        let expected_type = def
          .get_field_type(field_name)
          .or_error(
            TypeCheckError(
              "Struct '\{name}' has no field named '\{field_name}'.",
            ),
          )
        let typed_expr = self.check_expr(field_expr)
        if !self.is_type_compatible(expected_type.kind, typed_expr.ty) {
          raise TypeCheckError(
            "Type mismatch for field '\{field_name}' in struct '\{name}'.",
          )
        }
        field_exprs.push((field_name, typed_expr))
      }
      guard field_exprs.length() == def.fields.length() else {
        raise TypeCheckError("Struct '\{name}' construction missing fields.")
      }
      { kind: StructConstruct({ name, fields: field_exprs }), ty: Struct(name) }
    }
    e => raise TypeCheckError("Unsupported atom expression \{e}")
  }
}
