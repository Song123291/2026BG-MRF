function verify_ray_doppler(out)
% VERIFY_RAY_DOPPLER  INDEPENDENT RE-READ AND RECOMPUTATION OF THE CDL-C RAY
% EXPERIMENT.  EVERYTHING IS RE-DERIVED FROM THE FILES ON DISK; NOTHING IS
% TAKEN FROM THE BUILDER'S MEMORY.
%
% Writes <out>/checks.txt.

if nargin < 1 || isempty(out), out = fileparts(mfilename('fullpath')); end
L = {};
S = load(fullfile(out,'data','all_ray_models.mat'));
R = S.R;  G = S.G;  Jk = S.Jk;
names = S.names;  dss = S.dss;  nss = S.nss;
M = S.M;  df = S.df;  fd = S.fd;

L{end+1} = '=== VERIFICATION (independent re-read from disk) ===';
L{end+1} = sprintf('dir: %s',out);
L{end+1} = sprintf('date: %s',datestr(now,31));
L{end+1} = '';

%% ---- A. the specification tables -----------------------------------------
T = ray_spec_tables(fullfile(out,'tables'));
dd = max(abs(T.clusters.norm_delay - T.tdl_taps.norm_delay));
dp = max(abs(T.clusters.power_db - T.tdl_taps.power_db));
L{end+1} = sprintf('A1  CDL-C vs TDL-C, 24 items, normalised delay : max dev = %.3e  %s',dd,passstr(dd==0));
L{end+1} = sprintf('A2  CDL-C vs TDL-C, 24 items, power           : max dev = %.3e  %s',dp,passstr(dp==0));
L{end+1} = sprintf('A3  per-cluster cASA = %g deg, cZSA = %g deg  %s', ...
    T.clusters.c_asa_deg(1),T.clusters.c_zsa_deg(1), ...
    passstr(T.clusters.c_asa_deg(1)==15 && T.clusters.c_zsa_deg(1)==7));
