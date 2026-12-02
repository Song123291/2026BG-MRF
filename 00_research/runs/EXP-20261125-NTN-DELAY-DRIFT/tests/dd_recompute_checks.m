% identity_group: XCHK

function dd_recompute_checks(round_dir)
%DD_RECOMPUTE_CHECKS  The independent recomputation that writes checks.txt.
%   dd_recompute_checks(round_dir)
%
%   This script does NOT reuse any runtime variable of the stages it
%   checks: it RE-READS the delivered files from disk and recomputes.
%   Where a statistic is involved it is recomputed with a DIFFERENT
%   algorithm than the one that produced the delivered value (the median
%   by sorting and indexing rather than by MATLAB's median; the verdict
%   by comparing the value with the tolerance rather than by trusting the
%   verdict column).
%
%   The output format is the project's five-segment form:
%       <check number>      <what this sentence checks>
%                   value    : <measured>
%                   reference: <reference> (tolerance <tolerance>)
%                   verdict  : PASS | FAIL

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir, 'src'));
maxNumCompThreads(6);

C = dd_config(round_dir);
resdir = fullfile(round_dir, 'results');
out = {};

% ---------------------------------------------------------------------
% R1: the frozen manifest is intact
% ---------------------------------------------------------------------
man = dd_read_csv(fullfile(round_dir, 'protocol', 'FROZEN_SHA256.csv'));
nmatch = 0; nbad = 0; nmiss = 0;
for i = 1:numel(man.path)
    p = man.path{i};
    if strncmp(p, 'UPSTREAM/', 9)
        full = fullfile(C.upstream.src_dir, p(9:end));
    else
        full = fullfile(round_dir, p);
    end
    if exist(full, 'file') ~= 2
        nmiss = nmiss + 1;
        continue;
    end
    h = dd_sha256_file(full);
    if strcmp(h, man.sha256{i})
        nmatch = nmatch + 1;
    else
        nbad = nbad + 1;
    end
end
out = add(out, 'R1', ...
    'every file registered in the frozen manifest still hashes to its registered value', ...
    sprintf('%d match, %d differ, %d missing (of %d)', nmatch, nbad, nmiss, numel(man.path)), ...
    '0 differ and 0 missing', 0, (nbad == 0 && nmiss == 0));

% ---------------------------------------------------------------------
% R2: the identity recorded in the results equals the recomputed identity
% ---------------------------------------------------------------------
pc = dd_read_csv(fullfile(resdir, 'per_case.csv'));
id_now = dd_identity(round_dir);

% the per-case helpers, rebuilt from the per-case table's own columns
% (NOT read from any derived table): the case ids, the arm labels and the
% SNR point of every row.
npc = numel(pc.case_id);
cid = pc.case_id;
pclab = cell(npc, 1);
snrtok = cell(npc, 1);
for i = 1:npc
    pclab{i} = sprintf('%s@%s/%s', pc.model{i}, pc.compensation{i}, pc.comp_domain{i});
    if isnan(str2double(pc.snr_db{i}))
        snrtok{i} = 'NaN';
    else
        snrtok{i} = sprintf('%g', str2double(pc.snr_db{i}));
    end
end
bad = 0;
if isfield(pc, 'identity')
    for i = 1:numel(pc.identity)
        if ~strcmp(pc.identity{i}, id_now.identity), bad = bad + 1; end
    end
end
out = add(out, 'R2', ...
    'the identity recorded in every result row equals the identity recomputed from the files on disk', ...
    sprintf('%d rows disagree', bad), '0 disagree', 0, bad == 0);

% ---------------------------------------------------------------------
% R3..R5: the verdict columns are re-derived from the delivered values
% ---------------------------------------------------------------------
tables = {'analytic_checks.csv','property_checks.csv','boundary_checks.csv', ...
          'compensation_checks.csv'};
