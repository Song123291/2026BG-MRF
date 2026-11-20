function S = nt6_scene_ntn(C, case_id, snr)
%NT6_SCENE_NTN -- THE TARGET SCENE: ONE CASE OF THE NTN-CDL-B CHANNEL.
%
% THE OBJECT THAT IS ESTIMATED IS THE **PATH GRID** OF THE NTN CHANNEL:
% THE SPARSE MATRIX WHOSE CELL (DOPPLER BIN, DELAY BIN) CARRIES THE GAIN
% OF EVERY RAY THAT LANDS IN IT. THIS IS THE SAME KIND OF OBJECT THE SOURCE
% FRAMEWORK ESTIMATES (THE INTEGER GRID TDL-C CHANNEL: 221 NONZEROS ON THE
% 64 x 128 GRID, THE WINDOW RESTRICTED TO THE CANDIDATE CELLS).
%
% THE NTN CHANNEL IS **NOT** AN INTEGER GRID CHANNEL: ITS DELAYS ARE
% FRACTIONAL AND ITS DOPPLERS CONTINUOUS. THE QUANTISATION TO THE INTEGER
% BINS IS THE PRICE OF THE FRAMEWORK (THE ARMS HAVE NO FRACTIONAL-DELAY
% CAPABILITY) AND IT IS **MEASURED AND REGISTERED**, NOT HIDDEN:
% S.quant_delay_samples, S.quant_doppler_bins and S.dd_phase_error_rad.
%
% EVERYTHING THE CANDIDATE SET NEEDS COMES FROM THE REGISTERED CONSTANTS
% (THE STANDARD's SCENARIO ENVELOPE), NEVER FROM THE REALISATION: THE
% CANDIDATE SET IS BUILT BY nt6_grid FROM C.ntn.k_min/k_max/l_min/l_max.
%
% THE OBSERVATION USES THE SOURCE FRAMEWORK's PROTOCOL (nt6_matrix AND
% nt6_observation): A RANDOM SUBSAMPLE OF THE ROWS OF THE Q-POINT DFT AND
% THE KNOWN NOISE VARIANCE tau.
S = struct();
S.scene = 'NTN';
S.case_id = case_id; S.snr = snr;
T = C.ntn;
S.case_file = fullfile(C.ntn_cases,[case_id '.mat']);
assert(exist(S.case_file,'file')==2,'NT6:NTN','the case %s is missing',S.case_file);
D = load(S.case_file);
assert(isfield(D,'paths') && isfield(D,'h_dd_coherent'), ...
    'NT6:NTN','the case %s has no paths',case_id);
S.paths = D.paths;
S.h_dd_coherent = D.h_dd_coherent;
if isfield(D,'obs_phys'), S.has_physical_observation = true; else, S.has_physical_observation = false; end

ts = 1/(T.M*T.df_Hz);
S.ts_s = ts;

% ---- the path grid: the sparse target ---------------------------------
np = numel(S.paths);
d_bin = zeros(np,1);
n_bin = zeros(np,1);
for p = 1:np
    d_bin(p) = round(S.paths(p).delay_s/ts);
    n_bin(p) = round(S.paths(p).doppler_hz/T.dnu_Hz);
end
S.d_bin = d_bin; S.n_bin = n_bin;
rows = mod(n_bin,T.N)+1;
cols = d_bin+1;
assert(all(cols>=1 & cols<=T.M),'NT6:NTN','a path delay is outside the grid');
Hpg = complex(zeros(T.N,T.M));
for p = 1:np
    Hpg(rows(p),cols(p)) = Hpg(rows(p),cols(p)) + S.paths(p).gain;
end
S.H_path_grid = Hpg;
S.n_paths = np;
S.n_occupied = nnz(Hpg);

% ---- the quantisation error (THE PHYSICAL FIDELITY, REGISTERED) --------
d_exact = zeros(np,1);
for p = 1:np
    d_exact(p) = S.paths(p).delay_s/ts;
end
n_exact = zeros(np,1);
for p = 1:np
    n_exact(p) = S.paths(p).doppler_hz/T.dnu_Hz;
end
S.quant_delay_samples = abs(d_bin - d_exact);
S.quant_doppler_bins  = abs(n_bin - n_exact);
S.max_quant_delay_samples = max(S.quant_delay_samples);
S.max_quant_doppler_bins  = max(S.quant_doppler_bins);
% THE DD-DOMAIN PHASE ERROR CAUSED BY THE DELAY QUANTISATION, OVER THE
% USED BAND (THE BANDWIDTH IS M*df THE FULL GRID, THE OCCUPIED BAND IS
% SET BY THE PILOT; THE WORST CASE OVER THE FULL fs IS THE SAFE BOUND).
S.dd_phase_error_rad = 2*pi*S.max_quant_delay_samples*(T.M*T.df_Hz/2)/(T.M*T.df_Hz);

