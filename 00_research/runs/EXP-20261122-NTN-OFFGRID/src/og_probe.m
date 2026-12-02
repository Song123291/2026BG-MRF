function R = og_probe(case_ids)
%OG_PROBE -- THE DESIGN PROBE OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE QUESTION THIS PROBE ANSWERS (BEFORE ANY DESIGN IS FIXED):
%
%   (1) WHAT ARE THE **CONTINUOUS** TRUTH'S FIELDS, EXACTLY? (THE FIELD
%       NAMES MUST BE READ, NOT GUESSED.)
%   (2) HOW BIG ARE THE FRACTIONAL OFFSETS (THE DELAY AND THE DOPPLER,
%       IN THE GRID's OWN UNITS)?
%   (3) HOW DOES THE **CONTINUOUS TRUTH** PROJECT ONTO THE CANDIDATE
%       GRID UNDER THE MATCHED-FILTER (DIRICHLET) PROJECTION, AND HOW
%       DENSE IS THE RESULT? (IF IT IS DENSE, THE SPARSE ARMS ARE FACED
%       WITH A DIFFERENT PROBLEM AND THE DESIGN MUST SAY SO.)
%   (4) HOW MUCH OF THE CONTINUOUS TRUTH's ENERGY FALLS **OUTSIDE** THE
%       CANDIDATE SET (THE IRRECOVERABLE PART, `R12`-STYLE)?
%   (5) HOW LARGE IS THE DD-DOMAIN FIDELITY GAP BETWEEN THE PHYSICAL
%       CHANNEL AND THE ROUNDED PATH GRID?
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE; EVERY PATH IS DERIVED FROM
% THIS FILE's OWN LOCATION.
if nargin < 1 || isempty(case_ids)
    case_ids = {'MAIN01','MAIN02','SPEED01_500'};
end
this_dir = fileparts(mfilename('fullpath'));
round_dir = fileparts(this_dir);
research = fileparts(fileparts(round_dir));
project = fileparts(research);
% THE NTN SCENARIO ROUND (READ-ONLY): ITS data/cases HOLD THE CONTINUOUS
% TRUTH. THE DIRECTORY IS FOUND THROUGH THE PROJECT's OWN NAMED ROOT, NOT
% THROUGH A LITERAL (THE PATH CONTAINS NON-ASCII SEGMENTS).
exps = dir(fullfile(project,'*'));
names = {exps.name};
hit = '';
for i = 1:numel(names)
    if ~exps(i).isdir, continue; end
    p = fullfile(project,names{i},'experiments', ...
        'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112');
    if exist(p,'dir')==7, hit = p; end
end
assert(~isempty(hit),'OG:PROBE','the NTN scenario root was not found');
addpath(fullfile(research,'runs','EXP-20261120-NTN-SIX-ARM','src'),'-begin');
cases_dir = fullfile(hit,'data','cases');
assert(exist(cases_dir,'dir')==7,'OG:PROBE','the cases dir is missing: %s',cases_dir);

% THE GRID CONSTANTS (VERBATIM FROM EXP-20261122-NTN-PCVARIANTS/src/pv_config.m).
N = 128; M = 1024; df_Hz = 15000;
ts = 1/(M*df_Hz);
dnu_Hz = df_Hz/N;
k_min = -8; k_max = 8; l_min = 0; l_max = 19;
% THE ORDER IS THE ONE OF nt6_grid.m, VERBATIM: THE FIRST OUTPUT OF ndgrid
% VARIES ALONG THE ROWS. (SWAPPING THE TWO OUTPUTS SILENTLY MIXES THE
% DOPPLER AND THE DELAY AXES AND PRODUCES A NEGATIVE COLUMN INDEX.)
[l_arr, k_arr] = ndgrid(l_min:l_max, k_min:k_max);
K = k_max-k_min+1; Lg = l_max-l_min+1;
Q = K*Lg;
cand_k = k_arr(:); cand_l = l_arr(:);
hidx = sub2ind([N M], mod(cand_k,N)+1, cand_l+1);

R = struct();
R.cases_dir = cases_dir;
R.n_cases = numel(case_ids);
R.rows = {};
for ic = 1:numel(case_ids)
    cid = case_ids{ic};
    fn = fullfile(cases_dir,[cid '.mat']);
    D = load(fn);
    f = fieldnames(D);
    P = D.paths;
    pf = fieldnames(P);
    np = numel(P);
    delay_s = zeros(np,1); doppler_hz = zeros(np,1);
    gain = zeros(np,1);
    for p = 1:np
        delay_s(p) = P(p).delay_s;
        doppler_hz(p) = P(p).doppler_hz;
        gain(p) = P(p).gain;
    end
    d_e = delay_s/ts;               % THE CONTINUOUS DELAY, IN SAMPLES
    n_e = doppler_hz/dnu_Hz;        % THE CONTINUOUS DOPPLER, IN BINS
    d_b = round(d_e); n_b = round(n_e);
    eps_d = d_e - d_b; eps_n = n_e - n_b;
    % ---- THE ROUNDED PATH GRID (THE PROGRAM's TRUTH) -------------------
    Hpg = complex(zeros(N,M));
    for p = 1:np
        Hpg(mod(n_b(p),N)+1, d_b(p)+1) = Hpg(mod(n_b(p),N)+1, d_b(p)+1) + gain(p);
    end
    % ---- THE MATCHED-FILTER (DIRICHLET) PROJECTION OF THE CONTINUOUS TRUTH
    Hc = complex(zeros(N,M));
    for p = 1:np
        kn = og_dirichlet_norm(n_e(p) - cand_k, N);
        km = og_dirichlet_norm(d_e(p) - cand_l, M);
        contrib = gain(p) * (kn(:) .* km(:));
        Hc(hidx) = Hc(hidx) + contrib;
    end
    % ---- THE ENERGY ACCOUNTING ----------------------------------------
    in_mask = false(N,M); in_mask(hidx) = true;
    e_all_c = sum(abs(Hc(:)).^2);
    e_in_c = sum(abs(Hc(in_mask)).^2);
    e_all_g = sum(abs(Hpg(:)).^2);
    e_in_g = sum(abs(Hpg(in_mask)).^2);
    % THE EFFECTIVE SPARSITY OF THE PROJECTED CONTINUOUS TRUTH: HOW MANY
    % CANDIDATE CELLS HOLD 99 % OF ITS ENERGY.
    ac = sort(abs(Hc(hidx)).^2,'descend');
    csum = cumsum(ac)/max(e_in_c,realmin);
    n99 = find(csum>=0.99,1,'first');
    % THE SAME FOR THE ROUNDED TRUTH (ITS SUPPORT).
    n99_grid = nnz(Hpg(in_mask));
    % ---- THE DD-DOMAIN FIDELITY (PHYSICAL vs ROUNDED) -------------------
    wq = 2*pi*(0:M-1)/M;
    Hq = complex(zeros(N,M));
    Yex = complex(zeros(N,M));     % THE **CONTINUOUS** TRUTH's DD RESPONSE
    for p = 1:np
        Hd_p  = exp(-1j*wq*d_b(p));
        Dop_p = exp(-1j*2*pi*(0:N-1)'*(doppler_hz(p)/df_Hz));
        Hq = Hq + gain(p)*(Dop_p*Hd_p);
        % THE EXACT (UNQUANTISED) ATOM, IN THE SAME CONVENTION.
        Hd_e  = exp(-1j*wq*d_e(p));
        Dop_e = exp(-1j*2*pi*(0:N-1)'*(n_e(p)/N));
        Yex = Yex + gain(p)*(Dop_e*Hd_e);
    end
    hq = ifft2(Hq);
    fid_rel = norm(hq(:)-D.h_dd_coherent(:))/norm(D.h_dd_coherent(:));
    % ---- THE PURE-QUANTISATION FLOOR OF THE CONTINUOUS CRITERION --------
    % THE DD-DOMAIN FLOOR: THE BEST NMSE **ANY** GRID ESTIMATE CAN REACH
    % UNDER THE CONTINUOUS (DD-RESPONSE) CRITERION IS THE DISTANCE FROM
    % THE ROUNDED PATH GRID TO THE **CONTINUOUS** DD RESPONSE.
    floor_dd = norm(Hq-Yex)^2/norm(Yex(:))^2;
    % THE SAME NUMBER IN THE COEFFICIENT DOMAIN (PARSEVAL): THE FLOOR IS
    % ||H_grid - H_cont||^2 / ||H_cont||^2.
    floor_co = norm(Hpg(:)-Hc(:))^2/norm(Hc(:))^2;
    % THE SPLIT MODEL (THE CFORESID ROUND's ENERGY-PRESERVING SPLIT) FOR
    % COMPARISON: TWO CELLS PER RAY, THE ENERGY EXACTLY PRESERVED.
    Hs = complex(zeros(N,M));
    for p = 1:np
        fd = floor(d_e(p)); fr = d_e(p)-fd;
        fn = floor(n_e(p)); rn = n_e(p)-fn;
        Hs(mod(fn,N)+1, fd+1)   = Hs(mod(fn,N)+1, fd+1)   + gain(p)*sqrt(1-fr)*sqrt(1-rn);
        Hs(mod(fn+1,N)+1, fd+1) = Hs(mod(fn+1,N)+1, fd+1) + gain(p)*sqrt(rn)*sqrt(1-fr);
        Hs(mod(fn,N)+1, fd+2)   = Hs(mod(fn,N)+1, fd+2)   + gain(p)*sqrt(1-rn)*sqrt(fr);
        Hs(mod(fn+1,N)+1, fd+2) = Hs(mod(fn+1,N)+1, fd+2) + gain(p)*sqrt(rn)*sqrt(fr);
    end
    floor_split = norm(fft2(Hs)-Yex)^2/norm(Yex(:))^2;
    % THE PHYSICAL RESPONSE vs THE EXACT ATOM (THE FILTER's OWN ERROR).
    hy = ifft2(Yex);
    filt_rel = norm(hy(:)-D.h_dd_coherent(:))/norm(D.h_dd_coherent(:));
    % ---- THE ROW -------------------------------------------------------
    row = {cid, strjoin(pf,'|'), strjoin(f,'|'), np, ...
        max(abs(eps_d)), mean(abs(eps_d)), ...
        max(abs(eps_n)), mean(abs(eps_n)), ...
        nnz(Hpg), n99_grid, n99, ...
        e_in_c/max(e_all_c,realmin), e_in_g/max(e_all_g,realmin), ...
        norm(Hc(:))/norm(Hpg(:)), ...
        e_all_c/max(e_all_g,realmin), ...
        20*log10(max(fid_rel,realmin)), ...
        sum(abs(Hpg(:))~=0), sum(abs(Hc(hidx))~=0), ...
        10*log10(max(floor_dd,realmin)), 10*log10(max(floor_co,realmin)), ...
        10*log10(max(floor_split,realmin)), 20*log10(max(filt_rel,realmin)), ...
        nnz(Hs(hidx))};
    R.rows{end+1} = row;
    if ic == 1
        R.top_fields = f;
        R.path_fields = pf;
        R.n_top = numel(f);
        R.example_paths = P(1);
    end
end
R.headers = {'the_case_id','the_path_fields','the_top_fields','the_n_paths', ...
    'the_max_abs_eps_delay','the_mean_abs_eps_delay', ...
    'the_max_abs_eps_doppler','the_mean_abs_eps_doppler', ...
    'the_n_occ_grid','the_n99_grid_cells','the_n99_cont_cells', ...
    'the_cont_energy_in_cand','the_grid_energy_in_cand', ...
    'the_norm_ratio_cont_over_grid','the_energy_ratio_cont_over_grid', ...
    'the_dd_fidelity_dB','the_nnz_grid','the_nnz_cont_cand', ...
    'the_floor_dd_delay_only_dB','the_floor_coef_both_dB','the_floor_split_dd_dB', ...
    'the_filter_only_dB','the_nnz_split_cand'};
fprintf('\n  case      np  max|ed| max|en| nOccG n99G n99C | floorDD floorCO floorSP | filterOnly(dB)\n');
for ic = 1:numel(R.rows)
    r = R.rows{ic};
    fprintf('  %-9s %3d  %7.4f %7.4f %5d %4d %4d | %7.2f %7.2f %7.2f | %7.2f\n', ...
        r{1},r{4},r{5},r{7},r{9},r{10},r{11},r{19},r{20},r{21},r{22});
end
fprintf('\n  top-level fields: %s\n',strjoin(R.top_fields,', '));
fprintf('  path fields     : %s\n',strjoin(R.path_fields,', '));
fprintf('  example path 1  : %g + %gj Hz | delay %g s | gain %g + %gj\n', ...
    R.example_paths.doppler_hz, imag(R.example_paths.doppler_hz), ...
    R.example_paths.delay_s, real(R.example_paths.gain), imag(R.example_paths.gain));
% ---- THE EVIDENCE TABLE (THE CONTINUOUS TRUTH's FIELDS AND OFFSETS) --
this_dir = fileparts(mfilename('fullpath'));
evdir = fullfile(fileparts(this_dir),'evidence');
if exist(evdir,'dir')~=7, mkdir(evdir); end
rows = {};
for ic = 1:numel(R.rows)
    rows{end+1} = R.rows{ic}; %#ok<AGROW>
end
nt6_write_table(fullfile(evdir,'probe_truth.csv'), R.headers, rows);
fprintf('  PROBE: evidence/probe_truth.csv (%d rows)\n',numel(rows));
end
% ------------------------------------------------------------------------
function k = og_dirichlet_norm(u, N)
%OG_DIRICHLET_NORM -- THE NORMALISED DIRICHLET KERNEL D_N(u)/N, WITH
%**EXACT ZEROS** AT THE NON-ZERO INTEGER OFFSETS.
%
% THE NAIVE FORM (SUM OF ROOTS OF UNITY) IS NOT EXACTLY ZERO AT AN INTEGER
% OFFSET, AND THE CLOSED FORM (sin(pi*u)/sin(pi*u/N)) IS NOT EITHER. THE
% FRACTIONAL PART e = u - round(u) IS EXACT IN FLOATING POINT, AND
% sin(pi*(m+e)) = (-1)^m * sin(pi*e) IS **EXACTLY** ZERO WHEN e == 0.
% THAT IS WHAT MAKES THE ON-GROUND GATE (BITWISE) POSSIBLE.
m = round(u);
e = u - m;
sgn = ones(size(m));
sgn(mod(m,2)==1) = -1;
num = sgn .* sin(pi*e);
den = sin(pi*u/N);
den(den==0) = 1;
k = exp(-1j*pi*(N-1)*u/N) .* (num ./ den);
z = (mod(m,N)==0) & (e==0);
k(z) = N;          % THE LIMIT D_N(0) = N
k = k/N;           % THE NORMALISED KERNEL D_N(0)/N = 1
end