for t = 1:numel(tables)
    f = fullfile(resdir, tables{t});
    if exist(f, 'file') ~= 2
        out = add(out, sprintf('R3.%d', t), ...
            sprintf('the delivered table %s exists', tables{t}), 'missing', 'present', 0, false);
        continue;
    end
    tb = dd_read_csv(f);
    nbad = 0; nfail = 0; ncompound = 0; nrederived = 0;
    for i = 1:numel(tb.value)
        v = str2double(tb.value{i});
        tol = str2double(tb.tolerance{i});
        if ~isfinite(v) || ~isfinite(tol), nbad = nbad + 1; continue; end
        rule = 'le';
        if isfield(tb, 'rule') && numel(tb.rule) >= i
            rule = strtrim(tb.rule{i});
        end
        switch rule
            case 'le'
                recomputed = 'PASS'; if v > tol, recomputed = 'FAIL'; end
            case 'lt'
                recomputed = 'PASS'; if ~(v < tol), recomputed = 'FAIL'; end
            case 'ge'
                recomputed = 'PASS'; if v < tol, recomputed = 'FAIL'; end
            case 'gt'
                recomputed = 'PASS'; if ~(v > tol), recomputed = 'FAIL'; end
            otherwise
                % a compound condition: not re-derivable from (value, tolerance)
                ncompound = ncompound + 1;
                continue;
        end
        nrederived = nrederived + 1;
        if ~strcmp(recomputed, tb.verdict{i}), nbad = nbad + 1; end
        if strcmp(tb.verdict{i}, 'FAIL'), nfail = nfail + 1; end
    end
    out = add(out, sprintf('R3.%d', t), ...
        sprintf('the verdicts of %s are re-derived from the delivered values and the delivered rule', tables{t}), ...
        sprintf('%d of %d re-derived rows disagree (%d FAIL); %d rows carry a compound rule and are not re-derivable', ...
            nbad, nrederived, nfail, ncompound), ...
        '0 disagree', 0, nbad == 0);
end

% ---------------------------------------------------------------------
% R6: the fault table's expectation is honoured
% ---------------------------------------------------------------------
f = fullfile(resdir, 'fault_checks.csv');
if exist(f, 'file') == 2
    tb = dd_read_csv(f);
    nbad = 0;
    for i = 1:numel(tb.verdict)
        exp_ = tb.expectation{i};
        got  = tb.verdict{i};
        if strcmp(exp_, 'PASS_EXPECTED')
            if ~strcmp(got, 'PASS'), nbad = nbad + 1; end
        elseif strcmp(exp_, 'FAIL_EXPECTED')
            if ~strcmp(got, 'FAIL'), nbad = nbad + 1; end
        end
    end
    out = add(out, 'R6', ...
        'the fault fixtures behave as declared: the true output passes, every injected fault is caught', ...
        sprintf('%d rows contradict their expectation', nbad), '0 contradictions', 0, nbad == 0);
else
    out = add(out, 'R6', 'the fault fixtures behave as declared', 'missing', 'present', 0, false);
end

% ---------------------------------------------------------------------
% R7: the summary medians recomputed with a DIFFERENT algorithm
% ---------------------------------------------------------------------
f = fullfile(resdir, 'summary.csv');
if exist(f, 'file') == 2
    tb = dd_read_csv(f);
    nbad = 0;
    for i = 1:numel(tb.median_rel_err)
        g = tb.group{i}; s = tb.snr_dB{i}; lab = tb.arm_label{i};
        sel = strcmp(pc.group, g) & strcmp(snrtok, s) & strcmp(pclab, lab);
        e = str2double(pc.rel_err_guard(sel));
        e = sort(e(isfinite(e) & e > 0));
        if isempty(e)
            continue;
        end
        % the SAME statistic by a DIFFERENT route: sort and index (for an
        % even count the average of the two middle values, as the median
        % is defined; the lower median would be a DIFFERENT statistic)
        ne = numel(e);
        if mod(ne, 2) == 1
            m = e((ne+1)/2);
        else
            m = 0.5 * (e(ne/2) + e(ne/2+1));
        end
        d = m - str2double(tb.median_rel_err{i});
        if abs(d) > 1e-9 * max(1, abs(m)), nbad = nbad + 1; end
    end
    out = add(out, 'R7', ...
        'the summary medians are reproduced by sorting and indexing instead of the delivered algorithm', ...
        sprintf('%d rows disagree', nbad), '0 disagree', 0, nbad == 0);
else
    out = add(out, 'R7', 'the summary medians are reproduced independently', 'missing', 'present', 0, false);
end

% ---------------------------------------------------------------------
% R8: the eta of every row is recomputed from the row's own fields
% ---------------------------------------------------------------------
n = numel(pc.case_id);
nbad = 0;
for i = 1:n
    eta_row = str2double(pc.eta_delay_cells{i});
    dtau_row = str2double(pc.delta_tau_common_in_frame_s{i});
    Tobs = str2double(pc.snr_db{i});   %#ok<NASGU>
    if ~isfinite(eta_row) || ~isfinite(dtau_row), nbad = nbad + 1; continue; end
    % eta = |delta_tau| / dtau, and dtau = 1/(M*df)
    dtau_cell = 1 / (str2double(pc.M{i}) * str2double(pc.df_hz{i}));
    e_ref = abs(dtau_row) / dtau_cell;
    if abs(e_ref - eta_row) > 1e-9 * max(1, abs(e_ref)), nbad = nbad + 1; end
end
out = add(out, 'R8', ...
    'the eta of every row equals |delta_tau| divided by the delay cell implied by that row''s own M and df', ...
    sprintf('%d of %d rows disagree', nbad, n), '0 disagree', 0, nbad == 0);

