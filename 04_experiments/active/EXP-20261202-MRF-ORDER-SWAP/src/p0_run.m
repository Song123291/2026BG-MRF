function R = p0_run(C)
%P0_RUN -- THE FORMAL COMPARISON OF EXP-20261202-MRF-ORDER-SWAP.
%
% IDENTITY: EXP-20261202-MRF-ORDER-SWAP
%
% THE GRID: EVERY (CHANNEL, SNR) OF THE PRE-REGISTERED LIST, EVERY VARIANT.
% FOR EACH (CHANNEL, SNR) THE FROZEN OBSERVATION IS LOADED **ONCE**, PERSISTED
% (ATOMICALLY) AND THEN **READ FROM THE PERSISTED FILE** BY EVERY VARIANT:
% "THE SAME OBSERVATION" IS THEREFORE TRUE BY CONSTRUCTION, NOT BY A POST-HOC
% COMPARISON.
%
% THE SCORE IS THE **DELIVERED** ONE (fa_nmse.m, THE FROZEN SCORER, COPIED
% VERBATIM INTO src/), ON THE FULL 64 x 128 GRID, AT THE FIXED ROUND 30 AND
% AT THE ARM's OWN STOP, EXACTLY AS THE DELIVERED ROUND SCORED ITS ROWS.
%
% EVERY ROW IS A ROW: A FAILURE, A NON-FINITE ESTIMATE OR AN EXCEPTION
% BECOMES A ROW WITH A STATUS AND A REASON.  NOTHING IS DROPPED.
%
% THE BUDGET (GATE G5) IS COUNTED IN **CALLS** AND IN **WALL CLOCK**,
% SEPARATELY.  WHEN EITHER IS EXHAUSTED THE RUN STOPS; IT NEVER RE-RUNS.
maxNumCompThreads(6);
R = struct();
R.identity = C.identity;
R.rows = {}; R.nfail = 0; R.ncalls = 0; R.wall_s = 0;
R.stop_reason = '';
R.ci_list = C.ci_list; R.snr_list = C.snr_list;
R.variant_names = C.variants.name;

% THE SCORER AND THE GRID: THE DELIVERED ONES.
Cf = fa_config(); G = tud_grid(tud_config());

% THE M-STEP OPTIONS: THE DELIVERED ARMS's.
%   MS_REG  THE DELIVERED **BASE** ARM's OPTIONS (THE REGISTERED FIXED-STEP
%          MODE, WHICH IGNORES THE STEP GRID ENTIRELY).
%   MS_FIX  THE DELIVERED **MSTEP_FIX** ARM's OPTIONS (THE 1-D MAXIMISATION
%          MODE, WHERE THE STEP GRID EXISTS).
% THEY ARE **TAKEN FROM THE ROUND's OWN BYTE-IDENTICAL COPY** OF
% mcl_config.m, WHICH IS THE SINGLE SOURCE OF TRUTH.
MS_REG = struct('linemode','registered','policy_tag','skip_all','bp',struct(), ...
    'grad_probe',[],'growth',1,'step0',[],'scan_grid',[],'scan_refine',0, ...
    'scan_rho',3,'step_cap',[]);
MS_FIX = mcl_config().mstep_opts;

% THE DELIVERED ROUND's REFERENCE ROWS (GATE G1): THE BASELINE MUST
% REPRODUCE THE REGISTERED NUMBERS OF THE ARM IT CLAIMS TO BE.
D = p0_delivered_refs(C);

