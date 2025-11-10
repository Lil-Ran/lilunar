///|
pub(all) struct KnfClosure {
  name : Name
  params : Array[(Name, Type)]
  ret_ty : Type
  body : KnfBlock
  captured_vars : Map[Name, Type]
}

///|
pub fn Context::local_function_to_knf(
  self : Context,
  local_function : @typecheck.LocalFunction,
) -> KnfClosure raise KnfTransformError {
  let { fname, param_list, ret_ty, body } = local_function

  // 1. 函数类型构造
  let knf_params = []
  let param_types = []
  for param in param_list {
    let (param_name, param_ty) = param
    let knf_param_ty = self.type_to_knf(param_ty)
    knf_params.push((param_name, knf_param_ty))
    param_types.push(knf_param_ty)
  }
  let knf_ret_ty = self.type_to_knf(ret_ty)
  let func_type = Function(param_types, knf_ret_ty)
  let knf_func_name = self.add_new_name(fname, func_type)

  // 2. 进入函数作用域
  self.enter_scope()

  // 3. 参数处理和函数体转换
  let knf_param_names = []
  for param in knf_params {
    let (param_name, param_ty) = param
    let knf_param_name = self.add_new_name(param_name, param_ty)
    knf_param_names.push((knf_param_name, param_ty))
  }
  let knf_body = self.block_expr_to_knf(body)

  // 捕获的变量
  let captured_vars = Map::new()
  for name in self.name_env.capture.keys() {
    let ty = self.name_env.capture.get(name).unwrap()
    captured_vars.set(name, ty)
  }

  // 4. 退出作用域并构造闭包
  self.exit_scope()
  {
    name: knf_func_name,
    params: knf_param_names,
    ret_ty: knf_ret_ty,
    body: knf_body,
    captured_vars,
  }
}

///|
pub fn KnfClosure::to_string(self : KnfClosure, ident? : Int = 0) -> String {
  let sb = StringBuilder::new()
  let indent_str = " ".repeat(ident)
  if !self.captured_vars.is_empty() {
    sb.write_string("// Captured variables: \n")
    for name, ty in self.captured_vars {
      sb.write_string(indent_str)
      sb.write_string("// - \{name} : \{ty}\n")
    }
    sb.write_string(indent_str)
    sb.write_string("fn \{self.name}(")
  } else {
    sb.write_string("fn \{self.name}(")
  }
  let param_strs = self.params.map(name_ty => {
    let (name, ty) = name_ty
    "\{name} : \{ty}"
  })
  sb.write_string(param_strs.join(", "))
  sb.write_string(") -> \{self.ret_ty} ")
  sb.write_string(self.body.to_string(ident))
  sb.to_string()
}