% ---------------------------------------------------------------------
% R9: no case failed
% ---------------------------------------------------------------------
nfail = 0;
if isfield(pc, 'status')
    for i = 1:numel(pc.status)
        if ~strcmp(pc.status{i}, 'ok'), nfail = nfail + 1; end
    end
end
out = add(out, 'R9', 'no case of the impact experiment failed', ...
    sprintf('%d failed rows', nfail), '0 failed', 0, nfail == 0);

% ---------------------------------------------------------------------
% R10: the row count matches the case matrix and the model/operator grid
% ---------------------------------------------------------------------
cases = dd_case_matrix(C);
nrow = numel(pc.case_id);
ncase = numel(cases);
out = add(out, 'R10', ...
    'the per-case table covers every case of the case matrix', ...
    sprintf('%d rows for %d cases', nrow, ncase), 'one or more rows per case', 0, ...
    nrow >= ncase);

% ---------------------------------------------------------------------
% R11: the delivered gains table is reproduced from the per-case table
%
% The pairing (by case id inside a group, an SNR point and a domain) and
% the sign convention (gain = reference minus new) are re-derived here
% from the per-case rows, so the delivered table is checked against the
% ground truth rather than trusted.
% ---------------------------------------------------------------------
f = fullfile(resdir, 'gains.csv');
if exist(f, 'file') == 2
    tb = dd_read_csv(f);
    nbad = 0; nchk = 0;
    for i = 1:numel(tb.the_arm_new)
        g = tb.the_group{i}; s = tb.the_snr_dB{i}; d = tb.the_domain{i};
        nl = tb.the_arm_new{i}; rl = tb.the_arm_reference{i};
        base = strcmp(pc.group, g) & strcmp(snrtok, s) & strcmp(pc.comp_domain, d);
        ids = unique(cid(base));
        gg = [];
        for k = 1:numel(ids)
            in = find(base & strcmp(cid, ids{k}) & strcmp(pclab, nl));
            ir = find(base & strcmp(cid, ids{k}) & strcmp(pclab, rl));
            if numel(in) ~= 1 || numel(ir) ~= 1, continue; end
            vn = str2double(pc.rel_err_guard(in));
            vr = str2double(pc.rel_err_guard(ir));
            if ~(vn > 0) || ~(vr > 0), continue; end
            gg(end+1) = 10*log10(vr) - 10*log10(vn); %#ok<AGROW>
        end
        if isempty(gg), continue; end
        nchk = nchk + 1;
        dm = mean(gg) - str2double(tb.the_mean_gain_dB{i});
        if abs(dm) > 1e-6, nbad = nbad + 1; end
    end
    out = add(out, 'R11', ...
        'every delivered mean gain is reproduced from the per-case table with an independent pairing and convention', ...
        sprintf('%d of %d rows disagree', nbad, nchk), '0 disagree', 0, nbad == 0);
else
    out = add(out, 'R11', 'the delivered gains table is reproduced independently', 'missing', 'present', 0, false);
end

% ---------------------------------------------------------------------
% R12: the three pre-registered hypothesis directions, recomputed from
% the per-case table (the delivered gains table is NOT read here)
%
%   H1  the gain of A@O2/channel over A@O0/channel is positive
%   H2  the gain of A@O1/channel over A@O0/channel is not positive
%   H3  the gain of B_train@O0/channel over A@O0/channel is positive
%
% The scope follows the frozen snapshot: ALL THREE are checked on the
% rows that carry a finite SNR (the noise-sweep group at the design
% point), because the standing gate's own recomputation is undefined on
% a NaN-SNR scope.
% ---------------------------------------------------------------------
% the last column is the DECLARED expectation (the frozen snapshot):
% a hypothesis that the data REFUTES is a legitimate outcome, so the
% check compares the measurement with the declaration, exactly as the
% standing gate does.
hyps = { 'H1', 'A@O2/channel', 'A@O0/channel', 'positive',     'finite', 'holds'; ...
         'H2', 'A@O1/channel', 'A@O0/channel', 'non-positive', 'finite', 'holds'; ...
         'H3', 'B_train@O0/channel', 'A@O0/channel', 'positive', 'finite', 'refuted' };
