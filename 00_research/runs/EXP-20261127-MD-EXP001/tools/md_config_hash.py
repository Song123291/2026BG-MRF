#!/usr/bin/env python
"""md_config_hash.py -- the config_hash of the round's config snapshot.

THE HASH IS TAKEN OVER THE FILE WITH THE `config_hash:` LINE REMOVED, so the
snapshot can carry its own digest.  The digest is byte-identical to
hashlib.sha256 over the same bytes.

    python tools/md_config_hash.py [--write]
"""

from __future__ import annotations

import argparse
import hashlib
import io
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROUND = HERE.parent


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--round", default=str(ROUND))
    args = ap.parse_args()
    rnd = Path(args.round).resolve()
    path = rnd / "config_snapshot.yaml"
    raw = path.read_bytes()
    text = raw.decode("utf-8")
    stripped = re.sub(r"(?m)^config_hash:.*$", "", text)
    h = hashlib.sha256(stripped.encode("utf-8")).hexdigest()
    print("config_hash = %s" % h)
    if args.write:
        new = re.sub(r"(?m)^config_hash:.*$", "config_hash: %s" % h, text)
        path.write_bytes(new.encode("utf-8"))
        print("written to %s" % path)
    else:
        m = re.search(r"(?m)^config_hash:\s*(\S+)", text)
        cur = m.group(1) if m else "(absent)"
        if cur != h:
            print("MISMATCH: the file says %s, the recomputed value is %s" % (cur, h))
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
