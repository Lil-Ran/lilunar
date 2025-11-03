///|
pub(all) struct Type {
  kind : TypeKind
  mutable : Bool
} derive(Show)

///|
pub(all) enum TypeKind {
  Unit
  Bool
  Int
  Double
  Tuple(Array[TypeKind])
  Array(TypeKind)
  Function(Array[TypeKind], TypeKind)
  Struct(String)
  Any
  TypeVar(Int)
} derive(Eq, Hash)

///|
pub fn Context::check_parser_type(
  self : Context,
  ty : @parser.Type,
  mutable? : Bool = false,
) -> Type raise TypeCheckError {
  match ty {
    UserDefined(name) => {
      if self.type_env.get("$Generic$\{name}") is Some(t) {
        return t
      }
      if !self.struct_defs.contains(name) {
        raise TypeCheckError("Undefined type: \{name}")
      }
      { kind: Struct(name), mutable }
    }
    Function(param_types, return_type) => {
      let param_types = param_types.map(param_type => self.check_parser_type(
          param_type,
        ).kind)
      let return_type = self.check_parser_type(return_type).kind
      { kind: Function(param_types, return_type), mutable }
    }
    Tuple(types) =>
      {
        kind: Tuple(types.map(type_ => self.check_parser_type(type_).kind)),
        mutable,
      }
    Array(elem_type) =>
      { kind: Array(self.check_parser_type(elem_type).kind), mutable }
    Double => { kind: Double, mutable }
    Int => { kind: Int, mutable }
    Bool => { kind: Bool, mutable }
    Unit => { kind: Unit, mutable }
    Generic(_) => ...
  }
}

///|
pub fn Context::deref_type_var(self : Context, ty : TypeKind) -> TypeKind {
  match ty {
    TypeVar(r) if self.type_vars[r] == TypeVar(r) => ty
    TypeVar(r) => self.deref_type_var(self.type_vars[r]) // 要求不能有环
    Tuple(elem_types) =>
      Tuple(elem_types.map(typekind => self.deref_type_var(typekind)))
    Array(elem_type) => Array(self.deref_type_var(elem_type))
    Function(param_types, return_type) =>
      Function(
        param_types.map(typekind => self.deref_type_var(typekind)),
        self.deref_type_var(return_type),
      )
    _ => ty
  }
}

///|
pub fn Context::is_type_compatible(
  self : Context,
  a : TypeKind,
  b : TypeKind,
) -> Bool {
  fn set_type_vars(self : Context, id : Int, target : TypeKind) -> Unit {
    if target == TypeVar(id) {
      return
    }
    for var_id, var_type in self.type_vars {
      if var_type == TypeVar(id) {
        self.type_vars[var_id] = target
        set_type_vars(self, var_id, target)
      }
    }
  }

  let deref_a = self.deref_type_var(a)
  let deref_b = self.deref_type_var(b)
  match (deref_a, deref_b) {
    (TypeVar(id_a), TypeVar(id_b)) => {
      if id_a != id_b {
        set_type_vars(self, id_a, TypeVar(id_b))
      }
      true
    }
    (TypeVar(id), other) | (other, TypeVar(id)) => {
      set_type_vars(self, id, other)
      true
    }
    (Unit, Unit) => true
    (Bool, Bool) => true
    (Int, Int) => true
    (Double, Double) => true
    (Tuple(types_a), Tuple(types_b)) => {
      if types_a.length() != types_b.length() {
        return false
      }
      let mut result = true
      for i in 0..<types_a.length() {
        if !self.is_type_compatible(types_a[i], types_b[i]) {
          result = false
        }
      }
      result
    }
    (Array(elem_a), Array(elem_b)) => self.is_type_compatible(elem_a, elem_b)
    (Function(params_a, ret_a), Function(params_b, ret_b)) => {
      if params_a.length() != params_b.length() {
        return false
      }
      let mut result = true
      for i in 0..<params_a.length() {
        if !self.is_type_compatible(params_a[i], params_b[i]) {
          result = false
        }
      }
      self.is_type_compatible(ret_a, ret_b) && result
    }
    (Struct(name_a), Struct(name_b)) => name_a == name_b
    (Any, _) | (_, Any) => true
    _ => false
  }
}

///|
pub impl Show for TypeKind with output(self, logger) {
  let s = match self {
    Unit => "Unit"
    Bool => "Bool"
    Int => "Int"
    Double => "Double"
    Tuple(types) => {
      let inner = types.map(typekind => typekind.to_string()).join(", ")
      "(\{inner})"
    }
    Array(elem_type) => "Array[\{elem_type.to_string()}]"
    Function(param_types, return_type) => {
      let params = param_types.map(typekind => typekind.to_string()).join(", ")
      "(\{params}) -> \{return_type.to_string()}"
    }
    Struct(name) => "\{name}"
    Any => "Any"
    TypeVar(name) => "TypeVar(\{name})"
  }
  logger.write_string(s)
}
