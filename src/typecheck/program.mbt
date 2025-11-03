///|
pub(all) suberror TypeCheckError String derive(Show)

///|
pub(all) struct Env {
  local_ : Map[String, Type]
  parent : Env?
}

///|
pub fn Env::new(parent? : Env? = None) -> Env {
  { local_: Map::new(), parent }
}

///|
pub fn Env::get(self : Env, name : String) -> Type? {
  match self.local_.get(name) {
    Some(t) => Some(t)
    None =>
      match self.parent {
        Some(p) => p.get(name)
        None => None
      }
  }
}

///|
pub fn Env::set(self : Env, name : String, t : Type) -> Unit {
  self.local_.set(name, t)
}

///|
pub(all) struct Context {
  mut type_env : Env
  type_vars : Map[Int, TypeKind]
  struct_defs : Map[String, StructDef]
  func_types : Map[String, TypeKind]
  mut current_func_ret_ty : TypeKind?
}

///|
pub fn Context::new() -> Context {
  {
    type_env: Env::new(),
    type_vars: Map::new(),
    struct_defs: Map::new(),
    func_types: Map::new(),
    current_func_ret_ty: None,
  }
}

///|
pub fn Context::new_type_var(self : Context) -> TypeKind {
  let type_var_id = self.type_vars.length()
  self.type_vars.set(type_var_id, TypeVar(type_var_id))
  TypeVar(type_var_id)
}

///|
pub fn Context::lookup_type(self : Context, name : String) -> Type? {
  let looked = self.type_env.get(name)
  if looked is None {
    return None
  }
  let { kind, mutable } = looked.unwrap()
  let deref_kind = self.deref_type_var(kind)
  Some({ kind: deref_kind, mutable })
}

///|
pub fn Context::enter_scope(self : Self) -> Unit {
  let sub_env = Env::new(parent=Some(self.type_env))
  self.type_env = sub_env
}

///|
pub fn Context::exit_scope(self : Context) -> Unit {
  self.type_env = match self.type_env.parent {
    Some(p) => p
    None => self.type_env
  }
}

///|
pub fn Context::set_current_func_ret_ty(self : Context, ty : TypeKind) -> Unit {
  self.current_func_ret_ty = Some(ty)
}

///|
pub(all) struct Program {
  top_lets : Map[String, TopLet]
  top_functions : Map[String, TopFunction]
  struct_defs : Map[String, StructDef]
} derive(Show)

///|
pub fn Context::check_program(
  self : Context,
  program : @parser.Program,
) -> Program raise TypeCheckError {
  self.collect_struct_names(program)
  self.collect_function_types(program)
  let struct_defs : Map[String, StructDef] = Map::new()
  for name, struct_def in program.struct_defs {
    let checked_struct_def = self.check_struct_def(struct_def)
    struct_defs.set(name, checked_struct_def)
    self.struct_defs.set(name, checked_struct_def)
  }
  let top_functions : Map[String, TopFunction] = Map::new()
  for name, func in program.top_functions {
    let checked_func = self.check_top_function(func)
    top_functions.set(name, checked_func)
    self.func_types.set(
      name,
      Function(checked_func.param_list.map(p => p.ty), checked_func.ret_ty),
    )
  }
  let top_lets : Map[String, TopLet] = Map::new()
  for name, let_def in program.top_lets {
    let checked_let = self.check_top_let(let_def)
    top_lets.set(name, checked_let)
    self.type_env.set(name, checked_let.ty)
  }
  { top_lets, top_functions, struct_defs }
}

///|
pub fn Context::collect_struct_names(
  self : Context,
  program : @parser.Program,
) -> Unit raise TypeCheckError {
  for name, _ in program.struct_defs {
    if self.struct_defs.contains(name) {
      raise TypeCheckError("Duplicate struct definition: \{name}")
    }
    self.struct_defs.set(name, { name, fields: [] })
  }
}

///|
pub fn Context::collect_function_types(
  self : Context,
  program : @parser.Program,
) -> Unit {
  for name, _ in program.top_functions {
    let func_type = self.new_type_var()
    self.func_types.set(name, func_type)
  }
  for name, _ in program.top_lets {
    let let_type = self.new_type_var()
    self.type_env.set(name, { kind: let_type, mutable: false })
  }
}
