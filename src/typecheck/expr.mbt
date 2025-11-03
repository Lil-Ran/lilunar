///|
pub(all) struct Expr {
  kind : ExprKind
  ty : TypeKind
} derive(Show)

///|
pub(all) enum ExprKind {
  ApplyExpr(ApplyExpr)
  BlockExpr(BlockExpr)
  NotExpr(Expr)
  NegExpr(Expr)
  Compare(CompareOperator, Expr, Expr)
  AddSub(AddSubOp, Expr, Expr)
  MulDivRem(MulDivRemOp, Expr, Expr)
  And(Expr, Expr)
  Or(Expr, Expr)
  IfExpr(IfExpr)
} derive(Show)

///|
pub(all) enum CompareOperator {
  Equal
  NotEqual
  GreaterEqual
  LessEqual
  Greater
  Less
} derive(Show)

///|
pub(all) enum AddSubOp {
  Add
  Sub
} derive(Show)

///|
pub(all) enum MulDivRemOp {
  Mul
  Div
  Rem
} derive(Show)

///|
pub fn Context::check_expr(
  self : Self,
  expr : @parser.Expr,
) -> Expr raise TypeCheckError {
  match expr {
    Literal(_)
    | Identifier(_)
    | Tuple(_)
    | Array(_)
    | ArrayMake(_)
    | StructConstruct(_)
    | IndexAccess(_)
    | FieldAccess(_)
    | FunctionCall(_) => {
      let apply_expr = self.check_apply_expr(expr)
      { kind: ApplyExpr(apply_expr), ty: apply_expr.ty }
    }
    Not(inner_expr) => {
      let inner_expr = self.check_expr(inner_expr)
      guard inner_expr.ty is Bool else {
        raise TypeCheckError("Operand of '!' must be Bool.")
      }
      { kind: NotExpr(inner_expr), ty: Bool }
    }
    Neg(inner_expr) => {
      let inner_expr = self.check_expr(inner_expr)
      match inner_expr.ty {
        Int => { kind: NegExpr(inner_expr), ty: Int }
        Double => { kind: NegExpr(inner_expr), ty: Double }
        _ => raise TypeCheckError("Operand of unary '-' must be Int or Double.")
      }
    }
    Compare(op, left, right) => {
      let left = self.check_expr(left)
      let right = self.check_expr(right)
      if !self.is_type_compatible(left.ty, right.ty) {
        raise TypeCheckError(
          "Operands of comparison must be of compatible types.",
        )
      }
      guard self.deref_type_var(left.ty)
        is (Int | Double | Bool | Unit | TypeVar(_)) else {
        // XXX: Constraint TypeVar to these types
        raise TypeCheckError(
          "Operands of comparison must be Int, Double, Bool, or Unit.",
        )
      }
      { kind: Compare(compare_op_map(op), left, right), ty: Bool }
    }
    AddSub(op, left, right) => {
      let left = self.check_expr(left)
      let right = self.check_expr(right)
      if !self.is_type_compatible(left.ty, right.ty) {
        raise TypeCheckError("Operands of '+'/'-' must be of compatible types.")
      }
      match self.deref_type_var(left.ty) {
        Int => { kind: AddSub(add_sub_op_map(op), left, right), ty: Int }
        Double => { kind: AddSub(add_sub_op_map(op), left, right), ty: Double }
        _ => raise TypeCheckError("Operands of '+'/'-' must be Int or Double.")
      }
    }
    MulDivRem(op, left, right) => {
      let left = self.check_expr(left)
      let right = self.check_expr(right)
      if !self.is_type_compatible(left.ty, right.ty) {
        raise TypeCheckError(
          "Operands of '*','/','%' must be of compatible types.",
        )
      }
      match self.deref_type_var(left.ty) {
        Int => { kind: MulDivRem(mul_div_rem_op_map(op), left, right), ty: Int }
        Double =>
          { kind: MulDivRem(mul_div_rem_op_map(op), left, right), ty: Double }
        _ =>
          raise TypeCheckError("Operands of '*','/','%' must be Int or Double.")
      }
    }
    And(left, right) => {
      let left = self.check_expr(left)
      let right = self.check_expr(right)
      guard left.ty is Bool && right.ty is Bool else {
        raise TypeCheckError("Operands of '&&' must be Bool.")
      }
      { kind: And(left, right), ty: Bool }
    }
    Or(left, right) => {
      let left = self.check_expr(left)
      let right = self.check_expr(right)
      guard left.ty is Bool && right.ty is Bool else {
        raise TypeCheckError("Operands of '||' must be Bool.")
      }
      { kind: Or(left, right), ty: Bool }
    }
    If(_) => {
      let if_expr = self.check_if_expr(expr)
      { kind: IfExpr(if_expr), ty: if_expr.ty }
    }
    Block(_) => {
      let block_expr = self.check_block_expr(expr)
      { kind: BlockExpr(block_expr), ty: block_expr.ty }
    }
    EnumConstruct(_) | Match(_) => ...
  }
}

///|
fn compare_op_map(op : @parser.CompareOperator) -> CompareOperator {
  match op {
    Equal => Equal
    NotEqual => NotEqual
    GreaterEqual => GreaterEqual
    LessEqual => LessEqual
    Greater => Greater
    Less => Less
  }
}

///|
fn add_sub_op_map(op : @parser.AddSubOp) -> AddSubOp {
  match op {
    Add => Add
    Sub => Sub
  }
}

///|
fn mul_div_rem_op_map(op : @parser.MulDivRemOp) -> MulDivRemOp {
  match op {
    Mul => Mul
    Div => Div
    Rem => Rem
  }
}
