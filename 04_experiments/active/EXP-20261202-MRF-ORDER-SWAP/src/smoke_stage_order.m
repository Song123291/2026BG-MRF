% SMOKE: EXP-20261202-MRF-ORDER-SWAP
%
% IT EXERCISES THE STAGE-ORDER SWITCH ON A SYNTHETIC OBSERVATION AND IT
% PROVES THAT THE SWITCH IS **LIVE** (THAT THE REQUESTED BRANCH IS THE ONE
% THAT RAN).  THE LIVENESS PROBE IS THE POINT OF THIS FILE: A SWITCH THAT IS
% SILENTLY DROPPED BY A WHITELIST PRODUCES TWO IDENTICAL RESULTS, WHICH
% LOOKS LIKE "NO EFFECT" AND IS ACTUALLY "NOT TESTED".
%
% THE LIVENESS FIELDS ARE:
%   o.traj.stage_order_used   THE BRANCH THAT RAN (RECORDED IN dg BY mcl_step)
%   o.traj.gate_win           THE PER-COMPONENT RESIDUAL GATE, PER ROUND
%
% THE ORDER OF THE COMPARISON IS FIXED: THE BASELINE (v_first) FIRST, THEN
% THE VARIANT.  THE WALL CLOCK OF THE FIRST RUN CONTAINS THE JIT WARM-UP, SO
% THE TWO WALL CLOCKS ARE **NOT** COMPARABLE; THE TIMING FIELDS ARE EXCLUDED
% FROM THE EQUALITY VERDICT AND REPORTED SEPARATELY.
maxNumCompThreads(6);
here = fileparts(fileparts(mfilename('fullpath')));   % THE ROUND ROOT
addpath(fullfile(here,'src'));
C = tud_config();
Q = C.Q; Nd = C.N; Nl = C.M;
rng(7,'twister');
A = (randn(Nd*Nl,Q) + 1i*randn(Nd*Nl,Q))/sqrt(2);
h = zeros(Q,1);
h([10;200;350;500;700]) = 1+1i;
y = A*h + (randn(Nd*Nl,1) + 1i*randn(Nd*Nl,1))*0.1;
obs = struct('A',A,'y',y,'tau',0.01);
base = struct('learn',true,'T',6,'h_damp',0.3,'g_damp',0.3,'v_damp',0.3, ...
               'rho_damp',0,'vh_mode','damped','keep_h_traj',false, ...
               'final_residual_check',true);
variants = {'v_first','mstep_first'};
res = cell(numel(variants),1);
for iv = 1:numel(variants)
    cfg = base;
    cfg.stage_order = variants{iv};
    t0 = tic;
    res{iv} = mcl_arm(obs,cfg);
    fprintf('VARIANT %s  wall %.2f s\n', variants{iv}, toc(t0));
end

% ---- THE LIVENESS PROBE -------------------------------------------------
% THE BRANCH THAT RAN, READ BACK FROM THE ARM's OWN DIAGNOSTIC (NOT FROM
% THE REQUESTED VALUE): IF THE TWO ARE EQUAL, THE SWITCH IS DEAD.
used = cell(numel(variants),1);
for iv = 1:numel(variants)
    u = res{iv}.traj.stage_order_used;
    if ischar(u), used{iv} = u; else, used{iv} = strjoin(unique(u),','); end
end
fprintf('THE BRANCH THAT RAN: %s -> %s ; %s -> %s\n', ...
    variants{1}, used{1}, variants{2}, used{2});
liveness_ok = strcmp(used{1},variants{1}) && strcmp(used{2},variants{2});
fprintf('THE SWITCH IS LIVE: %d\n', liveness_ok);
if ~liveness_ok
    fprintf('SMOKE FAILED: THE SWITCH DID NOT REACH mcl_step\n');
    exit(3);
end

