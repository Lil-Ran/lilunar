///|
pub(all) struct StructDef {
  name : String
  fields : Array[StructField]
} derive(Show)

///|
pub(all) struct StructField {
  name : String
  ty : Type
} derive(Show)

///|
pub fn StructDef::get_field_type(self : Self, field_name : String) -> Type? {
  for field in self.fields {
    if field.name == field_name {
      return Some(field.ty)
    }
  }
  return None
}

///|
pub fn Context::check_struct_def(
  self : Self,
  struct_def : @parser.StructDef,
) -> StructDef raise TypeCheckError {
  {
    name: struct_def.id,
    fields: struct_def.fields.map(field => {
      let (field_name, field_type) = field
      let field_type = self.check_parser_type(field_type)
      { name: field_name, ty: field_type }
    }),
  }
}
