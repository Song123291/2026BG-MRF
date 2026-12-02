# -*- coding: utf-8 -*-
"""EXACT verification for EXP-20261202-MRF-ORDER-SWAP.

Three questions, all answered by reading the .m files from disk (no MATLAB):

  (1) VERBATIM: are the round's stage7/stage8 function bodies identical, line
      for line, to the frozen original's section 7 / section 8 blocks?
      The original blocks are delimited by the SECTION COMMENTS
      '% ---- 7 the v update' / '% ---- 8 the M step' / '% ---- 9 the state
      update'. The round's function bodies are delimited by the FUNCTION
      HEADERS, and stage8 is the LAST function in the file.

  (2) INDEPENDENCE: does either block READ the other's output?
      Read-set of stage7 = {rho,mu,u,v,Ct,cfg,DV} + locals.
      Read-set of stage8 = {rho,mu,u,v,Ct,S_post,pair_mean,nd,nl,theta,E,Cf,
      cfg,step0_mem,bp,DV} + locals.
      Write-set of stage7 = {v_new,v_em,minfo_em}.
      Write-set of stage8 = {theta_new,mok,minfo,m_attempt,Tpost}.
      The check: does stage8's body mention v_new / v_em / minfo_em?
      Does stage7's body mention theta_new / mok / minfo / m_attempt / Tpost?
      (An identifier mention is a superset of a data dependence, so a
      NON-mention is a PROOF of independence.)

  (3) ORDER OF ASSIGNMENT: in the dispatch block, are the two calls' ARGUMENT
      LISTS identical in both branches (i.e. does the swap really read the
      same pre-update state)?
"""
import re, os, sys

ROUND = r"<WORKTREE>\04_experiments\active\EXP-20261202-MRF-ORDER-SWAP\src"
ORIG  = r"<WORKTREE>\01_algorithms\bgmrf_package\modified_mrf\mcl_step.m"
RSRC  = os.path.join(ROUND, "mcl_step.m")

def read_lines(path):
    raw = open(path, 'rb').read().decode('utf-8')
    return raw.replace('\r\n', '\n').split('\n')

def norm(bs):
    """Meaningful lines: comments stripped, blanks dropped, indentation removed."""
    out = []
    for l in bs:
        s = l.split('%')[0].rstrip()
        if s.strip():
            out.append(s.strip())
    return out

def show(title, ok, extra=''):
    print('%-58s %s %s' % (title, 'PASS' if ok else 'FAIL', extra))
    return ok

fails = 0

# ---------------------------------------------------------------- ORIGINAL
ol = read_lines(ORIG)
def find(prefix, start=0):
    return next(i for i, l in enumerate(ol[start:], start) if l.startswith(prefix))

i7 = find('% ---- 7 the v update')
i8 = find('% ---- 8 the M step')
i9 = find('% ---- 9 the state update')
orig7 = norm(ol[i7+1:i8])
orig8 = norm(ol[i8+1:i9])

# ------------------------------------------------------------------- ROUND
rl = read_lines(RSRC)
H7 = 'function [v_new,v_em,minfo_em] = stage7_vupdate'
H8 = 'function [theta_new,mok,minfo,m_attempt,Tpost] = stage8_mstep'
j7 = next(i for i, l in enumerate(rl) if l.startswith(H7))
j8 = next(i for i, l in enumerate(rl) if l.startswith(H8))
# stage7 body: after its header up to (but excluding) its own closing 'end'
# stage8 body: after its header up to (but excluding) its own closing 'end'
# stage8 is the LAST function in the file: its closing 'end' is the last
# non-empty line. For stage7, its closing 'end' is the last non-empty line
# before the stage8 header.
def last_nonempty(arr, hi):
    k = hi - 1
    while k > 0 and not arr[k].strip():
        k -= 1
    return k

e8 = last_nonempty(rl, len(rl))
assert rl[e8].strip() == 'end', rl[e8]
e7 = last_nonempty(rl, j8)
assert rl[e7].strip() == 'end', rl[e7]
round7_raw = rl[j7+1:e7]     # excludes stage7's closing 'end'
round8_raw = rl[j8+1:e8]     # excludes stage8's closing 'end'
round7 = norm(round7_raw)
round8 = norm(round8_raw)

print('=' * 78)
print('(1) VERBATIM: THE ROUNDs BLOCKS VS THE FROZEN ORIGINALS BLOCKS')
print('=' * 78)
print('original section 7 : %d meaningful lines' % len(orig7))
print('round    stage7    : %d meaningful lines' % len(round7))
print('original section 8 : %d meaningful lines' % len(orig8))
print('round    stage8    : %d meaningful lines' % len(round8))
print()
if not show('stage7 verbatim identical to original section 7', orig7 == round7):
    fails += 1
    for a, b in zip(orig7, round7):
        if a != b:
            print('    ORIG: %s' % a); print('    RND : %s' % b)
    if len(orig7) != len(round7):
        print('    length differs: %d vs %d' % (len(orig7), len(round7)))
