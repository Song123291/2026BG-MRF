function run_tapdoppler_integral()
% RUN_TAPDOPPLER_INTEGRAL  BUILD, VERIFY, SAVE AND PLOT THE TAP-SPECTRUM
% DELAY-DOPPLER CHANNEL AT THREE MAXIMUM DOPPLER RANGES.
%
% THE DELAY AXIS AND THE POWER DELAY PROFILE ARE THE ORIGINAL TDL-C ONES
% (Table 7.7.2-3, scaled by clause 7.7.3).  WHAT CHANGES IN THIS ROUND IS
% THE DOPPLER AXIS: every tap owns an angular power distribution, and its
% Doppler spectrum is the INTEGRAL of that distribution over the integer
% Doppler intervals.  No tap is a point sample on the grid, so no Doppler
% row is empty merely because a finite number of rays missed it, and the
% support of each tap is its own angular range rather than a shared
% rectangular mask.
%
% THE THREE RANGES fd = 1875, 3750 and 5625 Hz SHARE ONE ANGULAR GEOMETRY
% AND ONE COMPLEX GAUSSIAN FIELD, so the differences between them are
% parameter differences and not realisation differences.
%
% ZERO ESTIMATOR CALLS.  THE HISTORICAL GENERATORS AND RESULTS ARE READ-ONLY.
%
% Usage
%   addpath('<WORKTREE>/channel_tdlc_tapdoppler_integral_20261110');
%   run_tapdoppler_integral

out = fileparts(mfilename('fullpath'));
datdir = fullfile(out,'data');
figdir = fullfile(out,'figures');
tabdir = fullfile(out,'tables');
if ~exist(datdir,'dir'), mkdir(datdir); end
if ~exist(figdir,'dir'), mkdir(figdir); end

% ---------------------------------------------------------------- parameters
M = 128;  N = 64;  df = 15e3;  DS = 500;
fdlist = [1875 3750 5625];
dnu = df/N;   dtau = 1/(M*df);
% the seeds are fixed a priori and were NOT searched
seed_geometry = 20261120;
seed_channel  = 20261121;
n_theta = 201;

% ------------------------------------------------ the angular distributions
A = build_tap_angle_distributions(struct('tables_dir',tabdir, ...
    'seed_geometry',seed_geometry,'n_rays',20,'theta_v_deg',90,'phi_v_deg',0));

% ------------------------------- one shared complex Gaussian field ---------
st = RandStream('mt19937ar','Seed',seed_channel);
Z = randn(st,N,M) + 1i*randn(st,N,M);

% ------------------------------------------------------- the three ranges --
nf = numel(fdlist);
R = cell(nf,1);
for j = 1:nf
    R{j} = build_tap_dd_channel(A, struct('N',N,'M',M,'df_hz',df,'ds_ns',DS, ...
        'fd_hz',fdlist(j),'seed',seed_channel,'n_theta',n_theta,'Z',Z, ...
        'normalise_realisation',true));
end

% ------------------------------------------------------- inline checks -----
for j = 1:nf
    H = R{j};
    assert(isequal(size(H.H_native),[N M]),'RAY:CHK:SIZE','wrong channel size');
    assert(abs(sum(H.P_exp_native(:))-1)<1e-9,'RAY:CHK:PE','the expected power is not one');
    assert(abs(H.post_energy-1)<1e-12,'RAY:CHK:E','the realised energy is not one');
    assert(max(abs(H.spectrum_meta.closure-A.P_cluster))<1e-9,'RAY:CHK:CLOSURE', ...
        'a tap spectrum does not close to its cluster power');
