///|
pub(all) struct KnfProgram {
  struct_defs : Map[String, KnfStructDef]
  top_lets : Map[String, KnfTopLet]
  functions : Map[String, KnfFunction]
}

///|
pub fn Context::program_to_knf(
  self : Context,
  prog : @typecheck.Program,
) -> KnfProgram raise KnfTransformError {
  let knf_struct_defs = Map::new()
  for name, struct_def in prog.struct_defs {
    let knf_struct_def = self.struct_def_to_knf(struct_def)
    knf_struct_defs.set(name, knf_struct_def)
  }
  for name, func in prog.top_functions {
    let func_type = self.typekind_to_knf(func.ty)
    self.globals.set(name, func_type)
  }
  let knf_top_lets = Map::new()
  for name, top_let in prog.top_lets {
    let knf_top_let = self.top_let_to_knf(top_let)
    knf_top_lets.set(name, knf_top_let)
  }
  let knf_functions = Map::new()
  for name, func in prog.top_functions {
    let knf_func = self.top_function_to_knf(func)
    knf_functions.set(name, knf_func)
  }
  {
    struct_defs: knf_struct_defs,
    top_lets: knf_top_lets,
    functions: knf_functions,
  }
}

///|
pub fn knf_transform(
  prog : @typecheck.Program,
) -> KnfProgram raise KnfTransformError {
  let context = Context::new()
  context.add_intrinsic_functions()
  context.program_to_knf(prog)
}

///|
pub fn Context::add_intrinsic_functions(self : Context) -> Unit {
  let map = Map::of([
    ("read_int", Function([], Int)),
    ("print_int", Function([Int], Unit)),
    ("read_char", Function([], Int)),
    ("print_char", Function([Int], Unit)),
    ("print_endline", Function([], Unit)),
    ("int_of_float", Function([Double], Int)),
    ("float_of_int", Function([Int], Double)),
    ("truncate", Function([Double], Int)),
    ("floor", Function([Double], Double)),
    ("abs_float", Function([Double], Double)),
    ("sqrt", Function([Double], Double)),
    ("sin", Function([Double], Double)),
    ("cos", Function([Double], Double)),
    ("atan", Function([Double], Double)),
  ])
  for name, ty in map {
    self.globals.set(name, ty)
  }
}

///|
pub impl Show for KnfProgram with output(self, logger) {
  for _, struct_def in self.struct_defs {
    logger.write_object(struct_def)
    logger.write_char('\n')
  }
  for _, top_let in self.top_lets {
    logger.write_object(top_let)
    logger.write_char('\n')
  }
  for _, func in self.functions {
    logger.write_object(func)
    logger.write_char('\n')
  }
}