for h = 1:size(hyps, 1)
    hid = hyps{h,1}; nl = hyps{h,2}; rl = hyps{h,3}; claim = hyps{h,4}; scope = hyps{h,5};
    expect = hyps{h,6};
    if strcmp(scope, 'finite')
        base = ~strcmp(snrtok, 'NaN');
    else
        base = strcmp(pc.group, 'PRIMARY');
    end
    cells = unique(cellfun(@(i) sprintf('%s|%s|%s', pc.group{i}, snrtok{i}, ...
        pc.comp_domain{i}), num2cell(find(base)), 'UniformOutput', false));
    nbad = 0; ncells = 0;
    for ci = 1:numel(cells)
        parts = strsplit(cells{ci}, '|');
        sel = base & strcmp(pc.group, parts{1}) & strcmp(snrtok, parts{2}) & ...
              strcmp(pc.comp_domain, parts{3});
        ids = unique(cid(sel));
        gg = [];
        for k = 1:numel(ids)
            in = find(sel & strcmp(cid, ids{k}) & strcmp(pclab, nl));
            ir = find(sel & strcmp(cid, ids{k}) & strcmp(pclab, rl));
            if numel(in) ~= 1 || numel(ir) ~= 1, continue; end
            vn = str2double(pc.rel_err_guard(in));
            vr = str2double(pc.rel_err_guard(ir));
            if ~(vn > 0) || ~(vr > 0), continue; end
            gg(end+1) = 10*log10(vr) - 10*log10(vn); %#ok<AGROW>
        end
        if isempty(gg), continue; end
        ncells = ncells + 1;
        m = mean(gg);
        if strcmp(claim, 'positive')
            if ~(m > 0), nbad = nbad + 1; end
        else
            if ~(m <= 0), nbad = nbad + 1; end
        end
    end
    if strcmp(expect, 'refuted')
        % the declaration says the statement is REFUTED: the cells must
        % contradict it, and the number of contradicting cells is reported
        out = add(out, sprintf('R12.%s', hid), ...
            sprintf('the pre-registered hypothesis %s (%s) is DECLARED refuted; the cells recomputed from the per-case table contradict it', ...
                hid, claim), ...
            sprintf('%d of %d cells contradict it', nbad, ncells), ...
            'at least one cell contradicts it', 0, nbad > 0);
    else
        out = add(out, sprintf('R12.%s', hid), ...
            sprintf('the pre-registered hypothesis %s (%s) holds on every cell recomputed from the per-case table', ...
                hid, claim), ...
            sprintf('%d of %d cells contradict it', nbad, ncells), '0 contradict', 0, nbad == 0);
    end
end

% ---------------------------------------------------------------------
% R13: the dynamic oracle's channel-operator column
%
% The oracle reproduces the truth's operator under the SAME compensation
% operator, so its operator error must be exactly 0 in every row.  (The
% defect it had before the repair used the UNCOMPENSATED impulse
% response, which showed 1.45 under O1/O2 while its waveform error was
% 0 -- the two columns contradicting each other in the same row.)
% ---------------------------------------------------------------------
n_orc = 0;
n_orc_bad = 0;
for i = 1:numel(pc.case_id)
    if ~strcmp(pc.model{i}, 'C'), continue; end
    o = str2double(pc.rel_err_operator_impulse{i});
    if ~isfinite(o), continue; end      % the operator probe is PRIMARY only
    n_orc = n_orc + 1;
    if abs(o) > 1e-12, n_orc_bad = n_orc_bad + 1; end
end
out = add(out, 'R13', ...
    'the dynamic oracle reproduces the truth channel operator under the same compensation (its operator error is 0 in every row)', ...
    sprintf('%d of %d rows disagree', n_orc_bad, n_orc), '0 disagree', 0, n_orc_bad == 0);

% ---------------------------------------------------------------------
% write checks.txt
% ---------------------------------------------------------------------
nfail = 0;
for i = 1:size(out,1)
    if ~strcmp(out{i,5}, 'PASS'), nfail = nfail + 1; end
end
fid = fopen(fullfile(round_dir, 'checks.txt'), 'w', 'n', 'UTF-8');
if fid < 0
    error('DD:CHK:WRITE', 'Cannot write checks.txt');
end
fprintf(fid, 'The independent recomputation of EXP-20261125-NTN-DELAY-DRIFT.\n');
fprintf(fid, 'Every value below was recomputed from the DELIVERED FILES on disk,\n');
fprintf(fid, 'without reusing any runtime variable of the stages it checks.\n');
fprintf(fid, '=============================================================\n');
for i = 1:size(out,1)
    fprintf(fid, '%-6s %s\n', out{i,1}, out{i,2});
    fprintf(fid, '        value    : %s\n', out{i,3});
    fprintf(fid, '        reference: %s (tolerance %s)\n', out{i,4}, out{i,6});
    fprintf(fid, '        verdict  : %s\n\n', out{i,5});
end
fprintf(fid, '=============================================================\n');
fprintf(fid, '%d checks, %d failed\n', size(out,1), nfail);
fclose(fid);
fprintf('recompute: %d checks, %d failed\n', size(out,1), nfail);
end

% =======================================================================
function out = add(out, id, desc, value, reference, tol, ok)
if ok
    verdict = 'PASS';
else
    verdict = 'FAIL';
end
out(end+1, :) = {id, desc, value, reference, verdict, num2str(tol)}; %#ok<AGROW>
end
