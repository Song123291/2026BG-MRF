% PROBE_CFO -- THE DISPLACEMENT MODEL, ON ONE CASE.
%
% FOR EACH CONDITION: THE RESIDUAL, THE NUMBER AND THE ENERGY SHARE OF THE
% RAYS THAT CHANGE DOPPLER BIN, THE GRID-MISALIGNMENT FLOOR, THE INPUT
% HASH (AGAINST THE CONTROL's) AND THE BG+MRF NMSE (AGAINST THE CHANNEL OF
% RECORD AND AGAINST THE RECEIVER-FRAME CHANNEL).
this_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(this_dir),'src'),'-begin');
C = cfo_config();
maxNumCompThreads(C.cfo.max_num_comp_threads);
nt6_paths(C);
conds = C.cfo.conditions;
cid = 'MAIN01'; snr = 0;
S0 = cfo_scene(C,cid,snr,conds(1));
sha0 = nt6_sha_num(sprintf('%s|%s|%.17g|%d',nt6_sha_num(S0.A),nt6_sha_num(S0.y),S0.tau,snr));
fprintf('condition | df[Hz] | n_moved | energy_moved | floor_id[lin] | floor_dis[lin] | pred_inc[dB] | nmse_abs[dB] | nmse_disp[dB]\n');
for i = 1:numel(conds)
    S = cfo_scene(C,cid,snr,conds(i));
    sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d',nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
    obs = struct('A',S.A,'y',S.y,'tau',S.tau);
    Ra = nt6_arms(C,S.G,obs,'MCL_CLOSED_LOOP_V1');
    nm_abs = 10*log10(nt6_score(S.G,Ra.h_hat,S.H_path_grid));
    nm_dis = 10*log10(nt6_score(S.G,Ra.h_hat,S.H_path_grid_d));
    pid = NaN;
    if S.cfo_floor_ideal > 0
        pid = 10*log10(S.cfo_floor_displaced/S.cfo_floor_ideal);
    end
    fprintf('%-16s | %9.5f | %8d | %13.6f | %13.6g | %14.6g | %10.4f | %11.4f | %12.4f | hash %s\n', ...
        S.cfo_cond, S.cfo_df_hz, S.cfo_n_moved, S.cfo_energy_moved_frac, ...
        S.cfo_floor_ideal, S.cfo_floor_displaced, pid, nm_abs, nm_dis, ...
        local_same(sha,sha0));
end
% ------------------------------------------------------------------------
function s = local_same(a,b)
if strcmp(a,b), s = 'SAME as A'; else, s = 'DIFFERENT from A'; end
end
