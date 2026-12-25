///|
async fn main {
  let raw = @env.args()
  let argv : Array[String] = [raw[0]]
  let mut details = false
  let mut include_unchanged = true
  for i in 1..<raw.length() {
    if raw[i] == "--details" { details = true } else if raw[i] == "--diff-only" { include_unchanged = false } else { argv.push(raw[i]) }
  }
  if argv.length() == 2 && argv[1] == "--help" {
    println("mirrorledger EXPECTED.json ACTUAL.json")
    println("mirrorledger snapshot DIRECTORY")
    println("mirrorledger verify EXPECTED.json DIRECTORY")
    println("--details: include both sides of each file comparison")
    println("--diff-only: omit unchanged file rows but keep their totals")
    println("exit codes: 0 identical, 1 mismatch, 2 invalid or IO failure")
    return
  }
  guard argv.length() == 3 || (argv.length() == 4 && argv[1] == "verify") else {
    @stdio.stderr.text.write("usage: mirrorledger EXPECTED.json ACTUAL.json\n")
    @env.exit(2)
    return
  }
  try {
    if argv[1] == "snapshot" {
      let output = snapshot_dir(argv[2])
      @stdio.stdout.text.write(output.stringify() + "\n")
      return
    }
    let direct = argv[1] == "verify" && argv.length() == 4
    let expected = @ledger.parse_manifest(@fs.read_text(if direct { argv[2] } else { argv[1] }))
    let actual = if direct { snapshot_records(argv[3]) } else { @ledger.parse_manifest(@fs.read_text(argv[2])) }
    let expected_errors = @ledger.validate(expected)
    let actual_errors = @ledger.validate(actual)
    if expected_errors.length() > 0 || actual_errors.length() > 0 {
      let output : Json = {
        "status": "invalid",
        "expected_errors": ToJson::to_json(expected_errors),
        "actual_errors": ToJson::to_json(actual_errors),
      }
      @stdio.stdout.text.write(output.stringify() + "\n")
      @env.exit(2)
    } else {
      let report = @ledger.compare(expected, actual)
      let output = if details { @ledger.report_details(expected, actual, report, include_unchanged~) } else { @ledger.report_json_filtered(report, include_unchanged~) }
      @stdio.stdout.text.write(output.stringify() + "\n")
      if report.expected_duplicates.length() > 0 || report.actual_duplicates.length() > 0 {
        @env.exit(2)
      }
      for change in report.changes {
        if @ledger.change_name(change.kind) != "unchanged" {
          @env.exit(1)
        }
      }
    }
  } catch {
    err => {
      @stdio.stderr.text.write("manifest read/decode failed: \{err}\n")
      @env.exit(2)
    }
  }
}
