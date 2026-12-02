function R = og_probe2(case_ids)
%OG_PROBE2 -- THE FLOOR PROBE OF EXP-20261122-NTN-OFFGRID.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% OG_PROBE ANSWERED "WHAT IS THE CONTINUOUS TRUTH AND HOW OFF-GRID IS
% IT". THIS PROBE ANSWERS THE **FLOOR** QUESTION, WHICH DECIDES THE WHOLE
% DESIGN: FOR EVERY CANDIDATE CONTINUOUS REPRESENTATION OF THE TRUTH ON
% THE CANDIDATE GRID, HOW FAR IS THE **ROUNDED** PATH GRID FROM IT, AND
% HOW MUCH OF THE REPRESENTED TRUTH LIES **OUTSIDE** THE CANDIDATE SET
% (THE IRRECOVERABLE PART)?
%
% THE THREE REPRESENTATIONS:
%   R1 'rounded'   THE PROGRAM's OWN (round()): THE CONTROL.
%   R2 'dirichlet' THE MATCHED-FILTER PROJECTION: THE UNIQUE GRID MAP
%                  WHOSE DD RESPONSE IS EXACTLY THE CONTINUOUS TRUTH's
%                  DD RESPONSE. (ITS TAILS SPREAD OVER THE WHOLE DELAY
%                  AXIS, SO THE OUTSIDE-CANDIDATE ENERGY IS THE KEY
%                  NUMBER.)
%   R3 'split'     THE ENERGY-PRESERVING FRACTIONAL-BIN SPLIT (THE
%                  EXP-20261122-NTN-CFORESID ROUND's 'split' MODEL).
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
if nargin < 1 || isempty(case_ids)
    case_ids = {'MAIN01','MAIN02','MAIN07','SPEED01_500','DS01_10'};
end
this_dir = fileparts(mfilename('fullpath'));
round_dir = fileparts(this_dir);
research = fileparts(fileparts(round_dir));
project = fileparts(research);
hit = '';
subs = dir(project);
for i = 1:numel(subs)
    if ~subs(i).isdir, continue; end
    p = fullfile(project,subs(i).name,'experiments', ...
        'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112');
    if exist(p,'dir')==7, hit = p; end
end
assert(~isempty(hit),'OG:PROBE2','the NTN scenario root was not found');
addpath(fullfile(research,'runs','EXP-20261120-NTN-SIX-ARM','src'),'-begin');
cases_dir = fullfile(hit,'data','cases');

N = 128; M = 1024; df_Hz = 15000;
ts = 1/(M*df_Hz);
dnu_Hz = df_Hz/N;
k_min = -8; k_max = 8; l_min = 0; l_max = 19;
[l_arr, k_arr] = ndgrid(l_min:l_max, k_min:k_max);
cand_k = k_arr(:); cand_l = l_arr(:);
hidx = sub2ind([N M], mod(cand_k,N)+1, cand_l+1);
in_mask = false(N,M); in_mask(hidx) = true;

R = struct(); R.rows = {};
for ic = 1:numel(case_ids)
    cid = case_ids{ic};
    D = load(fullfile(cases_dir,[cid '.mat']));
    P = D.paths; np = numel(P);
    delay_s = zeros(np,1); doppler_hz = zeros(np,1); gain = zeros(np,1);
    for p = 1:np
        delay_s(p) = P(p).delay_s; doppler_hz(p) = P(p).doppler_hz; gain(p) = P(p).gain;
    end
    d_e = delay_s/ts; n_e = doppler_hz/dnu_Hz;
    d_b = round(d_e); n_b = round(n_e);
    Hpg = complex(zeros(N,M));
    for p = 1:np
        Hpg(mod(n_b(p),N)+1, d_b(p)+1) = Hpg(mod(n_b(p),N)+1, d_b(p)+1) + gain(p);
    end
    % ---- R2: THE FULL-GRID MATCHED-FILTER PROJECTION --------------------
    Hd = complex(zeros(N,M));
    n_grid = (0:N-1)'; d_grid = (0:M-1);
    for p = 1:np
        kn = og_dirichlet_norm(n_e(p) - n_grid, N);      % N x 1
        km = og_dirichlet_norm(d_e(p) - d_grid, M);      % 1 x M
        Hd = Hd + gain(p) * (kn * km);
    end
    % ---- R3: THE ENERGY-PRESERVING SPLIT -------------------------------
    Hs = complex(zeros(N,M));
    for p = 1:np
        fd = floor(d_e(p)); fr = d_e(p)-fd;
        fn = floor(n_e(p)); rn = n_e(p)-fn;
        Hs(mod(fn,N)+1, fd+1)   = Hs(mod(fn,N)+1, fd+1)   + gain(p)*sqrt(1-fr)*sqrt(1-rn);
        Hs(mod(fn+1,N)+1, fd+1) = Hs(mod(fn+1,N)+1, fd+1) + gain(p)*sqrt(rn)*sqrt(1-fr);
        Hs(mod(fn,N)+1, fd+2)   = Hs(mod(fn,N)+1, fd+2)   + gain(p)*sqrt(1-rn)*sqrt(fr);
        Hs(mod(fn+1,N)+1, fd+2) = Hs(mod(fn+1,N)+1, fd+2) + gain(p)*sqrt(rn)*sqrt(fr);
    end
    % ---- THE FLOORS AND THE COVERAGE -----------------------------------
    e_tot_g = sum(abs(Hpg(:)).^2);
    % R2: THE FLOOR OF THE CONTINUOUS CRITERION (THE BEST ANY GRID
    % ESTIMATE CAN DO), AND THE IRRECOVERABLE (OUTSIDE-CANDIDATE) PART.
    floor_d = norm(Hpg(:)-Hd(:))^2/norm(Hd(:))^2;
    out_d = sum(abs(Hd(~in_mask)).^2)/sum(abs(Hd(:)).^2);
    in_d  = sum(abs(Hd(in_mask)).^2)/sum(abs(Hd(:)).^2);
    % R3: THE SAME TWO NUMBERS.
    floor_s = norm(Hpg(:)-Hs(:))^2/norm(Hs(:))^2;
    out_s = sum(abs(Hs(~in_mask)).^2)/sum(abs(Hs(:)).^2);
    in_s  = sum(abs(Hs(in_mask)).^2)/sum(abs(Hs(:)).^2);
    % THE SPLIT's DENSITY (THE NUMBER OF CANDIDATE CELLS IT OCCUPIES).
    nsplit = nnz(Hs(hidx));
    ndir   = nnz(Hd(hidx));
    row = {cid, np, nnz(Hpg), nsplit, ndir, ...
        10*log10(max(floor_d,realmin)), in_d, out_d, ...
        10*log10(max(floor_s,realmin)), in_s, out_s, ...
        sum(abs(Hpg(:))~=0), e_tot_g};
    R.rows{end+1} = row;
end
R.headers = {'the_case_id','the_n_paths','the_n_occ_rounded','the_n_occ_split', ...
    'the_n_occ_dirichlet','the_floor_dirichlet_dB','the_dirichlet_in_cand', ...
    'the_dirichlet_out_cand','the_floor_split_dB','the_split_in_cand', ...
    'the_split_out_cand','the_nnz_rounded','the_energy_rounded'};
fprintf('\n  case       np nOccG nSplit nDir | floorDir(dB) outDir%% | floorSplit(dB) outSplit%%\n');
for ic = 1:numel(R.rows)
    r = R.rows{ic};
    fprintf('  %-9s %3d %5d %6d %5d | %11.2f %7.2f%% | %13.2f %9.2f%%\n', ...
        r{1},r{2},r{3},r{4},r{5},r{6},100*r{8},r{9},100*r{11});
end
% ---- THE EVIDENCE TABLE (THE CARD Sec.2.2's TABLE, MACHINE-READABLE) --
this_dir = fileparts(mfilename('fullpath'));
evdir = fullfile(fileparts(this_dir),'evidence');
if exist(evdir,'dir')~=7, mkdir(evdir); end
rows = {};
for ic = 1:numel(R.rows)
    r = R.rows{ic};
    rows{end+1} = {r{1}, r{2}, r{3}, r{4}, r{5}, r{6}, r{7}, r{8}, r{9}, r{10}, r{11}}; %#ok<AGROW>
end
nt6_write_table(fullfile(evdir,'probe_floor.csv'), ...
    {'the_case_id','the_n_paths','the_n_occ_rounded','the_n_occ_split', ...
     'the_n_occ_dirichlet','the_floor_dirichlet_dB','the_dirichlet_in_cand', ...
     'the_dirichlet_out_cand','the_floor_split_dB','the_split_in_cand', ...
     'the_split_out_cand'},rows);
fprintf('  PROBE2: evidence/probe_floor.csv (%d rows)\n',numel(rows));
end
% ------------------------------------------------------------------------
function k = og_dirichlet_norm(u, N)
m = round(u);
e = u - m;
sgn = ones(size(m));
sgn(mod(m,2)==1) = -1;
num = sgn .* sin(pi*e);
den = sin(pi*u/N);
den(den==0) = 1;
k = exp(-1j*pi*(N-1)*u/N) .* (num ./ den);
z = (mod(m,N)==0) & (e==0);
k(z) = N;
k = k/N;
end