% ---- THE FIELD-BY-FIELD COMPARISON -------------------------------------
% THE TIMING FIELDS ARE EXCLUDED (THE JIT WARM-UP) AND REPORTED SEPARATELY.
TIMING = {'wall_cum','wall_s'};
fn = fieldnames(res{1});
fprintf('OUTPUT FIELDS: %s\n', strjoin(fn', ','));
fprintf('--- field-by-field comparison (v_first vs mstep_first) ---\n');
ndiff = 0; ntiming = 0;
for k = 1:numel(fn)
    name = fn{k};
    a = res{1}.(name); b = res{2}.(name);
    if any(strcmp(name,TIMING))
        sa = sprintf('%.6g s', sum(abs(double(a(:))))); sb = sprintf('%.6g s', sum(abs(double(b(:)))));
        tag = 'TIMING (NOT COMPARABLE)'; ntiming = ntiming+1;
    elseif isnumeric(a) || islogical(a)
        sa = sprintf('%.12g', sum(abs(double(a(:)))));
        sb = sprintf('%.12g', sum(abs(double(b(:)))));
        if strcmp(sa,sb), tag = 'SAME'; else, tag = 'DIFF'; ndiff = ndiff+1; end
    else
        sa = 'n/a'; sb = 'n/a'; tag = 'NON-NUMERIC';
    end
    fprintf('  %-26s %-18s %-18s %s\n', name, sa, sb, tag);
end
fprintf('FIELDS DIFFERING: %d of %d (the timing fields excluded: %d)\n', ...
    ndiff, numel(fn)-ntiming, ntiming);

% ---- THE PER-ROUND TRACE COMPARISON ------------------------------------
% THE SCALAR FIELDS CAN HIDE A PER-ROUND DIFFERENCE.  THE TRACES ARE
% COMPARED ROUND BY ROUND.
fprintf('--- the per-round traces, round by round ---\n');
tr_fields = {'h_norm','vvnorm','gnorm','rhonorm','eta_used','bn_used','bd_used','v_used', ...
             'res','change','gate_win','bp_conv','m_ok','step_used','valid'};
tr_diff = 0;
for tf = 1:numel(tr_fields)
    name = tr_fields{tf};
    if ~isfield(res{1}.traj,name), continue; end
    a = res{1}.traj.(name); b = res{2}.traj.(name);
    if ischar(a) || ischar(b)
        sa = 'char'; sb = 'char'; tag = 'SKIP';
    else
        a = double(a(:)); b = double(b(:));
        n = min(numel(a),numel(b));
        d = 0; dmax = 0;
        for i = 1:n
            if ~isequaln(a(i),b(i))
                d = d+1;
                dmax = max(dmax, abs(a(i)-b(i)));
            end
        end
        sa = sprintf('%d/%d differ', d, n); sb = sprintf('maxdiff %.3g', dmax);
        if d>0, tag = 'DIFF'; tr_diff = tr_diff+1; else, tag = 'SAME'; end
    end
    fprintf('  %-26s %-18s %-18s %s\n', name, sa, sb, tag);
end
fprintf('THE TRACES DIFFERING: %d of %d\n', tr_diff, numel(tr_fields));

% ---- THE RESULT FILE ----------------------------------------------------
tmpf = fullfile(here,'results','smoke_stage_order.tmp.txt');
fid = fopen(tmpf,'w');
fprintf(fid,'variant,field,value\n');
for iv = 1:numel(variants)
    o = res{iv}; f2 = fieldnames(o);
    for k = 1:numel(f2)
        v = o.(f2{k});
        if (isnumeric(v) || islogical(v)) && numel(v) == 1
            fprintf(fid,'%s,%s,%.12g\n', variants{iv}, f2{k}, double(v));
        end
    end
    fprintf(fid,'%s,the_branch_that_ran,%s\n', variants{iv}, used{iv});
end
fclose(fid);
movefile(tmpf, fullfile(here,'results','smoke_stage_order.csv'), 'f');
fprintf('SMOKE DONE\n');
