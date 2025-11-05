///|
pub fn typecheck(program : @parser.Program) -> Program raise TypeCheckError {
  let ctx = Context::new()
  let checked_program = ctx.check_program(program)
  let result = ctx.substitute_type_var(checked_program)
  for v in ctx.type_vars.values() {
    if ctx.deref_type_var(v) is TypeVar(_) {
      raise TypeCheckError("unsubstituted type variable remains")
    }
  }
  result
}

///|
pub fn Context::substitute_type_var(
  self : Context,
  program : Program,
) -> Program {
  for name, top_let in program.top_lets {
    program.top_lets.set(name, {
      name,
      expr: self.substitute_type_var_for_expr(top_let.expr),
      ty: {
        kind: self.deref_type_var(top_let.ty.kind),
        mutable: top_let.ty.mutable,
      },
    })
  }
  for name, top_func in program.top_functions {
    program.top_functions.set(name, {
      fname: name,
      param_list: top_func.param_list.map(param => Param::{
        name: param.name,
        ty: self.deref_type_var(param.ty),
      }),
      ret_ty: self.deref_type_var(top_func.ret_ty),
      body: self.substitute_type_var_for_block_expr(top_func.body),
    })
  }
  program
}

///|
pub fn Context::substitute_type_var_for_expr(
  self : Context,
  expr : Expr,
) -> Expr {
  {
    kind: match expr.kind {
      Or(left, right) =>
        Or(
          self.substitute_type_var_for_expr(left),
          self.substitute_type_var_for_expr(right),
        )
      And(left, right) =>
        And(
          self.substitute_type_var_for_expr(left),
          self.substitute_type_var_for_expr(right),
        )
      MulDivRem(op, left, right) =>
        MulDivRem(
          op,
          self.substitute_type_var_for_expr(left),
          self.substitute_type_var_for_expr(right),
        )
      AddSub(op, left, right) =>
        AddSub(
          op,
          self.substitute_type_var_for_expr(left),
          self.substitute_type_var_for_expr(right),
        )
      Compare(op, left, right) =>
        Compare(
          op,
          self.substitute_type_var_for_expr(left),
          self.substitute_type_var_for_expr(right),
        )
      NegExpr(inner) => NegExpr(self.substitute_type_var_for_expr(inner))
      NotExpr(inner) => NotExpr(self.substitute_type_var_for_expr(inner))
      BlockExpr({ stmts, ty }) =>
        BlockExpr({
          stmts: stmts.map(stmt => {
            kind: match stmt.kind {
              ReturnStmt(expr) =>
                ReturnStmt(self.substitute_type_var_for_expr(expr))
              ExprStmt(expr) =>
                ExprStmt(self.substitute_type_var_for_expr(expr))
              WhileStmt({ cond, body }) =>
                WhileStmt({
                  cond: self.substitute_type_var_for_expr(cond),
                  body: self.substitute_type_var_for_block_expr(body),
                })
              AssignStmt({ left_value, expr }) =>
                AssignStmt({
                  left_value: self.substitute_type_var_for_left_value(
                    left_value,
                  ),
                  expr: self.substitute_type_var_for_expr(expr),
                })
              LetStmt({ pattern, ty, expr }) =>
                LetStmt({
                  pattern: self.substitute_type_var_for_let_pattern(pattern),
                  ty: self.deref_type_var(ty),
                  expr: self.substitute_type_var_for_expr(expr),
                })
              LetMutStmt({ name, ty, expr }) =>
                LetMutStmt({
                  name,
                  ty: {
                    kind: self.deref_type_var(ty.kind),
                    mutable: ty.mutable,
                  },
                  expr: self.substitute_type_var_for_expr(expr),
                })
              LocalFunction({ fname, param_list, ret_ty, body }) =>
                LocalFunction({
                  fname,
                  param_list: param_list.map(param => (
                    param.0,
                    {
                      kind: self.deref_type_var(param.1.kind),
                      mutable: param.1.mutable,
                    },
                  )),
                  ret_ty: {
                    kind: self.deref_type_var(ret_ty.kind),
                    mutable: ret_ty.mutable,
                  },
                  body: self.substitute_type_var_for_block_expr(body),
                })
            },
          }),
          ty: self.deref_type_var(ty),
        })
      ApplyExpr(apply) =>
        ApplyExpr(self.substitute_type_var_for_apply_expr(apply))
      IfExpr({ cond, then_block, else_block, ty }) =>
        IfExpr({
          cond: self.substitute_type_var_for_expr(cond),
          then_block: self.substitute_type_var_for_block_expr(then_block),
          else_block: else_block.map(eb => self.substitute_type_var_for_expr(eb)),
          ty: self.deref_type_var(ty),
        })
    },
    ty: self.deref_type_var(expr.ty),
  }
}

