///|
fn main {
  let argv = @sys.get_cli_args()
  let typecheck_only = Ref::new(false)
  let mut in_file = None
  let out_file = Ref::new("a.s")
  @ArgParser.parse(
    [
      (
        "--typecheck",
        "",
        @ArgParser.Set(typecheck_only),
        "Only run type checking",
      ),
      (
        "--output",
        "-o",
        @ArgParser.String(s => out_file.val = s),
        "Output file (default: a.s)",
      ),
    ],
    fn(s) {
      if !in_file.is_empty() {
        abort("multiple files are given")
      }
      in_file = Some(s)
    },
    (
      #|Lilunar: Lil-Ran's experimental MiniMoonBit to RISC-V compiler for MGPIC-2025.
      #|
      #|Usage: lilunar [options] <input-file>
      #|
      #|Options:
      #|  --typecheck          Only run type checking
      #|  -o, --output <file>  Output file (default: a.s)
      #|
    ),
    argv,
  ) catch {
    e => abort("Argument parsing error: \{e}")
  }
  let file = in_file.unwrap_or_else(abort("no input file provided"))
  let contents = @fs.read_file_to_string(file) catch {
    e => abort("Failed to read file \{file}: \{e}")
  }
  let program = try
    contents
    |> @parser.tokenize()
    |> @parser.parse_program()
    |> @typecheck.typecheck()
  catch {
    e => abort("Parsing or type checking error: \{e}")
  }
  if typecheck_only.val {
    println("Type checking passed.")
    return
  }

  // let asm_string = ...
  // if out_file.val == "-" {
  //   println(asm_string)
  // } else {
  //   @fs.write_string_to_file?(out_file.val, asm_string).unwrap()
  // }
}
