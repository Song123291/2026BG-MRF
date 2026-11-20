function run_nt6_dev(stage)
%RUN_NT6_DEV -- THE DEV STAGE DRIVER OF EXP-20261120-NTN-SIX-ARM.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM
%
% THE STAGES:
%   D1     CARD GATE D1: THE HARNESS REPRODUCES THE DELIVERED SIX-ARM
%          NUMBERS OF THE SOURCE ROUND (BIT FOR BIT).
%   ALL    EVERY STAGE, IN THIS ORDER.
%
% THE COMMAND (FROM THIS ROUND's ROOT):
%   matlab -batch "run_nt6_dev('D1');"
%
% NOTHING HERE TOUCHES THE READ-ONLY ROUNDS. EVERY ARTEFACT OF THIS STAGE
% IS WRITTEN UNDER THIS ROUND's OWN DIRECTORIES.
if nargin<1 || isempty(stage), stage = 'ALL'; end
stage = upper(strtrim(stage));
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'src'),'-begin');
C = nt6_config();
nt6_paths(C);
if ~exist(C.res_dir,'dir'), mkdir(C.res_dir); end
if ~exist(C.log_dir,'dir'), mkdir(C.log_dir); end

stamp = datestr(now,'yyyymmddTHHMMSS');
logfn = fullfile(C.log_dir,sprintf('dev_%s_%s.log',lower(stage),stamp));
fid = fopen(logfn,'w','n','UTF-8');
assert(fid>0,'NT6:LOG','cannot write %s',logfn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'the_identity = %s\n',C.identity);
fprintf(fid,'the_stage = %s\n',stage);
fprintf(fid,'the_matlab = %s\n',version());
fprintf(fid,'the_started_at = %s\n',datestr(now,'yyyy-mm-dd HH:MM:SS'));
fprintf(fid,'the_command = matlab -batch "run_nt6_dev(''%s'');"\n',stage);

