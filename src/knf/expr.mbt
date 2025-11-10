///|
pub(all) enum KnfExpr {
  Unit
  Int(Int)
  Bool(Bool)
  Double(Double)
  Ident(Name)
  Not(Name)
  Neg(Name)
  Binary(BinaryOp, Name, Name)
  If(KnfExpr, KnfBlock, KnfBlock)
  Block(KnfBlock)
  Call(Name, Array[Name])
  ArrayAccess(Name, Name)
  FieldAccess(Name, String)
  TupleAccess(Name, Int)
  CreateStruct(String, Array[(String, Name)])
  ArrayLiteral(Type, Array[Name])
  ArrayMake(Name, Name)
  TupleLiteral(Array[Name])
}

///|
pub(all) enum BinaryOp {
  Add // +
  Sub // -
  Mul // *
  Div // /
  Mod // %
  Eq // ==
  NE // !=
  LT // <
  GT // >
  LE // <=
  GE // >=
  And // &&
  Or // ||
} derive(Eq)

///|
pub fn Context::expr_to_knf(
  self : Context,
  expr : @typecheck.Expr,
) -> (Array[KnfStmt], KnfExpr) raise KnfTransformError {
  match expr.kind {
    ApplyExpr(apply_expr) => self.apply_expr_to_knf(apply_expr)
    NotExpr(inner) | NegExpr(inner) => {
      let stmts = []
      let (inner_stmts, inner_expr) = self.expr_to_knf(inner)
      stmts.append(inner_stmts)
      let ty = self.typekind_to_knf(inner.ty)
      let tmp_name = self.add_temp(ty)
      stmts.push(Let(tmp_name, ty, inner_expr))
      let knf_expr = match expr.kind {
        NotExpr(_) => Not(tmp_name)
        NegExpr(_) => Neg(tmp_name)
        _ => panic()
      }
      (stmts, knf_expr)
    }
    Compare(op, lhs, rhs) => {
      let op = match op {
        Equal => Eq
        NotEqual => NE
        Less => LT
        Greater => GT
        LessEqual => LE
        GreaterEqual => GE
      }
      self.binary_expr_to_knf(op, lhs, rhs)
    }
    AddSub(op, lhs, rhs) => {
      let op = match op {
        Add => Add
        Sub => Sub
      }
      self.binary_expr_to_knf(op, lhs, rhs)
    }
    MulDivRem(op, lhs, rhs) => {
      let op = match op {
        Mul => Mul
        Div => Div
        Rem => Mod
      }
      self.binary_expr_to_knf(op, lhs, rhs)
    }
    Or(lhs, rhs) => self.binary_expr_to_knf(Or, lhs, rhs)
    And(lhs, rhs) => self.binary_expr_to_knf(And, lhs, rhs)
    BlockExpr(block_expr) => {
      let knf_block = self.block_expr_to_knf(block_expr)
      ([], Block(knf_block))
    }
    IfExpr(if_expr) => self.if_expr_to_knf(if_expr)
  }
}

///|
pub fn Context::expr_to_knf_name(
  self : Context,
  expr : KnfExpr,
  ty : Type,
  stmts : Array[KnfStmt],
) -> Name {
  match expr {
    Ident(name) => name
    _ => {
      let tmp_name = self.add_temp(ty)
      stmts.push(Let(tmp_name, ty, expr))
      tmp_name
    }
  }
}

///|
pub fn Context::binary_expr_to_knf(
  self : Context,
  op : BinaryOp,
  lhs : @typecheck.Expr,
  rhs : @typecheck.Expr,
) -> (Array[KnfStmt], KnfExpr) raise KnfTransformError {
  let stmts = []
  let (lhs_stmts, lhs_expr) = self.expr_to_knf(lhs)
  let (rhs_stmts, rhs_expr) = self.expr_to_knf(rhs)
  stmts.append(lhs_stmts)
  stmts.append(rhs_stmts)
  let ty = self.typekind_to_knf(lhs.ty)
  let lhs_name = self.expr_to_knf_name(lhs_expr, ty, stmts)
  let rhs_name = self.expr_to_knf_name(rhs_expr, ty, stmts)
  let knf_expr = Binary(op, lhs_name, rhs_name)
  (stmts, knf_expr)
}

///|
pub fn Context::if_expr_to_knf(
  self : Context,
  if_expr : @typecheck.IfExpr,
) -> (Array[KnfStmt], KnfExpr) raise KnfTransformError {
  let stmts = []
  let (cond_stmts, cond_knf_expr) = self.expr_to_knf(if_expr.cond)
  stmts.append(cond_stmts)
  let then_block = self.block_expr_to_knf(if_expr.then_block)
  let else_block = match if_expr.else_block {
    None => { stmts: [], ty: Unit }
    Some(expr) => {
      let (else_stmts, nested_if_knf) = self.expr_to_knf(expr)
      stmts.append(else_stmts)
      match nested_if_knf {
        Block(knf_block) => knf_block
        _ =>
          {
            stmts: [ExprStmt(nested_if_knf)],
            ty: self.typekind_to_knf(expr.ty),
          }
      }
    }
  }
  (stmts, If(cond_knf_expr, then_block, else_block))
}

///|
pub impl Show for BinaryOp with output(self, logger) {
  let s = match self {
    Add => "+"
    Sub => "-"
    Mul => "*"
    Div => "/"
    Mod => "%"
    Eq => "=="
    NE => "!="
    LT => "<"
    GT => ">"
    LE => "<="
    GE => ">="
    And => "&&"
    Or => "||"
  }
  logger.write_string(s)
}

///|
pub fn KnfExpr::to_string(self : KnfExpr, ident? : Int = 0) -> String {
  match self {
    Unit => "()"
    Int(i) => i.to_string()
    Bool(b) => b.to_string()
    Double(d) => d.to_string()
    Ident(name) => name.to_string()
    Not(name) => "!\{name}"
    Neg(name) => "-\{name}"
    Binary(op, lhs, rhs) => "\{lhs} \{op} \{rhs}"
    Call(func_name, args) => {
      let args_strs = args.map(arg => arg.to_string()).join(", ")
      "\{func_name}(\{args_strs})"
    }
    ArrayAccess(array_name, index_name) => "\{array_name}[\{index_name}]"
    FieldAccess(struct_name, field_name) => "\{struct_name}.\{field_name}"
    TupleAccess(tuple_name, index) => "\{tuple_name}.\{index}"
    CreateStruct(struct_name, init_arr) => {
      let init_strs = init_arr.map(field => "\{field.0}: \{field.1}").join(", ")
      "\{struct_name}::{\{init_strs}}"
    }
    ArrayLiteral(ty, elem_names) => {
      let elems_strs = elem_names.map(elem => elem.to_string()).join(", ")
      "[\{elems_strs}]::Array[\{ty}]"
    }
    ArrayMake(size_name, init_name) => "array_make(\{size_name}, \{init_name})"
    TupleLiteral(elem_names) => {
      let elems_strs = elem_names.map(elem => elem.to_string()).join(", ")
      "(\{elems_strs})"
    }
    Block(block) => block.to_string(ident)
    If(cond, then_block, else_block) => {
      let cond_str = cond.to_string()
      let then_str : String = then_block.to_string(ident)
      if else_block.stmts.is_empty() {
        "if \{cond_str} \{then_str}"
      } else {
        let else_str : String = else_block.to_string(ident)
        "if \{cond_str} \{then_str} else \{else_str}"
      }
    }
  }
}

///|
pub impl Show for KnfExpr with output(self, logger) {
  logger.write_string(self.to_string(ident=0))
}
