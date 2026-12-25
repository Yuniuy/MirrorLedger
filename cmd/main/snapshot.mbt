///|
// The native snapshot path keeps hashing and directory traversal in MoonBit.
async fn scan_files(root : String, relative : String, rows : Array[@ledger.FileRecord]) -> Unit {
  let directory = if relative == "" { root } else { root + "/" + relative }
  let names = @fs.readdir(directory, include_hidden=true, sort=true)
  for name in names {
    let child = if relative == "" { name } else { relative + "/" + name }
    let path = root + "/" + child
    match @fs.kind(path, follow_symlink=false) {
      Directory => scan_files(root, child, rows)
      Regular => {
        let file = @fs.open(path, mode=ReadOnly)
        defer file.close()
        let size = file.size()
        let before = file.mtime()
        if size > 2147483647L { fail("file exceeds 2 GiB limit: " + child) }
        let digest = @sha256.Sha256()
        let mut total : Int64 = 0L
        while true {
          match file.read() {
            None => break
            Some(bytes) => {
              digest.update(bytes)
              total = total + bytes.length().to_int64()
            }
          }
        }
        if total != size || file.size() != size || file.mtime() != before {
          fail("file changed while snapshotting: " + child)
        }
        rows.push({ path: child, size: size.to_int(), sha256: @hex.encode(digest.finish()) })
      }
      _ => fail("unsupported file type (including symlinks): " + child)
    }
  }
}

///|
async fn snapshot_records(root : String) -> Array[@ledger.FileRecord] {
  guard @fs.kind(root, follow_symlink=false) is Directory else {
    fail("root must be a real directory")
  }
  let rows : Array[@ledger.FileRecord] = []
  scan_files(root, "", rows)
  rows.sort_by(fn(a, b) { path_order(a.path, b.path) })
  let errors = @ledger.validate(rows)
  guard errors.length() == 0 else { fail(errors[0]) }
  rows
}

///|
async fn snapshot_dir(root : String) -> Json {
  let rows = snapshot_records(root)
  let result : Array[Json] = []
  for row in rows {
    result.push({ "path": ToJson::to_json(row.path), "size": ToJson::to_json(row.size), "sha256": ToJson::to_json(row.sha256) })
  }
  ToJson::to_json(result)
}

///|
fn path_order(a : String, b : String) -> Int {
  let left = a.to_array()
  let right = b.to_array()
  let mut i = 0
  while i < left.length() && i < right.length() {
    if left[i] < right[i] { return -1 }
    if left[i] > right[i] { return 1 }
    i = i + 1
  }
  if left.length() < right.length() { -1 } else if left.length() > right.length() { 1 } else { 0 }
}
