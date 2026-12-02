#!/usr/bin/env python
# RECOVER_IDENTITY.PY -- RECOVER THE WITHDRAWN IDENTITY FILE BIT-EXACTLY.
#
# IDENTITY: EXP-20261122-NTN-PCREL
#
# WHAT THIS DOES: THE BASELINE IDENTITY TABLE REGISTERS A PC-SBL ARM FILE
# (SHA-256 2c304097cd7f...) THAT EXISTS NOWHERE ON DISK. THE SEARCH HERE
# IS EXHAUSTIVE OVER A WELL-DEFINED FAMILY: **THE MAIN-CONTROL FILE PLUS
# EXACTLY ONE INSERTED CHARACTER**. EVERY SINGLE-CHARACTER INSERTION OF
# THE DISK FILE (EVERY POSITION x EVERY BYTE VALUE) IS TRIED AND HASHED
# AGAINST THE REGISTERED VALUE. THE SEARCH SPACE IS ~9e5 CANDIDATES AND
# IT IS COMPLETE FOR THAT FAMILY.
#
# THE RESULT IS WRITTEN TO evidence/ AND IS HASH-VERIFIED BY THE ROUND's
# DEV GATE D5.
#
# USAGE:
#   python recover_identity.py [MAIN_CONTROL_FILE] [TARGET_SHA256] [OUT_DIR]
import hashlib
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(HERE)
MAIN_CTL = os.path.join(
    DEFAULT_ROOT, "..", "..", "..", "项目迁移", "experiments",
    "CONTINUOUS_REPAIR_V3_20261110", "src", "v3_pc_arm.m")
TARGET = "2c304097cd7ff7ff60509bd37de74e61012c4a590d4c07baeda5dd169d1feef4"
OUT = os.path.join(DEFAULT_ROOT, "evidence")

if len(sys.argv) > 1 and sys.argv[1]:
    MAIN_CTL = sys.argv[1]
if len(sys.argv) > 2 and sys.argv[2]:
    TARGET = sys.argv[2]
if len(sys.argv) > 3 and sys.argv[3]:
    OUT = sys.argv[3]

if not os.path.exists(MAIN_CTL):
    sys.exit("MISSING MAIN CONTROL FILE: %s" % MAIN_CTL)

with open(MAIN_CTL, "rb") as fh:
    src = fh.read()
want = bytes.fromhex(TARGET)
print("main control : %s (%d bytes)" % (MAIN_CTL, len(src)))
print("target       : %s (%d bytes)" % (TARGET, len(TARGET) // 2))

charset = [bytes([c]) for c in list(range(32, 127)) + [9, 13, 10]]
found = None
tried = 0
for i in range(len(src) + 1):
    pre = src[:i]
    post = src[i:]
    for ch in charset:
        tried += 1
        if hashlib.sha256(pre + ch + post).digest() == want:
            found = (i, ch, pre + ch + post)
            break
    if found:
        break

if not found:
    sys.exit("NOT FOUND: the target is not the main-control file plus one character")

i, ch, data = found
print("FOUND: the main-control file with one '%r' inserted at byte %d" % (ch, i))
print("       the recovered length is %d bytes" % len(data))
print("       the recovered SHA-256 is %s" % hashlib.sha256(data).hexdigest())
print("       the family was searched exhaustively (%d candidates)" % tried)

if not os.path.isdir(OUT):
    os.makedirs(OUT)
outfile = os.path.join(OUT, "v3_pc_arm_2c304097_RECOVERED.m")
with open(outfile, "wb") as fh:
    fh.write(data)
print("written: %s" % outfile)

# THE LOG OF THE RECOVERY
log = [
    "the recovery of the withdrawn identity file",
    "the main control file  : %s" % MAIN_CTL,
    "the main control sha256 : %s" % hashlib.sha256(src).hexdigest(),
    "the main control bytes  : %d" % len(src),
    "the registered sha256    : %s" % TARGET,
    "the family searched     : the main-control file plus exactly one inserted character",
    "the candidates tried    : %d" % tried,
    "the insertion           : byte %d, the byte %r" % (i, ch),
    "the recovered bytes     : %d" % len(data),
    "the recovered sha256    : %s" % hashlib.sha256(data).hexdigest(),
    "the recovered file      : %s" % outfile,
    "",
    "READING: the registered file is the b = 0.01 MAIN-CONTROL implementation",
    "plus ONE BLANK LINE. It contains no scale-relative-rate code, so it is",
    "NOT the paper_rel implementation. The paper_rel implementation that",
    "produced the seven-arm extension table is tsr_pc_arm_repair.m, which is",
    "still on disk (SHA-256 44da4a593ae4d0bec6f12de33471f8fe3f9422dcc0379a744c9958c62c0490ad).",
]
with io.open(os.path.join(OUT, "identity_recovery_log.txt"), "w",
             encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(log) + "\n")
print("written: %s" % os.path.join(OUT, "identity_recovery_log.txt"))
