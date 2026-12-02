function R = og_diag_dirichlet(C, cases)
%OG_DIAG_DIRICHLET -- THE MATCHED-FILTER (DD-DOMAIN) DIAGNOSTIC.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% THE MATCHED-FILTER PROJECTION IS THE UNIQUE GRID MAP WHOSE DD RESPONSE
% IS EXACTLY THE CONTINUOUS TRUTH's DD RESPONSE (fft2(H) = Y_true). IT IS
% THE FULLY PRINCIPLED CONTINUOUS REPRESENTATION, BUT IT SPREADS THE
% TRUTH OVER **ALL** THE CANDIDATE CELLS (340) AND ITS TAILS LEAK
% OUTSIDE THE CANDIDATE SET, SO IT IS **NOT** USED TO GENERATE THE
% OBSERVATION (THE CARD Sec.2.2).
%
% IT IS STILL THE BEST **NUMBER** FOR ONE QUESTION: HOW FAR IS THE
% INTEGER-GRID PROXY FROM THE PHYSICAL CHANNEL IN THE DD-RESPONSE
% SENSE? THAT IS THE FLOOR OF THE FULLY PRINCIPLED CONTINUOUS CRITERION.
%
% THE OUTPUT (results/floor_dirichlet.csv) IS THE PER-CASE TABLE.
%
% NO NON-ASCII LITERAL APPEARS IN THIS SOURCE.
if nargin < 2 || isempty(cases)
    cases = nt6_case_list(C);
end
N = C.ntn.N; M = C.ntn.M;
ts = 1/(M*C.ntn.df_Hz); dnu = C.ntn.dnu_Hz;
k_min = C.ntn.k_min; k_max = C.ntn.k_max; l_min = C.ntn.l_min; l_max = C.ntn.l_max;
[l_arr, k_arr] = ndgrid(l_min:l_max, k_min:k_max);
cand_k = k_arr(:); cand_l = l_arr(:);
hidx = sub2ind([N M], mod(cand_k,N)+1, cand_l+1);
in_mask = false(N,M); in_mask(hidx) = true;
n_grid = (0:N-1)'; d_grid = (0:M-1);
rows = {};
for ic = 1:numel(cases)
    cid = cases{ic};
    fn = fullfile(C.ntn_cases,[cid '.mat']);
    assert(exist(fn,'file')==2,'OG:DIAG','the case %s is missing',cid);
    D = load(fn);
    P = D.paths; np = numel(P);
    de = zeros(np,1); ne = zeros(np,1); g = zeros(np,1);
    for p = 1:np
        de(p) = P(p).delay_s/ts; ne(p) = P(p).doppler_hz/dnu; g(p) = P(p).gain;
    end
    % THE ROUNDED PATH MAP (THE PROGRAM's OWN TARGET)
    Hpg = complex(zeros(N,M));
    for p = 1:np
        Hpg(mod(round(ne(p)),N)+1, round(de(p))+1) = ...
            Hpg(mod(round(ne(p)),N)+1, round(de(p))+1) + g(p);
    end
    % THE MATCHED-FILTER PROJECTION
    Hd = complex(zeros(N,M));
    for p = 1:np
        kn = og_dirichlet_norm(ne(p) - n_grid, N);
        km = og_dirichlet_norm(de(p) - d_grid, M);
        Hd = Hd + g(p)*(kn*km);
    end
    fl = norm(Hpg(:)-Hd(:))^2/norm(Hd(:))^2;
    out = sum(abs(Hd(~in_mask)).^2)/max(sum(abs(Hd(:)).^2),realmin);
    rows{end+1} = {cid, np, nnz(Hpg), nnz(Hd(hidx)), ...
        10*log10(max(fl,realmin)), out, ...
        sum(abs(Hd(~in_mask)).^2), sum(abs(Hd(:)).^2), ...
        max(abs(de-round(de))), max(abs(ne-round(ne)))}; %#ok<AGROW>
    fprintf('  DIRICHLET %-12s the floor is %7.3f dB, the outside share is %6.3f %%\n', ...
        cid,10*log10(max(fl,realmin)),100*out);
end
nt6_write_table(fullfile(C.res_dir,'floor_dirichlet.csv'), ...
    {'the_case_id','the_n_paths','the_n_occ_rounded','the_n_occ_dirichlet', ...
     'the_dirichlet_floor_dB','the_dirichlet_outside_frac', ...
     'the_dirichlet_outside_energy','the_dirichlet_total_energy', ...
     'the_max_abs_frac_delay','the_max_abs_frac_doppler'},rows);
R = struct();
R.n_rows = numel(rows);
R.rows = rows;
fprintf('  DIRICHLET: %d cases\n',numel(rows));
end
% ------------------------------------------------------------------------
function k = og_dirichlet_norm(u, N)
% THE NORMALISED DIRICHLET KERNEL D_N(u)/N (SEE THE CARD Sec.2.2).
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
