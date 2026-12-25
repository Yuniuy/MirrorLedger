"""Integration tests for the compiled native CLI, invoked via MoonBit."""
import json
import subprocess
import tempfile
from pathlib import Path

def run(*args):
    return subprocess.run(["moon","run","cmd/main","--target","native","--",*map(str,args)],
                          text=True, capture_output=True, timeout=90)

def check_status(result, code, status=None):
    assert result.returncode == code, (result.args, result.returncode, result.stdout, result.stderr)
    if status is not None:
        assert json.loads(result.stdout)["status"] == status

with tempfile.TemporaryDirectory() as temporary:
    base=Path(temporary)
    good=base/"good.json"
    good.write_text(Path("demo/expected.json").read_text())
    bad=base/"bad.json"
    bad.write_text("{")
    check_status(run(good,bad),2)
    check_status(run(good,base/"missing.json"),2)
    duplicate=base/"duplicate.json"
    items=json.loads(good.read_text())
    duplicate.write_text(json.dumps(items+[items[0]]))
    check_status(run(good,duplicate),2,"invalid")
    malformed=base/"malformed.json"
    malformed.write_text(json.dumps([dict(items[0],path="../escape")]))
    check_status(run(good,malformed),2,"invalid")
    linkdir=base/"links"; linkdir.mkdir()
    (linkdir/"link").symlink_to(good)
    check_status(run("snapshot",linkdir),2)
    check_status(run("--diff-only",good,good),0,"identical")
    detail=run("--details","--diff-only","verify",good,"demo/actual")
    check_status(detail,1)
    result=json.loads(detail.stdout)
    assert len(result["evidence"])==3 and result["report"]["counts"]["unchanged"]==1
print("CLI regression cases passed")