///|
fn Context::substitute_type_var_for_block_expr(
  self : Context,
  block : BlockExpr,
) -> BlockExpr {
  guard self.substitute_type_var_for_expr({ kind: BlockExpr(block), ty: Unit }).kind // only use kind
    is BlockExpr(block)
  block
}

///|
fn Context::substitute_type_var_for_left_value(
  self : Context,
  left_value : LeftValue,
) -> LeftValue {
  {
    kind: match left_value.kind {
      Ident(name) => Ident(name)
      ArrayAccess(base, index_expr) =>
        ArrayAccess(
          self.substitute_type_var_for_left_value(base),
          self.substitute_type_var_for_expr(index_expr),
        )
      FieldAccess(base, field_name) =>
        FieldAccess(self.substitute_type_var_for_left_value(base), field_name)
    },
    ty: {
      kind: self.deref_type_var(left_value.ty.kind),
      mutable: left_value.ty.mutable,
    },
  }
}

///|
fn Context::substitute_type_var_for_let_pattern(
  self : Context,
  pattern : Pattern,
) -> Pattern {
  {
    kind: match pattern.kind {
      Ident(name) => Ident(name)
      Wildcard => Wildcard
      Tuple(patterns) =>
        Tuple(patterns.map(p => self.substitute_type_var_for_let_pattern(p)))
    },
  }
}

///|
fn Context::substitute_type_var_for_apply_expr(
  self : Context,
  apply_expr : ApplyExpr,
) -> ApplyExpr {
  {
    kind: match apply_expr.kind {
      AtomExpr({ kind, ty }) =>
        AtomExpr({
          kind: match kind {
            Int(v) => Int(v)
            Double(v) => Double(v)
            Bool(v) => Bool(v)
            Unit => Unit
            Ident(name) => Ident(name)
            Tuple(elems) =>
              Tuple(elems.map(elem => self.substitute_type_var_for_expr(elem)))
            Array(elems) =>
              Array(elems.map(elem => self.substitute_type_var_for_expr(elem)))
            ArrayMake(size_expr, init_expr) =>
              ArrayMake(
                self.substitute_type_var_for_expr(size_expr),
                self.substitute_type_var_for_expr(init_expr),
              )
            StructConstruct({ name, fields }) =>
              StructConstruct({
                name,
                fields: fields.map(field => {
                  let (field_name, field_expr) = field
                  (field_name, self.substitute_type_var_for_expr(field_expr))
                }),
              })
          },
          ty: self.deref_type_var(ty),
        })
      ArrayAccess(base, index_expr) =>
        ArrayAccess(
          self.substitute_type_var_for_apply_expr(base),
          self.substitute_type_var_for_expr(index_expr),
        )
      FieldAccess(base, field_name) =>
        FieldAccess(self.substitute_type_var_for_apply_expr(base), field_name)
      Call(callee, args) =>
        Call(
          self.substitute_type_var_for_apply_expr(callee),
          args.map(arg => self.substitute_type_var_for_expr(arg)),
        )
    },
    ty: self.deref_type_var(apply_expr.ty),
  }
}
