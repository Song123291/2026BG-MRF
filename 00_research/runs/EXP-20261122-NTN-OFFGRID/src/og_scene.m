function S = og_scene(C, case_id, snr, world)
%OG_SCENE -- THE SCENE OF EXP-20261122-NTN-OFFGRID: THE TWO WORLDS.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE PARENT's SCENE (nt6_scene_ntn) IS CALLED **UNTOUCHED**: IT BUILDS
% THE GRID, THE CANDIDATE SET, THE OPERATOR, THE NOISE SEED AND THE
% **GRID-WORLD** OBSERVATION (WHICH MUST BE BITWISE THE UPSTREAM's --
% GATE M5).
%
% THIS FUNCTION ADDS THE **CONTINUOUS TRUTH**:
%   de(p) = paths(p).delay_s / ts          (THE CONTINUOUS DELAY, SAMPLES)
%   ne(p) = paths(p).doppler_hz / dnu_Hz   (THE CONTINUOUS DOPPLER, BINS)
%   g(p)  = paths(p).gain
% AND ITS SPLIT REPRESENTATION H_cont (og_split.m). THE **OFFGRID** WORLD
% THEN REBUILDS THE OBSERVATION FROM H_cont WITH THE **SAME** OPERATOR,
% THE **SAME** NOISE SEED AND THE **SAME** PROTOCOL (nt6_observation), SO
% THE TWO WORLDS DIFFER ONLY IN THE TRUTH THEY CARRY:
%
%   tau IS DERIVED FROM THE ENERGY OF THE TRUTH THAT IS ACTUALLY USED,
%   SO SNR_eq IS EXACTLY THE REQUESTED SNR IN BOTH WORLDS (THE PROTOCOL
%   IS INHERITED, INCLUDING ITS DECLARED ASSUMPTION THAT THE RECEIVER
%   KNOWS THE SIGNAL ENERGY EXACTLY).
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
assert(any(strcmp(world,C.og.worlds)),'OG:SCENE','unknown world %s',world);
S = nt6_scene_ntn(C,case_id,snr);
S.world = world;
S.the_world_id = world;
% ---- THE CONTINUOUS TRUTH ---------------------------------------------
np = S.n_paths;
de = zeros(np,1); ne = zeros(np,1); g = zeros(np,1);
for p = 1:np
    de(p) = S.paths(p).delay_s / S.ts_s;
    ne(p) = S.paths(p).doppler_hz / C.ntn.dnu_Hz;
    g(p)  = S.paths(p).gain;
end
S.de = de; S.ne = ne; S.gain = g;
[Hc, info] = og_split(de,ne,g,C.ntn.N,C.ntn.M);
S.H_cont = Hc;
S.split_info = info;
% THE GRID-DOMAIN POSITIONS OF THE ROUNDED TRUTH (FOR THE GATES).
S.d_bin = round(de); S.n_bin = round(ne);
% ---- THE FLOORS AND THE COVERAGE --------------------------------------
G = S.G;
tmp = zeros(C.ntn.N,C.ntn.M);
tmp(G.hidx) = S.H_path_grid(G.hidx);
S.energy_grid_total = sum(abs(S.H_path_grid(:)).^2);
S.energy_grid_outside = sum(abs(S.H_path_grid(:)-tmp(:)).^2);
S.energy_cont_total = sum(abs(Hc(:)).^2);
% THE **IRRECOVERABLE** PART: THE ENERGY OF THE CONTINUOUS TRUTH ON THE
% CELLS **OUTSIDE** THE CANDIDATE SET (THE ESTIMATE IS ZERO THERE BY
% CONSTRUCTION). IT IS **NOT** THE DIFFERENCE FROM THE ROUNDED MAP (THAT
% IS THE QUANTISATION RESIDUAL, WHICH IS THE FLOOR BELOW): FOR THE
% CONTINUOUS TRUTH THE OUTSIDE ENERGY MUST BE SUMMED OVER THE CELLS
% OUTSIDE THE CANDIDATE SET.
in_mask = false(C.ntn.N,C.ntn.M);
in_mask(G.hidx) = true;
S.energy_cont_outside = sum(abs(Hc(~in_mask)).^2);
% THE QUANTISATION OFFSET (THE DISTANCE FROM THE ROUNDED CELL): THE
% PHYSICALLY MEANINGFUL "HOW OFF-GRID IS THIS CHANNEL" NUMBER. IT IS
% ALWAYS <= 0.5, WHEREAS THE SPLIT's FLOOR-RELATIVE FRACTIONAL PART
% (S.split_info.frac_*) LIES IN [0,1).
S.max_abs_offset_delay = max(abs(de - round(de)));
S.max_abs_offset_doppler = max(abs(ne - round(ne)));
S.min_abs_offset_delay = min(abs(de - round(de)));
S.min_abs_offset_doppler = min(abs(ne - round(ne)));
% THE FLOOR OF THE CONTINUOUS CRITERION: THE BEST ANY GRID ESTIMATE CAN
% REACH (THE ROUNDED PATH MAP IS THE CLOSEST GRID MAP TO THE CONTINUOUS
% TRUTH IN THE FULL-GRID COEFFICIENT METRIC -- IT IS THE ORTHOGONAL
% PROJECTION OF THE SPLIT ONTO THE ROUNDED SUPPORT).
S.floor_cont = norm(S.H_path_grid(:)-Hc(:))^2/norm(Hc(:))^2;
% THE OCCUPIED SETS (THE TWO CRITERIA's SUPPORTS).
S.sup_grid = find(S.H_path_grid(G.hidx) ~= 0);
S.sup_cont = find(Hc(G.hidx) ~= 0);
% ---- THE OBSERVATION OF THIS WORLD -------------------------------------
switch world
    case 'GRID'
        % THE UPSTREAM's OBSERVATION, BIT FOR BIT.
        S.h_true = S.H_path_grid(G.hidx);
        S.y = S.y; S.tau = S.tau; S.obs_info = S.obs_info;
    case 'OFFGRID'
        S.h_true = Hc(G.hidx);
        [y, tau, oi] = nt6_observation(S.A, S.h_true, S.P, S.Q, snr, ...
            S.seed_noise, C.tdlc.rng_algorithm);
        S.y = y; S.tau = tau; S.obs_info = oi;
        S.noise = y - S.A*S.h_true;
end
S.input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
end