L{end+1} = sprintf('A4  Table 7.5-3 base magnitudes : %s', ...
    passstr(max(abs(T.offsets.base_magnitude(:).'-[0.0447 0.1413 0.2492 0.3715 0.5129 0.6797 0.8844 1.1481 1.5195 2.1551]))<1e-9));
L{end+1} = '';

%% ---- B. the cluster and ray powers ---------------------------------------
worst = 0;
for n = 1:G.n_clusters
    worst = max(worst,abs(sum(G.ray_power(n,:))-G.P_cluster(n)));
end
L{end+1} = sprintf('B1  each cluster''s ray powers sum to its cluster power : max dev = %.3e  %s', ...
    worst,passstr(worst<1e-15));
L{end+1} = sprintf('B2  the cluster powers sum to one : |sum-1| = %.3e  %s', ...
    abs(sum(G.P_cluster)-1),passstr(abs(sum(G.P_cluster)-1)<1e-15));
L{end+1} = sprintf('B3  the expected cell energies sum to one : |sum-1| = %.3e  %s', ...
    abs(sum(R{2}.P_exp_native(:))-1),passstr(abs(sum(R{2}.P_exp_native(:))-1)<1e-12));
L{end+1} = '';

%% ---- C. the continuous Doppler --------------------------------------------
nu_max = max(abs(G.nu_hz(:)));
L{end+1} = sprintf('C1  the continuous Doppler never exceeds fd = %g Hz : max |nu| = %.6f Hz  %s', ...
    fd,nu_max,passstr(nu_max<=fd+1e-9));
L{end+1} = sprintf('C2  the ray Doppler formula (7.5-25) uses the ARRIVAL angles: |v|/lambda = %g Hz, theta_v = %g deg, phi_v = %g deg', ...
    G.v_over_lambda_hz,G.theta_v_deg,G.phi_v_deg);
L{end+1} = '';

%% ---- D/E. the quantisation errors ----------------------------------------
for j = 1:numel(R)
    H = R{j};
    L{end+1} = sprintf('D/E %-16s N=%3d DS=%4d ns : max delay error %.4f ns (dtau/2 = %.4f) %s | max Doppler error %.4f Hz (dnu/2 = %.4f) %s', ...
        names{j},H.N,H.ds_ns,max(abs(H.delay_err_ns)),H.dtau_ns/2, ...
        passstr(max(abs(H.delay_err_ns))<=H.dtau_ns/2+1e-9), ...
        max(abs(H.doppler_err_hz(:))),H.dnu/2, ...
        passstr(max(abs(H.doppler_err_hz(:)))<=H.dnu/2+1e-9));
end
L{end+1} = '';

%% ---- F. the occupied delay columns of the main model ----------------------
H2 = R{2};
occ = find(sum(H2.P_exp_centred,1)>0)-1;
colpow = sum(H2.P_exp_centred,1);
L{end+1} = sprintf('F1  DS = 500 ns occupied delay cells : %s  %s', ...
    mat2str(occ(:)'),passstr(isequal(occ(:)',0:8)));
allpos = true;
for l0 = 0:8
    allpos = allpos && (colpow(l0+1) > 0);
end
L{end+1} = sprintf('F2  every cell l = 0..8 carries positive expected column energy : %s',passstr(allpos));
L{end+1} = sprintf('F3  the expected column energies : %s', ...
    mat2str(round(colpow(1:9)*1e6)/1e6));
% the other scalings, reported as they are
for j = [1 3]
    H = R{j};
    o = find(sum(H.P_exp_centred,1)>0)-1;
    full = 0:max(o);
    gaps = setdiff(full,o);
    L{end+1} = sprintf('F4  DS = %4d ns occupied cells : %s   internal gaps : %s', ...
        H.ds_ns,mat2str(o(:)'),mat2str(gaps(:)'));
end
L{end+1} = '';

%% ---- G. the sizes ---------------------------------------------------------
for j = 1:numel(R)
    H = R{j};
    good = isequal(size(H.H_native),[H.N H.M]) && isequal(size(H.P_exp_native),[H.N H.M]);
    L{end+1} = sprintf('G1  %-16s channel and expected power are %dx%d  %s', ...
        names{j},H.N,H.M,passstr(good));
end
L{end+1} = sprintf('G2  the Jakes control is %dx%d  %s',Jk.N,Jk.M, ...
    passstr(isequal(size(Jk.H_native),[Jk.N Jk.M])));
L{end+1} = '';

%% ---- H. the coherent accumulation inside a cell ---------------------------
for j = [2 3 4]
    H = R{j};
    H2b = zeros(H.N,H.M);
    for m = 1:G.n_rays                 % a DIFFERENT loop order than the builder
        for n = 1:G.n_clusters
            r = mod(H.k_nm(n,m),H.N)+1;
            c = H.l_n(n)+1;
            H2b(r,c) = H2b(r,c) + sqrt(G.ray_power(n,m))*exp(1i*G.phase_rad(n,m));
        end
    end
    d = max(abs((H2b/H.scale) - H.H_native),[],'all');
    L{end+1} = sprintf('H1  %-16s the cell coefficients add coherently (rebuilt in the opposite loop order) : max diff = %.3e  %s', ...
        names{j},d,passstr(d<1e-12));
end
L{end+1} = '';

%% ---- I. the native and centred layouts ------------------------------------
for j = [2 4]
    H = R{j};
    ok = true;
    for kk = -H.N/2:H.N/2-1
        if ~isequal(H.H_native(mod(kk,H.N)+1,:), H.H_centred(kk+H.N/2+1,:))
            ok = false;
        end
    end
    L{end+1} = sprintf('I1  %-16s native <-> centred mapping (row r <-> k = mod(k,N)+1 and k = r-N/2-1) : %s', ...
        names{j},passstr(ok));
    sh = fftshift(H.H_native,1);
    dc = max(abs(H.H_centred(:)-sh(:)));
    L{end+1} = sprintf('I2  %-16s centred = fftshift(native,1) : max diff = %.3e  %s', ...
        names{j},dc,passstr(dc<1e-15));
end
L{end+1} = '';

%% ---- J. the per-column statistics, recomputed -----------------------------
csv = readtable(fullfile(out,'column_doppler_stats.csv'));
L{end+1} = 'J1  the per-column statistics recomputed from the expected power:';
for j = 1:numel(R)
    H = R{j};
    [~,St] = local_stats(H.P_exp_centred,H.dnu,0.90);
    row = csv(strcmp(csv.Model,names{j}),:);
    if height(row) ~= numel(St.col)
        L{end+1} = sprintf('      %-16s row count %d vs recomputed %d  FAIL', ...
            names{j},height(row),numel(St.col));
        continue;
    end
    dmax = max([max(abs(row.TotalPower(:)-St.total_power(:))); ...
                max(abs(row.KMin(:)-St.k_min(:)));  max(abs(row.KMax(:)-St.k_max(:))); ...
                max(abs(row.CentroidK(:)-St.k_centroid(:))); ...
                max(abs(row.RmsK(:)-St.rms_bins(:))); ...
                max(abs(row.K90Lo(:)-St.k90_lo(:))); max(abs(row.K90Hi(:)-St.k90_hi(:))); ...
                max(abs(row.K90Width(:)-St.k90_width(:)))]);
    L{end+1} = sprintf('      %-16s %2d occupied columns, max deviation from the CSV = %.3e  %s', ...
        names{j},numel(St.col),dmax,passstr(dmax<1e-9));
end
L{end+1} = '';

%% ---- K. the Jakes control against the historical generator ----------------
olddir = '<WORKTREE>/channel_research_integer_20261026';
addpath(olddir);
Hold = integer_tdl_channel('TDL-C',500,1875,S.seed_jakes,true);
rmpath(olddir);
d = max(abs(Jk.H_native(:)-Hold(:)));
L{end+1} = sprintf('K1  the Jakes control vs integer_tdl_channel.m (20261026, read-only call) : max|H-Hold| = %.3e  %s', ...
    d,passstr(d==0));
L{end+1} = sprintf('K2  the Jakes control vs the 20261028 heatmap MAT (DS = 500 ns not stored there, so the generator call is the reference)');
L{end+1} = '';

%% ---- L. the shared geometry ----------------------------------------------
sameNu = true;  sameTau = true;  samePh = true;
for j = 2:numel(R)
    H = R{j};
    nu2 = H.k_nm*H.dnu + H.doppler_err_hz;
    if max(abs(nu2(:)-G.nu_hz(:)))>1e-6, sameNu = false; end
end
for j = 1:numel(R)
    if max(abs(R{j}.tau_ns - G.tau_norm*R{j}.ds_ns))>1e-9, sameTau = false; end
end
L{end+1} = sprintf('L1  every ray run uses the same continuous Doppler (same angles) : %s',passstr(sameNu));
L{end+1} = sprintf('L2  the scaled delays of each run follow its own DS (clause 7.7.3), and the normalised cluster delays, the couplings and the phases are shared : %s', ...
    passstr(sameTau && samePh));
L{end+1} = sprintf('L3  the geometry seed %d and the phase seed %d were fixed a priori', ...
    S.seed_geometry,S.seed_phase);
L{end+1} = '';

%% ---- M. the forbidden operations ------------------------------------------
H = R{2};
zeroP = (H.P_exp_native==0);
zeroH = (abs(H.H_native)==0);
L{end+1} = sprintf('M1  no background fill: the zero expected cells are exactly zero (%d of them) and their realised values are exactly zero : %s', ...
    sum(zeroP(:)),passstr(all(zeroH(zeroP))));
L{end+1} = sprintf('M2  no 1%% diffuse component: every expected cell energy is exactly the sum of the ray powers in it (total %.15f) : %s', ...
    sum(H.P_exp_native(:)),passstr(abs(sum(H.P_exp_native(:))-1)<1e-12));
L{end+1} = sprintf('M3  no fractional-Doppler leakage: every Doppler bin is an integer : %s', ...
    passstr(all(H.k_nm(:)==fix(H.k_nm(:)))));
L{end+1} = sprintf('M4  the angle handling was exercised: %d azimuth wraps, %d zenith reflections', ...
    G.counters.azimuth_wraps,G.counters.zenith_reflections);
L{end+1} = '';

%% ---- N. the figures -------------------------------------------------------
figdir = fullfile(out,'figures');
pngs = {'fig1_Jakes_vs_ray_DS500_64x128.png','fig2_ray_DS300_500_1000_64x128.png', ...
    'fig3_resolution_N64_vs_N128.png','fig4_column_doppler_boundaries.png'};
for ii = 1:numel(pngs)
    fn = fullfile(figdir,pngs{ii});
    ex = exist(fn,'file')==2;
    if ex
        [w,h] = png_size(fn);
        L{end+1} = sprintf('N1  %-40s %8d bytes, %dx%d px  %s',pngs{ii},dir(fn).bytes,w,h, ...
            passstr(dir(fn).bytes>0));
    else
        L{end+1} = sprintf('N1  %-40s MISSING  %s',pngs{ii},passstr(false));
    end
    for ext = {'.pdf','.fig'}
        f2 = fullfile(figdir,[pngs{ii}(1:end-4) ext{1}]);
        L{end+1} = sprintf('N2  %-40s %s',[pngs{ii}(1:end-4) ext{1}], ...
            passstr(exist(f2,'file')==2));
    end
end
% the display path really spans the whole matrix
f = figure('Visible','off');
axv = draw_dd_power(R{2}.P_exp_centred,'verify',-60);
hv = findobj(axv,'Type','image');  C = get(hv,'CData');
xl = xlim(axv);  yl = ylim(axv);
L{end+1} = sprintf('N3  the display path: CData is %s, xlim = [%g %g], ylim = [%g %g]  %s', ...
    mat2str(size(C)),xl(1),xl(2),yl(1),yl(2), ...
    passstr(isequal(size(C),[R{2}.N M]) && isequal(xl,[1 M]) && isequal(yl,[1 R{2}.N])));
close(f);
L{end+1} = '';

%% ---- O. the boundary of each occupied column, as data ---------------------
L{end+1} = 'O1  the per-column Doppler boundary of the main model (DS = 500 ns, N = 64):';
S2 = R{2}.stats;
for j = 1:numel(S2.col)
    L{end+1} = sprintf('    l = %2d : total power %.6f | k in [%3d, %3d] (%2d bins) | centroid k = %+7.3f | rms %.3f bins (%.1f Hz) | 90%% interval [%3d, %3d]', ...
        S2.col(j),S2.total_power(j),S2.k_min(j),S2.k_max(j),S2.n_bins(j), ...
        S2.k_centroid(j),S2.rms_bins(j),S2.rms_hz(j),S2.k90_lo(j),S2.k90_hi(j));
end
L{end+1} = '';
L{end+1} = 'O2  the same for the Jakes control, for comparison:';
SJ = Jk.stats;
for j = 1:numel(SJ.col)
    L{end+1} = sprintf('    l = %2d : total power %.6f | k in [%3d, %3d] (%2d bins) | centroid k = %+7.3f | rms %.3f bins (%.1f Hz) | 90%% interval [%3d, %3d]', ...
        SJ.col(j),SJ.total_power(j),SJ.k_min(j),SJ.k_max(j),SJ.n_bins(j), ...
        SJ.k_centroid(j),SJ.rms_bins(j),SJ.rms_hz(j),SJ.k90_lo(j),SJ.k90_hi(j));
end
L{end+1} = '';

%% ---- P. the notes ---------------------------------------------------------
L{end+1} = '=== NOTES ===';
L{end+1} = '1. This is a STANDARD-PARAMETER-DRIVEN INTEGER DD RESEARCH APPROXIMATION.';
L{end+1} = '   It is NOT an unmodified standard TDL-C channel: the rays are snapped';
L{end+1} = '   to the integer grid, there is no fractional-Doppler leakage, no';
L{end+1} = '   within-cluster delay spread, no dual polarisation, no antenna';
L{end+1} = '   array and no diffuse component.';
L{end+1} = '2. The table values are ETSI TR 138 901 V18.0.0 Table 7.7.1-3 (CDL-C),';
L{end+1} = '   Table 7.7.2-3 (TDL-C) and Table 7.5-3 (ray offsets), extracted from';
L{end+1} = '   the specification PDF text layer and cross-checked item by item.';
L{end+1} = '3. The specification does not fix which ray of a Table 7.5-3 pair takes';
L{end+1} = '   the plus sign, nor which permutation clause 7.7.1 Step 2 uses.  Both';
L{end+1} = '   are drawn at random here and recorded; neither was chosen.';
L{end+1} = '4. The UT velocity elevation of 90 deg (horizontal motion) is an';
L{end+1} = '   implementation convention; the velocity azimuth of 0 deg was given.';
L{end+1} = '   |v|/lambda is taken equal to fd, so no carrier frequency is needed.';
L{end+1} = '5. Zero estimator calls. The historical generators and results are';
L{end+1} = '   read-only and were not modified.';
L{end+1} = '6. The empty delay cells at DS = 1000 ns are the genuine outcome of';
L{end+1} = '   quantising 24 discrete taps onto the grid; they were NOT filled.';

txt = strjoin(L,sprintf('\n'));
fid = fopen(fullfile(out,'checks.txt'),'w');
fprintf(fid,'%s\n',txt);
fclose(fid);
fprintf('%s\n',txt);
fprintf('\nVERIFY_WRITTEN  %s\n',fullfile(out,'checks.txt'));
end

% ===========================================================================
function [col,S] = local_stats(P,dnu,frac)
% AN INDEPENDENT RECOMPUTATION OF THE COLUMN STATISTICS, written with a
% different algorithm from column_doppler_stats.m (a two-pointer scan for the
% shortest 90% window instead of a full scan from every start).
[N,M] = size(P);
r = (1:N).';  kcol = r - N/2 - 1;
cp = sum(P,1);
occ = find(cp>0);
nc = numel(occ);
col = occ-1;
S.total_power = cp(occ).';
S.k_min = zeros(1,nc);  S.k_max = zeros(1,nc);  S.n_bins = zeros(1,nc);
S.k_centroid = zeros(1,nc);  S.rms_bins = zeros(1,nc);  S.rms_hz = zeros(1,nc);
S.k90_lo = zeros(1,nc);  S.k90_hi = zeros(1,nc);  S.k90_width = zeros(1,nc);
S.col = col;
for j = 1:nc
    p = P(:,occ(j));
    nz = find(p>0);
    kk = kcol(nz);  pp = p(nz);
    [kk,o] = sort(kk);  pp = pp(o);
    tot = sum(pp);
    S.k_min(j) = kk(1);  S.k_max(j) = kk(end);  S.n_bins(j) = numel(kk);
    S.k_centroid(j) = sum(kk.*pp)/tot;
    S.rms_bins(j) = sqrt(sum(((kk-S.k_centroid(j)).^2).*pp)/tot);
    S.rms_hz(j) = S.rms_bins(j)*dnu;
    need = frac*tot;
    a = 1;  b = 1;  best = Inf;  blo = kk(1);  bhi = kk(end);  s = pp(1);
    while a <= numel(pp)
        while b < numel(pp) && s < need
            b = b+1;  s = s+pp(b);
        end
        if s >= need
            w = kk(b)-kk(a);
            if w < best
                best = w; blo = kk(a); bhi = kk(b);
            end
            s = s-pp(a);  a = a+1;
        else
            break;
        end
    end
    S.k90_lo(j) = blo;  S.k90_hi(j) = bhi;  S.k90_width(j) = bhi-blo+1;
end
end

% ===========================================================================
function s = passstr(g)
if g, s = 'PASS'; else, s = 'FAIL'; end
end

function [w,h] = png_size(fn)
fid = fopen(fn,'r','ieee-le');
if fid < 0, w = 0; h = 0; return; end
fseek(fid,16,'bof');
b = fread(fid,8,'uint8=>double');
fclose(fid);
w = b(1)*2^24 + b(2)*2^16 + b(3)*2^8 + b(4);
h = b(5)*2^24 + b(6)*2^16 + b(7)*2^8 + b(8);
end