end
% the delay axis must be the original one: l = 0..8 for DS = 500 ns
occ = find(sum(R{1}.P_exp_centred,1)>0)-1;
assert(isequal(occ(:)',0:8),'RAY:CHK:OCC', ...
    'the delay cells are %s, they must be 0..8',mat2str(occ));

% ------------------------------------------------------- the statistics ----
% EVERY STATISTIC IS COMPUTED ON THE SIGNED (CENTRED) LAYOUT, WHERE ROW r
% CARRIES THE SIGNED DOPPLER BIN k = r - N/2 - 1.
for j = 1:nf
    H = R{j};
    P = H.P_exp_centred;                       % N x M, signed rows
    rowpow = sum(P,2);                         % the power of every Doppler row
    used = find(rowpow > 0);
    H.row_power = rowpow;
    H.rows_used = used;
    H.k_axis = (-N/2:N/2-1).';                % the signed bin of every row
    H.n_rows = numel(used);
    H.k_min_global = H.k_axis(used(1));
    H.k_max_global = H.k_axis(used(end));
    if numel(used) > 1
        inner = used(1):used(end);
        H.empty_interior_rows = inner(rowpow(inner) <= 0);
        H.n_empty_interior = numel(H.empty_interior_rows);
    else
        H.empty_interior_rows = [];
        H.n_empty_interior = 0;
    end
    % the per-column boundaries
    H.col_has = false(1,M);
    H.col_lo = zeros(1,M);  H.col_hi = zeros(1,M);
    for l0 = 0:M-1
        kk = find(P(:,l0+1) > 0);
        if ~isempty(kk)
            H.col_has(l0+1) = true;
            H.col_lo(l0+1) = H.k_axis(kk(1));
            H.col_hi(l0+1) = H.k_axis(kk(end));
        end
    end
    H.col_power = sum(P,1);
    % the column power must be the ORIGINAL PDP, quantised the original way
    pl_ref = accumarray(R{j}.l_n+1, A.P_cluster, [M 1], @sum, 0);
    H.pl_ref = pl_ref;
    H.pdp_error = max(abs(H.col_power(:) - pl_ref(:)));   % both are columns
    % how many distinct (lower, upper) boundary pairs the occupied columns have
    pairs = [H.col_lo(H.col_has); H.col_hi(H.col_has)].';
    H.n_distinct_bounds = size(unique(pairs,'rows'),1);
    H.n_occupied_cols = sum(H.col_has);
    H.bounds_all_equal = (H.n_distinct_bounds == 1);
    R{j} = H;      % a struct is passed BY VALUE, so the statistics are written back
end

% --------------------------------------------------------------- the tables
rows = cell(0,9);
for j = 1:nf
    H = R{j};
    for l0 = 0:M-1
        if ~H.col_has(l0+1), continue; end
        rows(end+1,:) = {H.fd_hz, l0, H.col_power(l0+1), H.col_lo(l0+1), ...
            H.col_hi(l0+1), H.col_hi(l0+1)-H.col_lo(l0+1)+1, H.n_rows, ...
            H.n_empty_interior, H.n_distinct_bounds}; %#ok<AGROW>
    end
end
colTable = cell2table(rows,'VariableNames',{'fd_hz','DelayCell','ColumnPower', ...
    'KMin','KMax','KSpan','OccupiedRows','EmptyInteriorRows','DistinctBounds'});
writetable(colTable,fullfile(out,'column_boundaries.csv'));

% the per-tap spectra
tapRows = cell(0,11);
for j = 1:nf
    H = R{j};
    for n = 1:A.n_taps
        p = H.P_tap_signed(n,:);
        kk = find(p>0);
        tapRows(end+1,:) = {H.fd_hz, n, A.P_cluster(n), sum(p), H.k_axis(kk(1)), ...
            H.k_axis(kk(end)), numel(kk), A.phi_arc_width(n), A.theta_lo(n), ...
            A.theta_hi(n), sum(p)}; %#ok<AGROW>
    end
end
tapTable = cell2table(tapRows,'VariableNames',{'fd_hz','Tap','ClusterPower', ...
    'SpectrumSum','KMin','KMax','NBins','PhiArcWidth_deg','ThetaLo_deg', ...
    'ThetaHi_deg','TapTotalPower'});
writetable(tapTable,fullfile(out,'tap_spectra.csv'));

% ------------------------------------------------------------------ the data
for j = 1:nf
    Hm = R{j};
    save(fullfile(datdir,sprintf('TAPDOP_FD%d.mat',fdlist(j))),'Hm','A','Z','-v7');
end
save(fullfile(datdir,'all_tapdoppler.mat'),'R','A','Z','fdlist','-v7');

% ------------------------------------------------------------------ figures
tapdoppler_figures(out,figdir,R,A,fdlist,N,M,df,DS);

% ---------------------------------------------------------- the verification
verify_tapdoppler_integral(out);

fprintf('\nTAPDOP_RUN_OK  dir=%s\n',out);
for j = 1:nf
    H = R{j};
    fprintf(['  fd=%5g Hz : %2d Doppler rows (k = %d..%d), empty interior rows %d, ' ...
        'distinct column boundary pairs %d, max PDP error %.3e, energy %.12f\n'], ...
        H.fd_hz,H.n_rows,H.k_min_global,H.k_max_global,H.n_empty_interior, ...
        H.n_distinct_bounds,H.pdp_error,H.post_energy);
end
fprintf('  figures: %s\n',fullfile(figdir,'fig1_expected_power_three_fd.png'));
close all;
end
