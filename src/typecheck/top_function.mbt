///|
pub(all) struct Param {
  name : String
  ty : TypeKind
} derive(Show)

///|
pub(all) struct TopFunction {
  fname : String
  param_list : Array[Param]
  ret_ty : TypeKind
  body : BlockExpr
} derive(Show)

///|
pub fn Context::check_top_function(
  self : Context,
  func : @parser.Function,
) -> TopFunction raise TypeCheckError {
  // XXX: 目前的泛型不是真正的泛型，只是只能归一成单个类型的类型变量
  if func.user_defined_type is Some(UserDefined(udt)) {
    self.type_env.set("$Generic$\{udt}", {
      kind: self.new_type_var(),
      mutable: false,
    })
  }
  //
  let param_list : Array[Param] = func.params.map(param => {
    let (param_name, param_type) = param
    match param_type {
      Some(ty) => { name: param_name, ty: self.check_parser_type(ty).kind }
      None => { name: param_name, ty: self.new_type_var() }
    }
  })
  let ret_ty = match func.return_type {
    Some(ty) => self.check_parser_type(ty).kind
    None => self.new_type_var()
  }
  let func_type = Function(param_list.map(p => p.ty), ret_ty)
  self.type_env.set(func.id, { kind: func_type, mutable: false })
  //
  self.enter_scope()
  self.current_func_ret_ty = Some(ret_ty)
  //
  for param in param_list {
    let { name, ty } = param
    self.type_env.set(name, { kind: ty, mutable: false })
  }
  //
  let checked_body = self.check_block_expr(Block(func.body))
  if !self.is_type_compatible(checked_body.ty, ret_ty) {
    raise TypeCheckError(
      "Function '\{func.id}' return type mismatch: expected \{ret_ty}, got \{checked_body.ty}",
    )
  }
  //
  self.exit_scope()
  if func.user_defined_type is Some(UserDefined(udt)) {
    self.type_env.local_.remove("$Generic$\{udt}")
  }
  //
  { fname: func.id, param_list, ret_ty, body: checked_body }
}
