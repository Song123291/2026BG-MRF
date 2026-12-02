function R = prc_smoke(C)
%PRC_SMOKE -- ONE SLOT, ALL SEVEN ARMS (THE SIX REUSED + THE FITTED ONE).
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THE SMOKE SLOT IS **NOT** A RESULT SLOT: IT IS WRITTEN INTO ITS OWN
% DIRECTORY (results/smoke/) SO THAT IT NEVER MIXES WITH THE MAIN GRID.
R = struct();
cid = 'MAIN01'; snr = 0;
smoke_dir = fullfile(C.res_dir,'smoke');
if ~exist(smoke_dir,'dir'), mkdir(smoke_dir); end
S = nt6_scene_ntn(C,cid,snr);
input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
pf = fullfile(C.curve_case,sprintf('%s_S%02d.csv',cid,snr));
[ph,prows] = nt6_read_csv(pf);
p_sha = prows{1,find(strcmp(ph,'the_input_sha256'),1)};
assert(strcmp(p_sha,input_sha),'PRC:SMOKE', ...
    'the smoke slot''s input hash differs from the parent round''s');
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
t1 = tic;
Ra = prc_arms(C,S.G,obs,C.arm_fitted);
wall = toc(t1);
nmse = nt6_score(S.G,Ra.h_hat,S.H_path_grid);
nmse_db = 10*log10(max(nmse,realmin));
st = 'ok';
if Ra.iters ~= C.T_budget, st = Ra.status; end
if ~Ra.numerical_valid, st = 'degraded'; end
newrow = {cid, snr, C.T_budget, C.arm_fitted, C.arm_names{C.arm_fitted_ix}, ...
    input_sha, nmse, nmse_db, Ra.iters, C.T_budget, wall, ...
    NaN, Ra.cost_solver_s, Ra.n_outer, Ra.n_inner, Ra.n_calls, st, ...
    Ra.stop_reason, '', nt6_sha_num(Ra.h_hat), Ra.stop_reason, ...
    Ra.engine_version, S.tau, S.seed_noise, S.n_paths, S.n_occupied, S.Q, S.P};
ic_pc = find(strcmp(prows(:,find(strcmp(ph,'the_algorithm_id'),1)),'PC_CANDIDATE_UAMPE'),1);
rows = [prows(1:ic_pc,:); newrow; prows(ic_pc+1:end,:)];
fn = fullfile(smoke_dir,'SMOKE_S00.csv');
nt6_write_case(fn,rows);
R.n_rows = size(rows,1);
R.nmse_db = nmse_db;
R.nmse = nmse;
R.engine_version = Ra.engine_version;
fprintf('  SMOKE: %s @ %d dB, the paper_rel arm NMSE_dB = %.6f (%d rows)\n', ...
    cid,snr,nmse_db,R.n_rows);
end
