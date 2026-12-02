# -*- coding: utf-8 -*-
"""THE IDENTITY MODULE OF EXP-20261202-MRF-ORDER-SWAP.

IT IS THE **ONLY** PLACE WHERE THE FILES ARE GROUPED, SO THE GROUPING IN
protocol/FROZEN_SHA256.csv AND THE ONE IN THE IDENTITY ARE THE SAME BY
CONSTRUCTION (THE ROUND PROTOCOL's RULE: "分类只能来自身份模块本身的分组").

THE IDENTITY (THE ROUND PROTOCOL's RECIPE):
  THE PER-FILE SHA-256 OF EVERY FILE OF EVERY GROUP, SORTED, CONCATENATED
  (NO TRAILING NEWLINE), AND HASHED.

THE GROUPS AND WHAT A CHANGE TO A FILE IN THEM COSTS:
  EST   THE ESTIMATOR AND EVERYTHING IT CALLS.  A CHANGE INVALIDATES THE
        PER-CASE RESULTS AND THE WHOLE VERDICT: THE OBSERVATIONS, THE
        SCORE AND THE ESTIMATE MUST BE REBUILT AND RE-RUN.
  OBS   THE FROZEN OBSERVATION CHAIN (READ-ONLY INPUTS).  A CHANGE
        INVALIDATES THE PER-CASE RESULTS (THE INPUTS CHANGED) BUT NOT THE
        VERDICT ITSELF.
  STAT  THE SCORER AND THE CHECKERS.  A CHANGE INVALIDATES THE VERDICT
        (THE VERDICT WAS PRODUCED BY THIS CODE) BUT NOT THE PER-CASE
        RESULTS.
  ORCH  THE RUNNER AND THE CONFIGURATION.  A CHANGE INVALIDATES THE
        VERDICT (THE GRID THAT WAS RUN CHANGED) BUT NOT THE PER-CASE
        RESULTS.

THE OUTPUT: protocol/FROZEN_SHA256.csv WITH THE THREE COLUMNS
  identity_group | affects_per_case_results | rule
"""
import hashlib, os, sys, csv, io

ROUND = r"<WORKTREE>\04_experiments\active\EXP-20261202-MRF-ORDER-SWAP"

# ---- THE GROUPING: THE SINGLE SOURCE OF TRUTH --------------------------
GROUPS = {
    'EST': [
        # THE ARM: THE FROZEN MRF ARM (mcl_arm/mcl_run/mcl_mstep) AND THE
        # ROUND's ONLY CHANGE TO IT (mcl_step: THE STAGE-ORDER SWITCH).
        'src/mcl_arm.m', 'src/mcl_run.m', 'src/mcl_mstep.m', 'src/mcl_step.m',
        # THE INNER LAYER: THE PRIOR/BP/EM BLOCKS AND THE UAMP SWEEP.
        'src/tud_bp.m', 'src/tud_emv.m', 'src/tud_transform.m',
        'src/tud_uamp_linear.m', 'src/tud_grid.m', 'src/tud_config.m',
        'src/v3_mrf_bp.m', 'src/v3_mrf_objective.m', 'src/v3_mrf_mstep.m',
        'src/av_mrf_learn_bp_v2.m', 'src/av_mrf_objective_v2.m',
        'src/av_mrf_mstep_v2.m', 'src/av_mrf_project_v2.m',
        'src/av_mrf_fd_grad_v2.m', 'src/av_mrf_envelope_grad_v2.m',
        'src/av_mrf_pair_beliefs_v2.m',
        'src/lse2_local.m', 'src/sigmoid_local.m',
        'src/fa_config.m', 'src/mcl_config.m',
    ],
    'OBS': [
        # THE READ-ONLY FROZEN CHAIN (PATHS ONLY: THE BYTES ARE NOT COPIED).
        'src/p0_config.m', 'src/p0_load_case.m',
    ],
    'STAT': [
        # THE SCORER (THE DELIVERED ONE, COPIED VERBATIM) AND THE CHECKERS.
        'src/fa_nmse.m', 'tools/verify_results.py',
        'tools/verify_switch_structure.py',
    ],
    'ORCH': [
        # THE RUNNER AND THE ENTRY POINTS.
        'src/p0_run.m', 'src/p0_delivered_refs.m', 'src/smoke_stage_order.m',
    ],
}

RULES = {
    'EST': ('yes',
           'a change invalidates the per-case results and the whole verdict: '
           'the observations, the score and the estimate must be rebuilt and re-run'),
    'OBS': ('yes',
            'a change invalidates the per-case results (the inputs changed) '
            'but not the verdict itself'),
    'STAT': ('no',
             'a change invalidates the verdict (the verdict was produced by '
             'this code) but not the per-case results'),
    'ORCH': ('no',
             'a change invalidates the verdict (the grid that was run changed) '
             'but not the per-case results'),
}


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def collect():
    """The per-file digests, SORTED, with the group they belong to."""
    out = []
    seen = {}
    for g in sorted(GROUPS):
        for rel in GROUPS[g]:
            p = os.path.join(ROUND, rel.replace('/', os.sep))
            if not os.path.exists(p):
                print('  MISSING  %s (%s)' % (rel, g))
                continue
            d = sha256(p)
            out.append((rel, g, d))
            seen.setdefault(rel, []).append(g)
    out.sort(key=lambda t: t[0])
    dup = {k: v for k, v in seen.items() if len(v) > 1}
    return out, dup


def main():
    files, dup = collect()
    if dup:
        print('WARNING: a file is in more than one group: %s' % dup)
    # THE IDENTITY: THE SORTED PER-FILE DIGESTS, CONCATENATED (NO TRAILING
    # NEWLINE), HASHED.
    blob = ''.join('%s:%s\n' % (rel, d) for rel, g, d in files)
    blob = blob.rstrip('\n')
    ident = hashlib.sha256(blob.encode('utf-8')).hexdigest()
    print('the identity (over %d files): %s' % (len(files), ident))

    # THE MANIFEST: THE THREE COLUMNS.
    pdir = os.path.join(ROUND, 'protocol')
    if not os.path.isdir(pdir):
        os.makedirs(pdir)
    fn = os.path.join(pdir, 'FROZEN_SHA256.csv')
    tmp = fn + '.tmp'
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator='\n')
    w.writerow(['identity_group', 'affects_per_case_results', 'rule'])
    for g in sorted(GROUPS):
        aff, rule = RULES[g]
        w.writerow([g, aff, rule])
    with open(tmp, 'wb') as f:
        f.write(buf.getvalue().encode('utf-8'))
    os.replace(tmp, fn)
    print('the manifest is written: %s' % fn)

    # THE PER-FILE DIGESTS (THE EVIDENCE BEHIND THE MANIFEST).
    fn2 = os.path.join(pdir, 'SOURCE_SHA256.csv')
    tmp2 = fn2 + '.tmp'
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator='\n')
    w.writerow(['identity_group', 'relative_path', 'sha256', 'bytes'])
    for rel, g, d in files:
        p = os.path.join(ROUND, rel.replace('/', os.sep))
        w.writerow([g, rel, d, os.path.getsize(p)])
    with open(tmp2, 'wb') as f:
        f.write(buf.getvalue().encode('utf-8'))
    os.replace(tmp2, fn2)
    print('the per-file digests are written: %s' % fn2)
    return 0


if __name__ == '__main__':
    sys.exit(main())
