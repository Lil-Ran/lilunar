///|
pub(all) struct KnfFunction {
  name : String
  ret_ty : Type
  params : Array[(Name, Type)]
  body : KnfBlock
}

///|
pub fn Context::top_function_to_knf(
  self : Context,
  top_func : @typecheck.TopFunction,
) -> KnfFunction raise KnfTransformError {
  let { fname, param_list, ty, body } = top_func
  let func_type = self.typekind_to_knf(ty)
  self.globals.set(fname, func_type)

  // 1. 进入函数作用域
  self.enter_scope()

  // 2. 参数处理
  let knf_params = []
  let param_types = []
  for param in param_list {
    let { name: param_name, ty: param_ty } = param
    let knf_param_ty = self.typekind_to_knf(param_ty)
    let knf_param_name = self.add_new_name(param_name, knf_param_ty)
    knf_params.push((knf_param_name, knf_param_ty))
    param_types.push(knf_param_ty)
  }

  // 3. 返回类型转换
  guard func_type is Function(_, ret_ty) else {
    raise KnfTransformError("Function type expected")
  }

  // 4. 函数体转换
  let knf_body = self.block_expr_to_knf(body)

  // 5. 退出作用域
  self.exit_scope()
  { name: fname, ret_ty, params: knf_params, body: knf_body }
}

///|
pub impl Show for KnfFunction with output(self, logger) {
  let { name, ret_ty, params, body } = self
  logger.write_string("fn \{name}")
  if name != "main" {
    logger.write_string("(")
    let param_str = params
      .map(param => {
        let (param_name, param_ty) = param
        "\{param_name}: \{param_ty}"
      })
      .join(", ")
    logger.write_string(param_str)
    logger.write_string(") -> \{ret_ty}")
  }
  logger.write_char(' ')
  logger.write_object(body)
}
