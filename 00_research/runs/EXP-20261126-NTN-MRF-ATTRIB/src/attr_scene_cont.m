% identity_group: EST

function S = attr_scene_cont(C, case_id, snr)
%ATTR_SCENE_CONT -- THE **CONTINUOUS-TRUTH WORLD** (BLOCK B).
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% THE PARENT's SCENE (nt6_scene_ntn) IS CALLED **UNTOUCHED**: IT BUILDS THE
% GRID, THE CANDIDATE SET, THE OPERATOR, THE NOISE SEED AND THE GRID-WORLD
% OBSERVATION.
%
% THIS FUNCTION ADDS THE **CONTINUOUS TRUTH**:
%   de(p) = paths(p).delay_s / ts          (THE CONTINUOUS DELAY, SAMPLES)
%   ne(p) = paths(p).doppler_hz / dnu_Hz   (THE CONTINUOUS DOPPLER, BINS)
%   g(p)  = paths(p).gain
% AND ITS ENERGY-PRESERVING SPLIT REPRESENTATION H_cont (attr_split.m).
% THE OBSERVATION IS THEN REBUILT FROM H_cont WITH THE **SAME** OPERATOR
% AND THE **SAME** NOISE SEED, SO THE TWO WORLDS DIFFER ONLY IN THE TRUTH
% THEY CARRY.
%
% THE POINT OF BLOCK B: THE INTEGER-GRID PATH MAP OF THE NTN CHANNEL HAS
% ONLY 2-13 OCCUPIED CELLS OUT OF 340, SO **THERE IS NO ADJACENT OCCUPIED
% PAIR** FOR THE COUPLING TO USE; THE CONTINUOUS TRUTH's SPLIT SPREADS THE
% SAME ENERGY OVER 14-20 CELLS **WITH GENUINE 2-D EXTENT**, SO THE TARGET
% **DOES** CARRY ADJACENCY. THAT IS THE SECOND POLE OF THE RULE.
%
% THE TRUTH IS NEVER REACHABLE FROM AN ARM.
S = nt6_scene_ntn(C,case_id,snr);
S.world = 'OFFGRID_CONT';
np = S.n_paths;
de = zeros(np,1); ne = zeros(np,1); g = zeros(np,1);
for p = 1:np
    de(p) = S.paths(p).delay_s / S.ts_s;
    ne(p) = S.paths(p).doppler_hz / C.ntn.dnu_Hz;
    g(p)  = S.paths(p).gain;
end
S.de = de; S.ne = ne; S.gain = g;
[Hc, info] = attr_split(de,ne,g,C.ntn.N,C.ntn.M);
S.H_cont = Hc;
S.split_info = info;
% THE OCCUPIED SETS (THE TWO CRITERIA's SUPPORTS).
S.sup_grid = find(S.H_path_grid(S.G.hidx) ~= 0);
S.sup_cont = find(Hc(S.G.hidx) ~= 0);
% THE FLOOR OF THE CONTINUOUS CRITERION: THE BEST ANY GRID ESTIMATE CAN
% REACH (THE ROUNDED PATH MAP IS THE CLOSEST GRID MAP TO THE CONTINUOUS
% TRUTH IN THE FULL-GRID COEFFICIENT METRIC).
S.floor_cont = norm(S.H_path_grid(:)-Hc(:))^2/norm(Hc(:))^2;
% THE ADJACENCY OF THE **CONTINUOUS** TARGET (THE MECHANISM QUANTITY OF
% BLOCK B): THE NUMBER OF CANDIDATE-GRAPH EDGES WHOSE BOTH ENDS CARRY
% ENERGY IN THE SPLIT TRUTH.
[n_adj, n_edges] = attr_adjacent_cont(S);
S.n_adjacent_cont = n_adj;
S.n_edges = n_edges;
S.expected_adjacent_cont = n_edges * (numel(S.sup_cont)/S.Q)^2;
% THE OBSERVATION OF THIS WORLD.
S.h_true = Hc(S.G.hidx);
[y, tau, oi] = nt6_observation(S.A, S.h_true, S.P, S.Q, snr, ...
    S.seed_noise, C.tdlc.rng_algorithm);
S.y = y; S.tau = tau; S.obs_info = oi;
S.noise = y - S.A*S.h_true;
S.input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
end
% ------------------------------------------------------------------------
function [n_adj, n_edges] = attr_adjacent_cont(S)
% THE ADJACENCY OF THE CONTINUOUS TRUTH: THE CANDIDATE-GRAPH EDGES WHOSE
% BOTH ENDS CARRY ENERGY IN THE SPLIT REPRESENTATION.
G = S.G;
occ = S.H_cont(G.hidx) ~= 0;
n_edges = G.n_doppler + G.n_delay;
n_adj = 0;
E = [G.doppler_edges; G.delay_edges];
for i = 1:size(E,1)
    if occ(E(i,1)) && occ(E(i,2)), n_adj = n_adj + 1; end
end
end