% ---- the DD-DOMAIN FIDELITY OF THE TARGET (REGISTERED, NOT HIDDEN) -----
% THE DD-DOMAIN RESPONSE THAT THE QUANTISED TARGET IMPLIES (EVERY PATH AT
% ITS ROUNDED DELAY AND ITS **EXACT** DOPPLER) AGAINST THE PHYSICAL
% CHAIN's OWN ANALYTIC RESPONSE (THE DELIVERED h_dd_coherent, WHICH
% CARRIES THE FRACTIONAL-DELAY FILTER's REAL RESPONSE).
% THE DIFFERENCE IS THE SUM OF THE DELAY AND THE DOPPLER QUANTISATIONS
% AND OF THE FILTER's OWN FRACTIONAL-DELAY APPROXIMATION. IT IS THE
% PRICE OF THE INTEGER-BIN TARGET AND IT IS **NOT** PART OF ANY SCORE:
% THE ARMS AND THE SCORER SHARE THE SAME TARGET.
wq = 2*pi*(0:T.M-1)/T.M;
Hq = complex(zeros(T.N,T.M));
for p = 1:np
    Hd_p  = exp(-1j*wq*d_bin(p));                                      % 1 x M
    Dop_p = exp(-1j*2*pi*(0:T.N-1)'*(S.paths(p).doppler_hz/T.df_Hz));  % N x 1
    Hq = Hq + S.paths(p).gain * (Dop_p * Hd_p);                        % N x M
end
S.H_dd_quantised = Hq;
% THE DELIVERED h_dd_coherent IS THE **TIME-DOMAIN** RESPONSE (THE ifft2 OF
% THE DD TRANSFER FUNCTION, SEE ns_dd_analytic), SO THE COMPARISON MUST BE
% MADE IN THE SAME DOMAIN: ifft2(Hq) AGAINST h_dd_coherent.
hq = ifft2(Hq);
S.dd_fidelity_rel = norm(hq(:)-S.h_dd_coherent(:))/norm(S.h_dd_coherent(:));
S.dd_fidelity_db = 20*log10(max(S.dd_fidelity_rel,realmin));

% ---- the candidate set (FROM THE REGISTERED CONSTANTS ONLY) -----------
G = nt6_grid(T.N, T.M, T.k_min, T.k_max, T.l_min, T.l_max);
S.G = G;
S.Q = G.Q;
h = Hpg(G.hidx);
S.h = h;
S.h_nonzero = nnz(h);

% ---- the coverage of the candidate set (A DIAGNOSTIC, NOT A DEFINITION)
in_mask = false(T.N,T.M);
in_mask(G.hidx) = true;
e_all = sum(abs(Hpg(:)).^2);
e_in  = sum(abs(Hpg(in_mask)).^2);
S.energy_coverage = e_in/e_all;
S.occupied_inside = nnz((Hpg~=0) & in_mask);
S.occupied_outside = S.n_occupied - S.occupied_inside;
S.occupied_outside_list = find((Hpg~=0) & ~in_mask);

% ---- the operator and the observation ---------------------------------
S.P = round(0.7*G.Q);            % THE SAME COMPRESSION RATIO AS THE SOURCE
S.seed_matrix = C.ntn.seed_matrix;
S.seed_noise = C.ntn.seed_noise_base + 1000*local_case_index(case_id);
A = nt6_matrix(G.Q, S.P, S.seed_matrix, C.tdlc.rng_algorithm);
S.A = A;
[y, tau, oi] = nt6_observation(A, h, S.P, G.Q, snr, S.seed_noise, C.tdlc.rng_algorithm);
S.y = y; S.tau = tau; S.obs_info = oi;
% THE MODEL-EXACT OBSERVATION AND THE REALISED NOISE (THE D2 GATE CHECKS
% THEIR CONSISTENCY WITH tau)
S.y_ideal = A*h;
S.noise = y - S.y_ideal;
S.rel_noise_energy = (sum(abs(S.noise).^2)/max(sum(abs(S.y).^2),realmin));
end
% ------------------------------------------------------------------------
function idx = local_case_index(case_id)
% THE CASE INDEX OF THE NOISE SEED: THE NUMERIC PARTS OF THE CASE NAME
% (MAIN07 -> 7, SPEED03_500 -> 3*1000+500, DS02_20 -> 2*1000+20). IT IS
% A FUNCTION OF THE CASE NAME ONLY. THE DIGITS ARE EXTRACTED WITH A
% REGEXP: A FIXED CHARACTER POSITION IS WRONG (THE GROUP PREFIXES HAVE
% DIFFERENT LENGTHS: MAIN / SPEED / DS).
nums = regexp(case_id,'\d+','match');
idx = 0;
for i = 1:numel(nums)
    idx = idx*1000 + str2double(nums{i});
end
end