t_start = tic;
for ic = 1:numel(C.ci_list)
  ci = C.ci_list(ic);
  for isn = 1:numel(C.snr_list)
    sn = C.snr_list(isn);
    % ---- the frozen observation, LOADED ONCE AND PERSISTED -------------
    K = p0_load_case(C,ci,sn);
    for iv = 1:numel(C.variants)
      V = C.variants(iv);
      % ---- the variant's configuration ---------------------------------
      cfg = struct('learn',true,'h_damp',0,'g_damp',0,'rho_damp',0,'v_damp',0, ...
        'vh_mode','damped','T',C.T_budget,'stop_on_stable',false, ...
        'keep_h_traj',true,'final_residual_check',true, ...
        'stage_order',V.stage_order);
      switch V.grid
        case ''
          % THE REFERENCE: THE 1-D MAXIMISATION MODE WITH ITS **DEFAULT**
          % GRID (THE DELIVERED MSTEP_FIX ARM's OPTIONS VERBATIM).
          cfg.mstep = MS_FIX;
        otherwise
          cfg.mstep = MS_FIX;
          if strcmp(V.grid,'coarse'), cfg.mstep.scan_grid = C.grid_coarse;
          else, cfg.mstep.scan_grid = C.grid_fine; end
      end
      if V.fixed_step_mode
        % THE DELIVERED BASE ARM's OPTIONS (THE REGISTERED FIXED-STEP MODE).
        cfg.mstep = MS_REG;
      end
      row = struct('the_ci',ci,'the_snr_dB',sn,'the_arm',V.name, ...
        'the_obs_sha',K.sha,'the_status','ok','the_failure_reason','', ...
        'the_nmse_fixed30',NaN,'the_nmse_stop',NaN,'the_iters',NaN, ...
        'the_wall_s',NaN,'the_n_bp',NaN,'the_n_bp_iter',NaN,'the_n_mstep',NaN, ...
        'the_n_reject',NaN,'the_n_invalid',NaN,'the_n_bp_not_conv',NaN, ...
        'the_residual',NaN,'the_gate_round',NaN,'the_converged',NaN, ...
        'the_stop_reason','','the_branch_that_ran','','the_n_grid',NaN, ...
        'the_linemode','','the_theta_eta',NaN,'the_theta_beta_nu',NaN, ...
        'the_theta_beta_tau',NaN,'the_ref_nmse_fixed30',NaN,'the_ref_arm','', ...
        'the_ref_rel_diff',NaN);
      % ---- the call (COUNTED, AND TIMED SEPARATELY) -------------------
      if R.ncalls >= C.max_calls
        R.stop_reason = 'the CALL budget is exhausted';
        row.the_status = 'budget_exhausted';
        row.the_failure_reason = 'the call budget is exhausted';
        R.rows{end+1} = row; R.nfail = R.nfail+1;
        p0_write(C,R); return;
      end
      R.ncalls = R.ncalls + 1;
      t0 = tic;
      try
        % THE PERSISTED FILE IS THE OBSERVATION (SO EVERY VARIANT SEES
        % THE SAME BYTES, NOT A RE-DERIVED OBSERVATION).
        B = load(K.file,'obs');
        o = mcl_arm(B.obs,cfg);
        w = toc(t0);
        row.the_wall_s = w; R.wall_s = R.wall_s + w;
        % ---- the score (THE DELIVERED SCORER) ------------------------
        h30 = o.h_hat;
        if ~isempty(o.h_traj) && numel(o.h_traj)>=C.T_budget && ~isempty(o.h_traj{C.T_budget})
          h30 = o.h_traj{C.T_budget};
        end
        row.the_nmse_fixed30 = fa_nmse(Cf,G,h30,K.truth.H);
        row.the_nmse_stop    = fa_nmse(Cf,G,o.h_hat,K.truth.H);
        row.the_iters = o.iters; row.the_n_bp = o.n_bp;
        row.the_n_bp_iter = o.n_bp_iter; row.the_n_mstep = o.n_mstep;
        row.the_n_reject = o.n_reject; row.the_n_invalid = o.n_invalid;
        row.the_n_bp_not_conv = o.n_bp_not_conv;
        row.the_residual = o.the_residual; row.the_gate_round = o.the_gate_round;
        row.the_converged = o.the_converged; row.the_stop_reason = o.the_stop_reason;
        row.the_branch_that_ran = p0_branch(o);
        row.the_linemode = cfg.mstep.linemode;
        row.the_theta_eta = o.theta(1); row.the_theta_beta_nu = o.theta(2);
        row.the_theta_beta_tau = o.theta(3);
        row.the_n_grid = p0_n_grid(cfg.mstep,Cf);
        % ---- the validity gates (EVERY ROW IS CHECKED) ----------------
        if ~isfinite(row.the_nmse_fixed30) || ~isfinite(row.the_nmse_stop)
          row.the_status = 'degraded'; row.the_failure_reason = 'the estimate is not finite';
          R.nfail = R.nfail+1;
        end
        if row.the_iters ~= C.T_budget
          row.the_status = 'short_budget'; row.the_failure_reason = 'the budget ended early';
          R.nfail = R.nfail+1;
        end
        if ~strcmp(row.the_branch_that_ran,V.stage_order)
          row.the_status = 'branch_mismatch';
          row.the_failure_reason = 'the branch that ran is not the requested one';
          R.nfail = R.nfail+1;
        end
        % ---- the reference row (GATE G1) -----------------------------
        % THE REFERENCE LOOKUP IS A **DIAGNOSTIC**, NOT A MEASUREMENT: A
        % FAILURE IN IT MUST NOT INVALIDATE THE ESTIMATE.  IT IS THEREFORE
        % IN ITS OWN TRY, AND IT SETS ONLY THE REFERENCE COLUMNS AND A
        % SEPARATE FLAG.
        try
          [rf, rr] = p0_ref(D,ci,sn,V.name);
          row.the_ref_arm = rf; row.the_ref_nmse_fixed30 = rr;
          if ~isempty(rr) && isfinite(row.the_nmse_fixed30) && rr>0
            row.the_ref_rel_diff = abs(row.the_nmse_fixed30-rr)/rr;
          end
        catch ME
          row.the_ref_arm = ['LOOKUP_FAILED: ' ME.message];
        end
      catch ME
        row.the_status = 'failed';
        row.the_failure_reason = ME.message;
        row.the_wall_s = toc(t0); R.wall_s = R.wall_s + row.the_wall_s;
        R.nfail = R.nfail+1;
      end
      R.rows{end+1} = row;
      fprintf('  %-16s ci=%3d snr=%2d  %-14s nmse30=%.6g it=%d wall=%.1fs %s\n', ...
        V.name, ci, sn, row.the_status, row.the_nmse_fixed30, row.the_iters, ...
        row.the_wall_s, row.the_branch_that_ran);
      if R.wall_s >= C.max_wall_s
        R.stop_reason = 'the WALL-CLOCK budget is exhausted';
        p0_write(C,R); return;
      end
    end
  end
end
R.wall_s = toc(t_start);
R.stop_reason = 'the grid finished';
p0_write(C,R);
end

% =========================================================================
function [arm, nm] = p0_ref(D, ci, sn, vname)
%P0_REF -- THE DELIVERED REFERENCE ROW OF A VARIANT, IF THERE IS ONE.
arm = ''; nm = NaN;
switch vname
  case 'V4_registered',    arm = 'BASE';
  case 'V0_scan1d_default', arm = 'MSTEP_FIX';
  otherwise, return;
end
k = find(D.ci==ci & D.snr==sn & strcmp(D.arm,arm),1);
% D.nmse IS A **NUMERIC** ARRAY (THE CELL VERSION COULD NOT BE COMPARED
% WITH `==`), SO IT IS INDEXED WITH **PARENTHESES**: BRACE INDEXING OF A
% NUMERIC ARRAY IS AN ERROR ("此类型的变量不支持使用花括号进行索引").
if ~isempty(k), nm = D.nmse(k); end
end

% -------------------------------------------------------------------------
function b = p0_branch(o)
%P0_BRANCH -- THE BRANCH THAT ACTUALLY RAN, READ BACK FROM THE ARM.
if isfield(o,'traj') && isfield(o.traj,'stage_order_used')
  u = o.traj.stage_order_used;
  if ischar(u), b = u; else, b = strjoin(unique(u),','); end
else
  b = 'unknown';
end
end

% -------------------------------------------------------------------------
function n = p0_n_grid(ms, Cf)
%P0_N_GRID -- THE SIZE OF THE STEP GRID THAT WAS **EFFECTIVELY** USED.
%
% IN THE 1-D MAXIMISATION MODE THE GRID IS THE SUPPLIED ONE, TRUNCATED AT
% THE STEP CAP (WHICH IS ALSO ADDED).  IN THE REGISTERED FIXED-STEP MODE
% THERE IS NO GRID (THE STEP IS FIXED AND THE LADDER HALVES).
if ~isfield(ms,'linemode') || ~strcmp(ms.linemode,'scan1d'), n = 0; return; end
sg = ms.scan_grid;
if isempty(sg)
  sg = unique([logspace(-4,1.5,24), Cf.learn_spec.direction_step_max ./ (2.^(0:4))]);
end
cap = ms.step_cap;
if isempty(cap), cap = Cf.learn_spec.direction_step_max; end
if ~isempty(cap) && isfinite(cap) && cap>0
  sg = unique([sg(sg<=cap), cap]);
  sg = sg(sg>0);
end
n = numel(sg);
end

% -------------------------------------------------------------------------
function p0_write(C,R)
%P0_WRITE -- THE PER-CASE TABLE (ATOMIC: THE TEMP FILE, THEN THE MOVE).
if ~exist(C.res,'dir'), mkdir(C.res); end
fn = fullfile(C.res,'per_case.csv');
tmpf = fullfile(C.res,'tmp_per_case.csv');
if ~isempty(R.rows)
  hdr = fieldnames(R.rows{1});
  fid = fopen(tmpf,'w');
  fprintf(fid,'%s\n',strjoin(hdr,','));
  for i = 1:numel(R.rows)
    r = R.rows{i};
    vals = cell(1,numel(hdr));
    for j = 1:numel(hdr)
      v = r.(hdr{j});
      if ischar(v)
        vals{j} = ['"' strrep(v,'"','""') '"'];
      elseif isnumeric(v) && isscalar(v)
        if isnan(v), vals{j} = 'NaN';
        elseif isinf(v), vals{j} = sprintf('%g',v);
        else, vals{j} = sprintf('%.17g',v); end
      else
        vals{j} = '""';
      end
    end
    fprintf(fid,'%s\n',strjoin(vals,','));
  end
  fclose(fid);
  movefile(tmpf,fn,'f');
end
% THE SUMMARY: THE AGGREGATE, PLUS THE BUDGET ACCOUNT.
fid = fopen(fullfile(C.res,'tmp_summary.csv'),'w');
fprintf(fid,'item,value,source\n');
fprintf(fid,'the_identity,%s,p0_config.m\n',R.identity);
fprintf(fid,'the_n_variants,%d,p0_config.m\n',numel(C.variants));
fprintf(fid,'the_n_cases,%d,pre-registered in card.md Sec.2\n',numel(C.ci_list)*numel(C.snr_list));
fprintf(fid,'the_n_rows,%d,the per-case table\n',numel(R.rows));
fprintf(fid,'the_nfail,%d,the per-case table\n',R.nfail);
fprintf(fid,'the_n_calls,%d,the run loop\n',R.ncalls);
fprintf(fid,'the_wall_s,%.6f,the run loop\n',R.wall_s);
fprintf(fid,'the_stop_reason,"%s",the run loop\n',R.stop_reason);
fclose(fid);
movefile(fullfile(C.res,'tmp_summary.csv'),fullfile(C.res,'summary.csv'),'f');
end
