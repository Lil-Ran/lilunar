///|
///
/// 注意区分main函数与其他函数的codegen。
pub fn Context::top_function_codegen(
  self : Self,
  func : @knf.KnfFunction,
) -> @llvm.Function raise {
  let { name, params, ret_ty, body } = func
  let llvm_func = self.functions.get(name).unwrap()
  let entry_bb = llvm_func.addBasicBlock(name="entry")
  self.builder.setInsertPoint(entry_bb)
  let ret = self.block_codegen(body)
  match ret {
    Some(value) => ignore(self.builder.createRet(value))
    None => ignore(self.builder.createRetVoid())
  }
  llvm_func
}
