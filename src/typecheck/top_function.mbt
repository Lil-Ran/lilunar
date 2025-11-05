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
pub fn Context::check_top_function_body(
  self : Context,
  func : @parser.Function,
) -> TopFunction raise TypeCheckError {
  // XXX: 目前的泛型不是真正的泛型，只是只能归一成单个类型的类型变量
  if func.user_defined_type is Some(UserDefined(udt)) {
    guard self.type_env.get("$GenericFunc$\{func.id}$\{udt}") is Some(tv) else {
      raise TypeCheckError(
        "Internal error: generic type variable for function '\{func.id}' not found.",
      )
    }
    self.type_env.set("$Generic$\{udt}", tv)
  }
  let param_names = func.params.map(param => param.0)
  let param_list = []
  guard self.func_types.get(func.id) is Some(Function(param_types, ret_ty)) else {
    raise TypeCheckError("Function type for '\{func.id}' not found.")
  }
  self.type_env.set(func.id, {
    kind: Function(param_types, ret_ty),
    mutable: false,
  })
  self.enter_scope()
  self.current_func_ret_ty = Some(ret_ty)
  for i in 0..<param_names.length() {
    self.type_env.set(param_names[i], { kind: param_types[i], mutable: false })
    param_list.push(Param::{ name: param_names[i], ty: param_types[i] })
  }
  let checked_body = self.check_block_expr(Block(func.body))
  if !self.is_type_compatible(checked_body.ty, ret_ty) {
    raise TypeCheckError(
      "Function '\{func.id}' return type mismatch: expected \{ret_ty}, got \{checked_body.ty}",
    )
  }
  self.exit_scope()
  if func.user_defined_type is Some(UserDefined(udt)) {
    self.type_env.local_.remove("$Generic$\{udt}")
  }
  { fname: func.id, param_list, ret_ty, body: checked_body }
}

///|
pub fn Context::check_top_function_type_decl(
  self : Context,
  func : @parser.Function,
) -> TypeKind raise TypeCheckError {
  // XXX: 目前的泛型不是真正的泛型，只是只能归一成单个类型的类型变量
  if func.user_defined_type is Some(UserDefined(udt)) {
    let generic_type = { kind: self.new_type_var(), mutable: false }
    // 用于函数内类型查找
    self.type_env.set("$Generic$\{udt}", generic_type)
    // 用于稍后检查函数体时能使用同一个 type_var
    self.type_env.set("$GenericFunc$\{func.id}$\{udt}", generic_type)
  }
  let param_list : Array[Param] = func.params.map(param => {
    let (param_name, param_type) = param
    let ty = param_type.or_error(
      TypeCheckError(
        "Parameter type annotation is required for top function; found none for '\{param_name}' in function '\{func.id}'.",
      ),
    )
    { name: param_name, ty: self.check_parser_type(ty).kind }
  })
  let ret_ty = func.return_type.or_error(
    TypeCheckError(
      "Return type annotation is required for top function; found none in function '\{func.id}'.",
    ),
  )
  let ret_ty = self.check_parser_type(ret_ty).kind
  let func_type = Function(param_list.map(p => p.ty), ret_ty)
  if func.user_defined_type is Some(UserDefined(udt)) {
    self.type_env.local_.remove("$Generic$\{udt}")
  }
  func_type
}