if not show('stage8 verbatim identical to original section 8', orig8 == round8):
    fails += 1
    for a, b in zip(orig8, round8):
        if a != b:
            print('    ORIG: %s' % a); print('    RND : %s' % b)
    if len(orig8) != len(round8):
        print('    length differs: %d vs %d' % (len(orig8), len(round8)))

print()
print('=' * 78)
print('(2) INDEPENDENCE: DOES EITHER BLOCK READ THE OTHERs OUTPUT?')
print('=' * 78)
w7 = ['v_new', 'v_em', 'minfo_em']
w8 = ['theta_new', 'mok', 'minfo', 'm_attempt', 'Tpost']
def mentions(body, name):
    pat = re.compile(r'(?<![A-Za-z0-9_])' + re.escape(name) + r'(?![A-Za-z0-9_])')
    return [l for l in body if pat.search(l)]

# the ORIGINAL blocks are the ground truth for this question too
for label, b7, b8 in (('ORIGINAL', orig7, orig8), ('ROUND', round7, round8)):
    print()
    print('-- %s --' % label)
    for n in w8:
        hits = mentions(b7, n)
        if not show('stage7 does NOT read stage8 output %-10s' % n, not hits):
            fails += 1
            for h in hits: print('        %s' % h)
    for n in w7:
        hits = mentions(b8, n)
        if not show('stage8 does NOT read stage7 output %-10s' % n, not hits):
            fails += 1
            for h in hits: print('        %s' % h)

print()
print('=' * 78)
print('(3) THE DISPATCH: SAME ARGUMENT LISTS IN BOTH BRANCHES?')
print('=' * 78)
calls = [l.strip() for l in rl if 'stage7_vupdate(' in l or 'stage8_mstep(' in l]
# drop the function headers and the definitions
calls = [c for c in calls if not c.startswith('function')]
print('call sites:')
for c in calls:
    print('   ', c[:150])
args7 = set()
args8 = set()
for c in calls:
    mm = re.search(r'stage7_vupdate\(([^)]*)\)', c)
    if mm:
        args7.add(tuple(a.strip() for a in mm.group(1).split(',')))
    mm = re.search(r'stage8_mstep\(([^)]*)\)', c)
    if mm:
        args8.add(tuple(a.strip() for a in mm.group(1).split(',')))
if not show('every stage7 call site has the SAME argument list', len(args7) == 1):
    fails += 1
    for a in args7: print('    ', a)
if not show('every stage8 call site has the SAME argument list', len(args8) == 1):
    fails += 1
    for a in args8: print('    ', a)

print()
print('=' * 78)
print('(4) THE SWITCH IS WIRED: IS cfg.stage_order FORWARDED TO mcl_step?')
print('=' * 78)
# THE SWITCH REACHES mcl_step ONLY IF mcl_arm COPIES IT INTO run_cfg:
# run_cfg IS A **WHITELIST** OF FIELDS, SO A FIELD THAT IS NOT LISTED
# THERE NEVER ARRIVES.  THIS IS THE DEFECT THAT MADE THE FIRST SMOKE
# VACUOUS (BOTH VARIANTS RAN v_first).
arm = os.path.join(ROUND, 'mcl_arm.m')
if not os.path.exists(arm):
    arm = r"<WORKTREE>\04_experiments\active\EXP-20261202-MRF-ORDER-SWAP\src\mcl_arm.m"
al = open(arm, 'rb').read().decode('utf-8').replace('\r\n', '\n').split('\n')
forwarded = any("'stage_order',cfg.stage_order" in l for l in al)
defaulted = any("if ~isfield(cfg,'stage_order')" in l for l in al)
# THE LIVENESS PROBE: THE ARM MUST RECORD THE BRANCH IT ACTUALLY RAN.
probe = any('dg.stage_order_used = stage_order;' in l
            for l in open(RSRC, 'rb').read().decode('utf-8')
            .replace('\r\n', '\n').split('\n'))
if not forwarded:
    print('  FAIL  mcl_arm does NOT forward cfg.stage_order into run_cfg')
    print('        => the switch would be SILENTLY DROPPED and every variant')
    print('           would run the SAME branch (the first smoke\'s defect)')
    fails += 1
else:
    print('  PASS  mcl_arm forwards cfg.stage_order into run_cfg')
if not defaulted:
    print('  FAIL  mcl_arm does not give the switch a default')
    fails += 1
else:
    print('  PASS  mcl_arm gives the switch a default (v_first)')
if not probe:
    print('  FAIL  there is no liveness probe (dg.stage_order_used)')
    fails += 1
else:
    print('  PASS  the liveness probe records the branch that actually ran')

print()
print('=' * 78)
print('VERDICT: %s  (%d failed checks)' % ('PASS' if fails == 0 else 'FAIL', fails))
print('=' * 78)
sys.exit(0 if fails == 0 else 1)
