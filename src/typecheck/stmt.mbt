///|
pub(all) struct Stmt {
  kind : StmtKind
} derive(Show)

///|
pub(all) enum StmtKind {
  LetStmt(LetStmt)
  LetMutStmt(LetMutStmt)
  AssignStmt(AssignStmt)
  WhileStmt(WhileStmt)
  ExprStmt(Expr)
  ReturnStmt(Expr)
  LocalFunction(LocalFunction)
} derive(Show)

///|
pub fn Context::check_stmt(
  self : Context,
  stmt : @parser.Stmt,
) -> Stmt raise TypeCheckError {
  match stmt {
    Return(expr) => {
      guard self.current_func_ret_ty is Some(expected) else {
        raise TypeCheckError("return statement outside of function")
      }
      let actual = self.check_expr(expr)
      if !self.is_type_compatible(actual.ty, expected) {
        raise TypeCheckError(
          "return type mismatch: expected \{expected}, got \{actual.ty}",
        )
      }
      { kind: ReturnStmt(actual) }
    }
    Expr(expr) => { kind: ExprStmt(self.check_expr(expr)) }
    While(_) => { kind: WhileStmt(self.check_while_stmt(stmt)) }
    Assign(_) => { kind: AssignStmt(self.check_assign_stmt(stmt)) }
    LetMut(_) => { kind: LetMutStmt(self.check_let_mut_stmt(stmt)) }
    Let(_) => { kind: LetStmt(self.check_let_stmt(stmt)) }
    LocalFunction(func) =>
      { kind: LocalFunction(self.check_local_function(func)) }
  }
}
