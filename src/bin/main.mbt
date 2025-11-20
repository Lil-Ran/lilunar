///|
fn[T] println_panic(msg : String) -> T {
  println("[FTL] \{msg}")
  @sys.exit(1)
  panic()
}

///|
fn println_debug(msg : String) -> Unit {
  println("[DBG] \{msg}")
}

///|
fn main {
  guard @sys.get_cli_args() is [_, .. argv] else {
    println_panic("Failed to get CLI arguments")
  }
  let argv = argv.to_array()
  println_debug("CLI arguments: \{argv}")
  let typecheck_only = Ref::new(false)
  let mut in_file = None
  let knf_out_file = Ref::new("")
  let out_file = Ref::new("a.ll")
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
        @ArgParser.Set_string(out_file),
        "Output file (default: a.s)",
      ),
      (
        "--knf-output",
        "",
        @ArgParser.Set_string(knf_out_file),
        "KNF Output file",
      ),
    ],
    fn(s) {
      if !in_file.is_empty() {
        println_panic("multiple files are given")
      }
      in_file = Some(s)
    },
    (
      #|Lilunar: Lil-Ran's experimental MiniMoonBit to LLVM IR compiler for MGPIC-2025.
      #|
      #| usage: lilunar [options] <input-file>
      #|
    ),
    argv,
  ) catch {
    @ArgParser.ErrorMsg(msg) => println_panic("Argument parsing error: \{msg}")
    e => println_panic("Unknown error during argument parsing: \{e}")
  }
  let file = in_file.unwrap_or_else(() => println_panic(
    "no input file provided",
  ))
  println_debug("Compiling file: \{file}")
  let source = @fs.read_file_to_string(file) catch {
    @fs.IOError(msg) => println_panic("Failed to read file \{file}: \{msg}")
  }
  println_debug(
    (
      #|Source:
      #|================================
      $|\{source}
      #|================================
    ),
  )
  let program = try
    source
    |> @parser.tokenize()
    |> @parser.parse_program()
    |> @typecheck.typecheck()
  catch {
    @parser.TokenizeError(msg) => println_panic("Tokenization error: \{msg}")
    @parser.ParseError(msg) => println_panic("Parse error: \{msg}")
    @typecheck.TypeCheckError(msg) => println_panic("Type check error: \{msg}")
    _ => println_panic("Unknown error during compilation")
  }
  if typecheck_only.val {
    println_debug("Type checking passed.")
    return
  }
  let knf = @knf.knf_transform(program) catch {
    @knf.KnfTransformError(msg) =>
      println_panic("KNF transformation error: \{msg}")
  }
  let knf_string = knf.to_string()
  println_debug(
    (
      #|KNF:
      #|================================
      $|\{knf_string}
      #|================================
    ),
  )
  if knf_out_file.val != "" {
    @fs.write_string_to_file(knf_out_file.val, knf_string) catch {
      @fs.IOError(msg) =>
        println_panic("Failed to write KNF to file \{knf_out_file.val}: \{msg}")
    }
  }
  let output_string = knf_string
  if out_file.val == "-" {
    println(output_string)
  } else {
    @fs.write_string_to_file(out_file.val, output_string) catch {
      @fs.IOError(msg) =>
        println_panic("Failed to write to output file \{out_file.val}: \{msg}")
    }
  }
}
