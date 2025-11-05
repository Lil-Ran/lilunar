///|
pub(all) struct LocalFunction {
  fname : String
  param_list : Array[(String, Type)]
  ret_ty : Type
  body : BlockExpr
} derive(Show)

///|
pub fn Context::check_local_function(
  self : Context,
  func : @parser.Function,
) -> LocalFunction raise TypeCheckError {
  let param_list = func.params.map(param => {
    let (param_name, param_type) = param
    match param_type {
      Some(ty) =>
        (param_name, { kind: self.check_parser_type(ty).kind, mutable: false })
      None => (param_name, { kind: self.new_type_var(), mutable: false })
    }
  })
  let ret_type = match func.return_type {
    Some(ty) => self.check_parser_type(ty).kind
    None => self.new_type_var()
  }
  let func_type = Function(param_list.map(p => p.1.kind), ret_type)
  self.type_env.set(func.id, { kind: func_type, mutable: false })
  //
  let parent_func_ret_ty = self.current_func_ret_ty
  self.current_func_ret_ty = Some(ret_type)
  self.enter_scope()
  //
  for param in param_list {
    let (param_name, param_type) = param
    self.type_env.set(param_name, param_type)
  }
  //
  let checked_body = self.check_block_expr(Block(func.body))
  if !self.is_type_compatible(checked_body.ty, ret_type) {
    raise TypeCheckError(
      "Function '\{func.id}' return type mismatch: expected \{ret_type}, got \{checked_body.ty}",
    )
  }
  //
  self.exit_scope()
  self.current_func_ret_ty = parent_func_ret_ty
  //
  {
    fname: func.id,
    param_list,
    ret_ty: { kind: ret_type, mutable: false },
    body: checked_body,
  }
}