t_start = tic;
try
    switch stage
        case 'D1'
            R = nt6_d1(C,[111 112],0);
            nt6_write_checks(C,'dev_d1_checks.csv',R);
            fprintf(fid,'D1: %d checks, %d failed\n',size(R.rows,1),R.n_fail);
            fprintf('  D1: %d checks, %d PASS, %d FAIL\n',size(R.rows,1),R.n_pass,R.n_fail);
            for i = 1:size(R.rows,1)
                fprintf('    [%s] %s | %s | %s\n',R.rows{i,5},R.rows{i,2},R.rows{i,3},R.rows{i,4});
            end
            if R.n_fail>0
                error('NT6:D1','%d D1 checks FAILED',R.n_fail);
            end
        case 'SMOKE'
            R = nt6_smoke(C,'MAIN01',C.ntn.snr_grid(1));
            fprintf('  SMOKE: %s at %d dB (Q=%d, P=%d)\n',R.case_id,R.snr,R.Q,R.P);
            for i = 1:size(R.rows,1)
                fprintf('    %-14s nmse=%12.6g (%8.4f dB) iters=%3d status=%-8s wall=%7.2f s  %s\n', ...
                    R.rows{i,1},R.rows{i,3},R.rows{i,4},R.rows{i,5},R.rows{i,6},R.rows{i,7},R.rows{i,8});
            end
            fid2 = fopen(fullfile(C.res_dir,'dev_smoke_arms.csv'),'w','n','UTF-8');
            assert(fid2>0,'NT6:WRITE','cannot write the smoke table');
            fprintf(fid2,'the_arm,the_algorithm_id,the_nmse_linear,the_nmse_dB,the_iters,the_status,the_wall_s,the_reason\n');
            for i = 1:size(R.rows,1)
                fprintf(fid2,'%s,%s,%s,%s,%s,%s,%s,%s\n',R.rows{i,1},R.rows{i,2}, ...
                    num2str(R.rows{i,3},'%.17g'),num2str(R.rows{i,4},'%.17g'), ...
                    num2str(R.rows{i,5}),R.rows{i,6},num2str(R.rows{i,7},'%.6f'),R.rows{i,8});
            end
            fclose(fid2);
            fprintf('  SMOKE: %d failed arms\n',R.n_fail);
        case 'MAIN'
            cases = nt6_case_list(C);
            R = nt6_run(C,cases,C.ntn.snr_grid,true);
            fprintf('  MAIN: %d slots, %d failed, %.0f s\n',R.n_slots,R.n_failed,R.seconds);
        case 'STATS'
            R = nt6_stats(C);
            fprintf('  STATS: %d rows\n',R.n_rows);
        case 'CHECKS'
            R = nt6_checks(C,nt6_case_list(C),C.ntn.snr_grid);
            fprintf('  CHECKS: %d PASS, %d FAIL\n',R.n_pass,R.n_fail);
            if R.n_fail>0
                error('NT6:CHECKS','%d MAIN gate checks FAILED',R.n_fail);
            end
        case 'TRIAL'
            % A SMALL SUBSET, TO PROVE THE MAIN/STATS/CHECKS PIPELINE BEFORE
            % THE LONG RUN. IT WRITES INTO THE SAME CHECKPOINT DIRECTORY,
            % SO THE ROWS ARE **REUSED** BY THE FORMAL RUN (THE KEYS MATCH).
            cases = nt6_case_list(C);
            cases = cases(1:2);
            R = nt6_run(C,cases,C.ntn.snr_grid(1),true);
            fprintf('  TRIAL: %d slots, %d failed\n',R.n_slots,R.n_failed);
            R = nt6_stats(C);
            fprintf('  TRIAL STATS: %d rows\n',R.n_rows);
            R = nt6_checks(C,nt6_case_list(C),C.ntn.snr_grid);
            fprintf('  TRIAL CHECKS: %d PASS, %d FAIL (the count checks are EXPECTED to fail on a subset)\n', ...
                R.n_pass,R.n_fail);
        case 'FINAL'
            % THE POST-RUN PIPELINE: THE STATISTICS, THE VERDICT FILE AND
            % THE REPORT (THE REPORT's NUMBERS ARE READ FROM THE TABLES).
            R = nt6_stats(C);
            fprintf('  STATS: %d rows\n',R.n_rows);
            Rc = nt6_checks(C,nt6_case_list(C),C.ntn.snr_grid);
            fprintf('  CHECKS: %d PASS, %d FAIL\n',Rc.n_pass,Rc.n_fail);
            Rr = nt6_report(C);
            if Rc.n_fail>0
                error('NT6:CHECKS','%d MAIN gate checks FAILED',Rc.n_fail);
            end
        case 'D234'
            cases = nt6_case_list(C);
            fprintf('  D234: %d NTN cases, snr=%d dB\n',numel(cases),C.ntn.snr_grid(1));
            R = nt6_d234(C,cases,C.ntn.snr_grid(1));
            nt6_write_checks(C,'dev_d234_checks.csv',R);
            fprintf('  D234: %d checks, %d PASS, %d FAIL\n',size(R.rows,1),R.n_pass,R.n_fail);
            for i = 1:size(R.rows,1)
                fprintf('    [%s] %s | %s | %s\n',R.rows{i,5},R.rows{i,2},R.rows{i,3},R.rows{i,4});
            end
            if R.n_fail>0
                error('NT6:D234','%d D234 checks FAILED',R.n_fail);
            end
        case 'ALL'
            R = nt6_d1(C,[111 112],0);
            nt6_write_checks(C,'dev_d1_checks.csv',R);
            fprintf('  D1: %d checks, %d PASS, %d FAIL\n',size(R.rows,1),R.n_pass,R.n_fail);
            if R.n_fail>0
                error('NT6:D1','%d D1 checks FAILED',R.n_fail);
            end
            R = nt6_d234(C,nt6_case_list(C),C.ntn.snr_grid(1));
            nt6_write_checks(C,'dev_d234_checks.csv',R);
            fprintf('  D234: %d checks, %d PASS, %d FAIL\n',size(R.rows,1),R.n_pass,R.n_fail);
            if R.n_fail>0
                error('NT6:D234','%d D234 checks FAILED',R.n_fail);
            end
        otherwise
            error('NT6:STAGE','unknown stage %s',stage);
    end
    fprintf(fid,'DONE in %.1f s\n',toc(t_start));
catch err
    fprintf(fid,'FAILED: %s\n',err.message);
    rethrow(err);
end
end
