///|
pub fn codegen(knf_prog : @knf.KnfProgram) -> @llvm.Module raise {
  let ctx = Context::new("program")
  let { struct_defs, top_lets, functions } = knf_prog
  ctx.collect_struct_types(struct_defs)
  ctx.collect_func_values(functions)
  ctx.llvm_mod
}
