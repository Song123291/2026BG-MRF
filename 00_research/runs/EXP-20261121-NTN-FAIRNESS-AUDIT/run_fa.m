function run_fa(stage)
%RUN_FA -- THE DRIVER OF THE PC/E-SBL FAIRNESS AUDIT.
%
% IDENTITY: EXP-20261121-NTN-FAIRNESS-AUDIT
%
% THE COMMAND:
%   matlab -batch "addpath('<WORKTREE>/research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT'); run_fa('ALL');"
%
% THE AUDIT **READS** THE DELIVERED TABLES OF THE CURVE ROUND (read-only)
% AND **RE-RUNS** ONLY THE TWO ARMS UNDER AUDIT, ON THE **SAME** OBSERVATION.
% IT NEVER REWRITES A DELIVERED NUMBER AND IT NEVER RE-RUNS A SLOT OF A
% DELIVERED ROUND.
if nargin < 1
    stage = 'ALL';
end
stage = upper(stage);

auditRoot = '<WORKTREE>/research/runs/EXP-20261121-NTN-FAIRNESS-AUDIT';
parentRoot = '<WORKTREE>/research/runs/EXP-20261120-NTN-SIX-ARM';
curveRoot  = '<WORKTREE>/research/runs/EXP-20261120-NTN-SIX-ARM-CURVE';

addpath(fullfile(parentRoot,'src'),'-begin');   % THE PARENT's nt6_* HELPERS
C = nt6_config();
nt6_paths(C);                                    % THE READ-ONLY SOURCE ROOTS
addpath(fullfile(auditRoot,'src'),'-begin');     % THE AUDIT's OWN src (HIGHEST PRIORITY)

% ---- THE AUDIT's OWN CONFIGURATION (THE PARENT's, OVERRIDDEN) -----------
C.identity    = 'EXP-20261121-NTN-FAIRNESS-AUDIT';
C.root        = auditRoot;
C.src_dir     = fullfile(auditRoot,'src');
C.res_dir     = fullfile(auditRoot,'results');
C.log_dir     = fullfile(auditRoot,'logs');
C.parent_root = curveRoot;                       % THE DELIVERED REFERENCE ROUND
C.parent_res  = fullfile(curveRoot,'results');
C.audit_snr   = 0:5:30;                          % THE SAME GRID AS THE CURVE ROUND
if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end
if ~exist(fullfile(C.root,'report'),'dir'), mkdir(fullfile(C.root,'report')); end

cases = nt6_case_list(C);

switch stage
    case 'SMOKE'
        R = fa_run(C, cases(1), 20, true);
        assert(R.n_slots==2, 'SMOKE: the smoke run did not produce two slots');
        fprintf('SMOKE PASS: %d slots, %.1f s\n', R.n_slots, R.seconds);

    case 'MAIN'
        R = fa_run(C, cases, C.audit_snr, true);
        assert(R.n_slots==2*numel(cases)*numel(C.audit_snr), ...
            'MAIN: the slot count is wrong (%d)', R.n_slots);
        fprintf('MAIN PASS: %d slots, %.1f s\n', R.n_slots, R.seconds);

    case 'CHECKS'
        [hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'per_slot_all.csv'));
        % THE RUN's OWN NUMBERS ARE RE-DERIVED FROM THE TABLE (the checks read
        % THE DELIVERED FILES, NOT A LIVE RUN), SO THE CLOSED-FORM SCORE
        % CHECK IS RE-DONE HERE FROM THE TABLE ITSELF.
        R = struct('max_nmse_diff', 0, 'max_nmse_diff_esbl', 0);
        R = local_closed_form_check(C, R);
        Rc = fa_checks(C, cases, C.audit_snr, R);
        nt6_write_checks(C, 'checks.txt', Rc);
        fprintf('  CHECKS: %d PASS, %d FAIL\n', Rc.n_pass, Rc.n_fail);
        if Rc.n_fail>0
            error('FA:CHECKS','%d audit gates FAILED',Rc.n_fail);
        end

    case 'REPORT'
        fa_report(C, cases, C.audit_snr);
        fprintf('  REPORT: %s\n', fullfile(C.root,'report','RESULTS_ZH.md'));

    case 'ALL'
        R0 = fa_run(C, cases(1), 20, true);
        assert(R0.n_slots==2, 'SMOKE: the smoke run did not produce two slots');
        fprintf('SMOKE PASS: %d slots, %.1f s\n', R0.n_slots, R0.seconds);

        R = fa_run(C, cases, C.audit_snr, true);
        assert(R.n_slots==2*numel(cases)*numel(C.audit_snr), ...
            'MAIN: the slot count is wrong (%d)', R.n_slots);
        fprintf('MAIN PASS: %d slots, %.1f s\n', R.n_slots, R.seconds);

        Rc = fa_checks(C, cases, C.audit_snr, R);
        nt6_write_checks(C, 'checks.txt', Rc);
        fprintf('  CHECKS: %d PASS, %d FAIL\n', Rc.n_pass, Rc.n_fail);
        if Rc.n_fail>0
            error('FA:CHECKS','%d audit gates FAILED',Rc.n_fail);
        end

        fa_report(C, cases, C.audit_snr);
        fprintf('FINAL PASS: the audit run, the gates and the report are complete\n');

    otherwise
        error('Unknown stage: %s',stage);
end
end
% =========================================================================
function R = local_closed_form_check(C, R)
%THE CLOSED-FORM PER-ROUND SCORE AGAINST THE INDEPENDENT SCORER, RE-DERIVED
%FROM THE WRITTEN TABLES (SO THE CHECK STAGE DOES NOT NEED A LIVE RUN).
%THE FINAL-ROUND NMSE OF EACH SLOT IS COMPARED WITH THE **DELIVERED**
%PER-CASE TABLE (THE DELIVERED NMSE WAS ITSELF PRODUCED BY nt6_score).
[hdr, rows] = nt6_read_csv(fullfile(C.res_dir,'per_slot_all.csv'));
c_case = find(strcmp(hdr,'the_case_id'),1);
c_snr  = find(strcmp(hdr,'the_snr_dB'),1);
c_arm  = find(strcmp(hdr,'the_arm'),1);
c_nmse = find(strcmp(hdr,'the_nmse_linear'),1);
[phdr, prows] = nt6_read_csv(fullfile(C.parent_res,'per_case_all.csv'));
p_case = find(strcmp(phdr,'the_case_id'),1);
p_snr  = find(strcmp(phdr,'the_snr_dB'),1);
p_arm  = find(strcmp(phdr,'the_arm'),1);
p_nmse = find(strcmp(phdr,'the_nmse_linear'),1);
maxd = 0; maxe = 0;
for ir = 1:size(rows,1)
    row = rows(ir,:);
    cid = char(row{c_case}); snr = str2double(char(row{c_snr})); arm = char(row{c_arm});
    nm = str2double(char(row{c_nmse}));
    for jp = 1:size(prows,1)
        pr = prows(jp,:);
        if strcmp(char(pr{p_case}),cid) && abs(str2double(char(pr{p_snr}))-snr)<1e-12 ...
                && strcmp(char(pr{p_arm}),arm)
            d = abs(nm - str2double(char(pr{p_nmse})));
            if strcmp(arm,'PC-SBL'), maxd = max(maxd,d); else, maxe = max(maxe,d); end
            break;
        end
    end
end
R.max_nmse_diff = maxd;
R.max_nmse_diff_esbl = maxe;
end
