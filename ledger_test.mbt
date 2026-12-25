///|
test "deployment manifest differences" {
  let expected : Array[FileRecord] = [
    { path: "index.html", size: 10, sha256: "a" },
    { path: "app.js", size: 20, sha256: "b" },
    { path: "old.css", size: 5, sha256: "c" },
  ]
  let actual : Array[FileRecord] = [
    { path: "index.html", size: 10, sha256: "a" },
    { path: "app.js", size: 20, sha256: "changed" },
    { path: "new.css", size: 6, sha256: "d" },
  ]
  let report = compare(expected, actual)
  assert_true(report.expected_duplicates.length() == 0)
  assert_true(report.actual_duplicates.length() == 0)
  assert_true(report.changes == [
    { path: "index.html", kind: Unchanged },
    { path: "app.js", kind: Modified },
    { path: "old.css", kind: Missing },
    { path: "new.css", kind: Unexpected },
  ])
}

///|
test "duplicates prevent misleading diff" {
  let record : FileRecord = { path: "index.html", size: 10, sha256: "a" }
  let report = compare([record, record], [])
  assert_true(report.expected_duplicates == ["index.html"])
  assert_true(report.changes.length() == 0)
}

///|
test "empty manifests" {
  let report = compare([], [])
  assert_true(report.changes.length() == 0)
}

///|
test "strict manifest validation" {
  let good : FileRecord = {
    path: "assets/a.js",
    size: 1,
    sha256: "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  }
  assert_true(validate([good]).length() == 0)
  let bad : FileRecord = { path: "../a.js", size: -1, sha256: "ABC" }
  assert_true(validate([bad]).length() == 3)
}

///|
test "changed size despite equal hash" {
  let a : FileRecord = { path: "a", size: 1, sha256: "x" }
  let b : FileRecord = { path: "a", size: 2, sha256: "x" }
  assert_true(compare([a], [b]).changes == [{ path: "a", kind: Modified }])
}

///|
test "duplicates in actual manifest" {
  let a : FileRecord = { path: "a", size: 1, sha256: "x" }
  let report = compare([], [a, a])
  assert_true(report.actual_duplicates == ["a"])
  assert_true(report.changes.length() == 0)
}

///|
test "report and manifest JSON" {
  let files = parse_manifest("[{\"path\":\"a\",\"size\":1,\"sha256\":\"x\"}]")
  assert_true(files.length() == 1)
  let result = report_json(compare(files, files))
  assert_true(result is { "status": String("identical"), .. })
}

///|
test "detailed evidence preserves both sides" {
  let a : FileRecord = { path: "a", size: 1, sha256: "x" }
  let b : FileRecord = { path: "a", size: 2, sha256: "y" }
  let result = report_details([a], [b], compare([a], [b]))
  let expected : Json = { "path": "a", "kind": "modified", "expected": { "size": 1, "sha256": "x" }, "actual": { "size": 2, "sha256": "y" } }
  assert_true(result is { "evidence": [row], .. } && row == expected)
}

///|
test "compact report retains full counts" {
  let a : FileRecord = { path: "a", size: 1, sha256: "x" }
  let result = report_json_filtered(compare([a], [a]), include_unchanged=false)
  assert_true(result is { "status": String("identical"), "counts": { "unchanged": Number(1.0), .. }, "changes": [], .. })
}
