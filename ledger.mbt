///|
pub(all) struct FileRecord {
  path : String
  size : Int
  sha256 : String
} derive(Eq, FromJson)

///|
pub(all) enum ChangeKind {
  Missing
  Unexpected
  Modified
  Unchanged
} derive(Eq)

///|
pub(all) struct Change {
  path : String
  kind : ChangeKind
} derive(Eq)

///|
// A duplicate makes the manifest ambiguous. Never silently overwrite it.
fn duplicate_paths(records : Array[FileRecord]) -> Array[String] {
  let seen : Map[String, Bool] = Map::new()
  let duplicates : Array[String] = []
  for record in records {
    match seen.get(record.path) {
      Some(_) => duplicates.push(record.path)
      None => seen.set(record.path, true)
    }
  }
  duplicates
}

///|
pub(all) struct Report {
  expected_duplicates : Array[String]
  actual_duplicates : Array[String]
  changes : Array[Change]
} derive(Eq)

///|
// Output order: baseline entries first, then additional deployed entries.
pub fn compare(expected : Array[FileRecord], actual : Array[FileRecord]) -> Report {
  let expected_duplicates = duplicate_paths(expected)
  let actual_duplicates = duplicate_paths(actual)
  let changes : Array[Change] = []
  if expected_duplicates.length() != 0 || actual_duplicates.length() != 0 {
    return { expected_duplicates, actual_duplicates, changes }
  }
  let baseline : Map[String, FileRecord] = Map::new()
  let deployed : Map[String, FileRecord] = Map::new()
  for record in expected {
    baseline.set(record.path, record)
  }
  for record in actual {
    deployed.set(record.path, record)
  }
  for record in expected {
    let kind = match deployed.get(record.path) {
      None => Missing
      Some(found) =>
        if found.size == record.size && found.sha256 == record.sha256 {
          Unchanged
        } else {
          Modified
        }
    }
    changes.push({ path: record.path, kind })
  }
  for record in actual {
    match baseline.get(record.path) {
      None => changes.push({ path: record.path, kind: Unexpected })
      Some(_) => ()
    }
  }
  { expected_duplicates, actual_duplicates, changes }
}

///|
pub fn validate(records : Array[FileRecord]) -> Array[String] {
  let errors : Array[String] = []
  for record in records {
    let mut valid_path = record.path.length() > 0
    let mut segment = ""
    for ch in record.path {
      if ch == '/' {
        if segment == "" || segment == "." || segment == ".." {
          valid_path = false
        }
        segment = ""
      } else {
        if ch == '\\' || ch == ':' || ch < ' ' {
          valid_path = false
        }
        segment = segment + ch.to_string()
      }
    }
    if segment == "" || segment == "." || segment == ".." {
      valid_path = false
    }
    if !valid_path {
      errors.push("invalid path: " + record.path)
    }
    if record.size < 0 {
      errors.push("negative size: " + record.path)
    }
    let mut valid_hash = record.sha256.length() == 64
    for ch in record.sha256 {
      if !((ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f')) {
        valid_hash = false
      }
    }
    if !valid_hash {
      errors.push("invalid sha256: " + record.path)
    }
  }
  errors
}

///|
pub fn change_name(kind : ChangeKind) -> String {
  match kind {
    Missing => "missing"
    Unexpected => "unexpected"
    Modified => "modified"
    Unchanged => "unchanged"
  }
}

///|
pub fn report_json(report : Report) -> Json {
  report_json_filtered(report, include_unchanged=true)
}

///|
pub fn report_json_filtered(report : Report, include_unchanged~ : Bool) -> Json {
  let rows : Array[Json] = []
  let mut missing = 0
  let mut unexpected = 0
  let mut modified = 0
  let mut unchanged = 0
  for change in report.changes {
    match change.kind {
      Missing => missing = missing + 1
      Unexpected => unexpected = unexpected + 1
      Modified => modified = modified + 1
      Unchanged => unchanged = unchanged + 1
    }
    if include_unchanged || change.kind != Unchanged {
      rows.push({ "path": ToJson::to_json(change.path), "kind": ToJson::to_json(change_name(change.kind)) })
    }
  }
  let status = if report.expected_duplicates.length() > 0 || report.actual_duplicates.length() > 0 {
    "invalid"
  } else if missing + unexpected + modified == 0 {
    "identical"
  } else {
    "different"
  }
  {
    "status": ToJson::to_json(status),
    "counts": {
      "missing": ToJson::to_json(missing),
      "unexpected": ToJson::to_json(unexpected),
      "modified": ToJson::to_json(modified),
      "unchanged": ToJson::to_json(unchanged),
    },
    "expected_duplicates": ToJson::to_json(report.expected_duplicates),
    "actual_duplicates": ToJson::to_json(report.actual_duplicates),
    "changes": ToJson::to_json(rows),
  }
}

///|
pub fn parse_manifest(input : String) -> Array[FileRecord] raise {
  @json.from_json(@json.parse(input))
}

///|
fn record_evidence(record : FileRecord?) -> Json {
  match record {
    None => null
    Some(file) => {
      "size": ToJson::to_json(file.size),
      "sha256": ToJson::to_json(file.sha256),
    }
  }
}

///|
pub fn report_details(expected : Array[FileRecord], actual : Array[FileRecord], report : Report, include_unchanged? : Bool = true) -> Json {
  let baseline : Map[String, FileRecord] = Map::new()
  let deployed : Map[String, FileRecord] = Map::new()
  for item in expected { baseline.set(item.path, item) }
  for item in actual { deployed.set(item.path, item) }
  let rows : Array[Json] = []
  for change in report.changes {
    if !include_unchanged && change.kind == Unchanged { continue }
    rows.push({
      "path": ToJson::to_json(change.path),
      "kind": ToJson::to_json(change_name(change.kind)),
      "expected": record_evidence(baseline.get(change.path)),
      "actual": record_evidence(deployed.get(change.path)),
    })
  }
  { "report": report_json_filtered(report, include_unchanged~), "evidence": ToJson::to_json(rows) }
}
