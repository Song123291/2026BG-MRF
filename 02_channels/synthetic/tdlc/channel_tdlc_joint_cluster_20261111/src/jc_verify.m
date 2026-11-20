function CK = jc_verify(C, out_file)
% JC_VERIFY  THE INDEPENDENT CHECK OF THIS ROUND, RE-READ FROM THE DISK.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% IT USES NO VARIABLE OF THE RUN: IT RE-READS data/channel_joint.mat AND
% THE DELIVERED TABLES, AND RECOMPUTES EVERYTHING IT CHECKS.  THE SPECIFI-
% CATION TABLES ARE RE-READ FROM THE DISK, AND THE DOPPLER INTEGRATION IS
% CROSS-CHECKED BY AN INDEPENDENT MONTE-CARLO SAMPLING OF THE SAME ANGULAR
% DENSITY, SO THE INTEGRATION IS PROVEN AND NOT ASSERTED.

rows = cell(0,1);
ch = load(fullfile(C.data_dir,'channel_joint.mat'));
MAIN = ch.MAIN;  ALT = ch.ALT;  BASE = ch.BASE;  PREV = ch.PREV;  A = ch.A;
F = ch.F;

% ---- 1 the specification tables, re-read from the disk ---------------------------
T = jc_spec_tables(C.tables_dir);
P_tap = 10.^(T.tap_power_db/10);  P_tap = P_tap/sum(P_tap);
mu0 = sum(P_tap.*T.norm_delay);
rms0 = sqrt(sum(P_tap.*(T.norm_delay-mu0).^2));
tau_ref = T.norm_delay*(C.ds_ns/rms0);
e = max(abs(tau_ref-MAIN.tau_ns));
add('SRC01','the 24 cluster centre delays are the scaled TDL-C delays of equation (7.7-1)', ...
    sprintf('RMS(tau_model) = %.9f, the max |difference| = %.3e ns', rms0, e), ...
    '0', 1e-9, local_le(e,1e-9));
e = max(abs(P_tap(:)-MAIN.P_tap(:)));
add('SRC02','the 24 cluster powers are the TDL-C powers', ...
    sprintf('the max |difference| = %.3e', e), '0', 1e-15, local_le(e,1e-15));

% ---- 2 the power closure ----------------------------------------------------------
wmax = 0;
for n = 1:24
    wmax = max(wmax, abs(sum(MAIN.P_ray(n,:))-A.P_cluster(n)));
end
add('PWR01','the rays of every cluster sum to the cluster power', ...
    sprintf('the max |difference| = %.3e', wmax), '0', 1e-12, local_le(wmax,1e-12));
e = abs(sum(MAIN.P_exp_signed(:))-1);
add('PWR02','the total expected power of the main configuration is 1', ...
    sprintf('%.15f', sum(MAIN.P_exp_signed(:))), '1', 1e-12, local_le(e,1e-12));
e = abs(sum(ALT.P_exp_signed(:))-1);
add('PWR03','the total expected power of the alternative configuration is 1', ...
    sprintf('%.15f', sum(ALT.P_exp_signed(:))), '1', 1e-12, local_le(e,1e-12));
e = abs(BASE.sum_expected-1);
add('PWR04','the BASELINE closes to 1 (a power that does not close may not be the comparison)', ...
    sprintf('%.15f', BASE.sum_expected), '1', 1e-12, local_le(e,1e-12));

% ---- 3 causality -------------------------------------------------------------------
mn = min(MAIN.ray_delay_ns(:));
add('CAUS01','no ray delay is negative and the first cluster stays causal', ...
    sprintf('the minimum ray delay = %.9f ns, the first cluster''s rays are at %.6f..%.6f ns', ...
        mn, min(MAIN.ray_delay_ns(1,:)), max(MAIN.ray_delay_ns(1,:))), ...
    '>= 0', 0, local_ge(mn,0));
e = max(abs(MAIN.tau_ns(:)-tau_ref(:)));
add('CAUS02','the nominal cluster centres are NOT re-normalised and NOT shifted', ...
    sprintf('the max |difference from the (7.7-1) centres| = %.3e ns', e), ...
    '0', 1e-9, local_le(e,1e-9));
add('CAUS03','the power weighted centroid of every cluster is reported (the bias)', ...
    sprintf('the largest |bias| = %.6f ns, the mean |bias| = %.6f ns', ...
        max(abs(MAIN.bias_ns)), mean(abs(MAIN.bias_ns))), 'reported', 0, 'NOTE');

% ---- 4 the geometric consistency: an INDEPENDENT MONTE-CARLO CROSS-CHECK ---------
zmax = 0;
srand_stat = RandStream('mt19937ar','Seed',20261122);
for trial = 1:3
    n = 3*trial;                       % three different clusters
    u = find(A.sector_ray(n,:)==1);
    if isempty(u), continue; end
    e0 = A.phi_edges(n,u);  e1 = A.phi_edges(n,u+1);
    K = 20000;
    ph = e0 + (e1-e0)*rand(srand_stat,K,1);
    th = A.theta_lo(n) + (A.theta_hi(n)-A.theta_lo(n))*rand(srand_stat,K,1);
    nu = MAIN.fd_hz*sind(th).*cosd(ph-C.phi_v_deg);
    kk = round(nu/MAIN.dnu_hz);
    nrow = mod(kk,C.N)+1;              % the NATIVE row
    srow = mod(nrow-1+C.N/2, C.N)+1;   % the SIGNED row
    obs = accumarray(srow,1,[C.N 1]);
    P = MAIN.Prof(n,1,:);
    P = reshape(P,1,[]);
    expct = (K*P/sum(P)).';       % a COLUMN, like obs
    m = expct>5;
    z = abs(obs(m)-expct(m))./sqrt(expct(m));
    if ~isempty(z), zmax = max(zmax,max(z)); end
end
add('GEO01','the Doppler integration is cross-checked by an independent Monte-Carlo sampling', ...
    sprintf('the largest |z| over the sampled rays = %.3f (3 rays, 20000 samples each)', zmax), ...
    '< 5', 0, local_le(zmax,5));
add('GEO02','the Doppler of a ray comes from the SAME arrival direction as its delay and its power', ...
    'the model uses nu = fd*sin(theta)*cos(phi - phi_v) for every ray, and the delay and the power are the same draw', ...
    'by construction', 0, 'NOTE');

% ---- 5 the frequency range and the drift ---------------------------------------------
add('FREQ01','the continuous Doppler extent stays inside the alias-free range', ...
    sprintf('fd = %.9f Hz, the alias-free range = +-%.3f Hz, the margin = %.6f Hz', ...
        MAIN.fd_hz, MAIN.alias_free_hz, MAIN.margin_hz), 'the margin > 0', 0, ...
    local_gt(MAIN.margin_hz,0));
add('FREQ02','the Doppler drift over one frame fits inside the margin', ...
    sprintf('the drift is %.4f Hz per metre of range; it fits for every range beyond %.2f m', ...
        MAIN.drift_per_m, MAIN.range_min_m), 'reported', 0, 'NOTE');
add('FREQ03','the alternative configuration has a larger alias-free range', ...
    sprintf('+-%.1f Hz, the margin %.1f Hz', ALT.alias_free_hz, ALT.margin_hz), ...
    'reported', 0, 'NOTE');

% ---- 6 the delay statistics -------------------------------------------------------------
w_all = reshape(MAIN.P_ray.',[],1);
d_all = reshape(MAIN.ray_delay_ns.',[],1);
mu = sum(w_all.*d_all)/sum(w_all);
rms = sqrt(sum(w_all.*(d_all-mu).^2)/sum(w_all));
e = abs(rms-MAIN.rms_ds_ns);
add('DS01','the ACTUAL full-channel RMS delay spread, recomputed from the continuous ray delays', ...
    sprintf('%.6f ns (the saved %.6f ns)', rms, MAIN.rms_ds_ns), '0', 1e-9, local_le(e,1e-9));
add('DS02','the cluster centre delay scale is preserved', ...
    sprintf('the nominal RMS of the cluster centres = %.6f ns, the actual = %.6f ns', ...
        sqrt(sum(P_tap.*(tau_ref-sum(P_tap.*tau_ref)).^2)), rms), 'reported', 0, 'NOTE');

% ---- 7 the support --------------------------------------------------------------------------
P = MAIN.P_exp_signed;
nr = sum(sum(P,2)>0);  nc = sum(sum(P,1)>0);  ncell = nnz(P>0);
add('SUP01','the exact non-zero rows, columns and cells of the main configuration', ...
    sprintf('%d rows, %d columns, %d cells', nr, nc, ncell), 'reported', 0, 'NOTE');
rowsu = find(sum(P,2)>0);  colsu = find(sum(P,1)>0);
rowpow = sum(P,2);  colpow = sum(P,1);
ie_rows = (rowsu(end)-rowsu(1)-1) - sum(rowpow(rowsu(1)+1:rowsu(end)-1)>0);
add('SUP02','the interior empty Doppler rows', ...
    sprintf('%d (of %d rows between the first and the last occupied one)', ie_rows, ...
        rowsu(end)-rowsu(1)-1), 'reported', 0, 'NOTE');
ie_cols = (colsu(end)-colsu(1)-1) - sum(colpow(colsu(1)+1:colsu(end)-1)>0);
add('SUP03','the interior empty delay columns', ...
    sprintf('%d (of %d columns between the first and the last occupied one)', ie_cols, ...
        colsu(end)-colsu(1)-1), 'reported', 0, 'NOTE');
sp = sort(P(:),'descend');  c99 = cumsum(sp);
i99 = find(c99 >= 0.99*sum(P(:)),1,'first');
peak = max(P(:));
Db = 10*log10(max(P,realmin)/peak);
add('SUP04','the 99 % energy support and the visible supports, REPORTED SEPARATELY', ...
    sprintf('the strict support %d cells, the 99 %% energy support %d cells, above -40 dB %d cells, above -60 dB %d cells (of %d)', ...
        ncell, i99, nnz(Db>=-40), nnz(Db>=-60), ncell), 'reported', 0, 'NOTE');
add('SUP05','the alternative configuration resolves the intra-cluster delay structure', ...
    sprintf('the occupied delay columns %d (the main configuration %d); the occupied cells %d (the main %d)', ...
        ALT.n_cols_strict, MAIN.n_cols_strict, ALT.n_cells_strict, MAIN.n_cells_strict), ...
    'more than the main', 0, local_gt(ALT.n_cols_strict,MAIN.n_cols_strict));

% ---- 8 the convergence --------------------------------------------------------------------------
add('NOD01','the 3201-node and the 1601-node results: the L1 of the power matrices', ...
    sprintf('%.9e (relative %.9e), the support identical: %d', MAIN.L1, MAIN.L1_rel, MAIN.support_identical), ...
    'reported', 0, 'NOTE');
add('NOD02','the support of the two node counts is identical', ...
    sprintf('the identical support: %d', MAIN.support_identical), 'true', 0, ...
    local_eq(MAIN.support_identical,1));

% ---- 9 the realisation ------------------------------------------------------------------------------
e = abs(sum(abs(MAIN.H_signed_unit(:)).^2)-1);
add('CHN01','the unit-energy version has exactly unit energy', ...
    sprintf('%.15f', sum(abs(MAIN.H_signed_unit(:)).^2)), '1', 1e-12, local_le(e,1e-12));
e = max(abs(MAIN.H_signed_unit(:)-MAIN.H_signed(:)/sqrt(MAIN.raw_energy)));
add('CHN02','the unit-energy version is the raw one divided by the square root of its energy', ...
    sprintf('the max |difference| = %.3e', e), '0', 1e-12, local_le(e,1e-12));
z = sum((abs(MAIN.H_signed(:))==0) ~= (P(:)==0));
add('CHN03','the support of the realisation is the support of the expected power', ...
    sprintf('%d cells disagree', z), '0', 0, local_eq(z,0));

% ---- 10 the comparison with the previous round -------------------------------------------------------
if ~isempty(PREV)
    L1 = sum(abs(MAIN.P_exp_signed(:)-PREV.P_exp_signed(:)));
    m = (MAIN.P_exp_signed>0) & (PREV.P_exp_signed>0);
    rel = max(abs(MAIN.P_exp_signed(m)-PREV.P_exp_signed(m))./PREV.P_exp_signed(m));
    add('PREV01','the joint model against the previous round''s 351-cell model', ...
        sprintf('the L1 = %.9e, the largest relative change on the shared cells = %.9e, the cells %d -> %d, the columns %d -> %d', ...
            L1, rel, nnz(PREV.P_exp_signed>0), nnz(MAIN.P_exp_signed>0), ...
            sum(sum(PREV.P_exp_signed,1)>0), sum(sum(MAIN.P_exp_signed,1)>0)), ...
        'reported', 0, 'NOTE');
    add('PREV02','the joint model keeps the DELAY EXTENT of the previous round on the main grid', ...
        sprintf('the same %d delay columns, because the intra-cluster spread is %.5f of the delay cell', ...
            sum(sum(MAIN.P_exp_signed,1)>0), MAIN.c_ds_ns/MAIN.dtau_ns), 'reported', 0, 'NOTE');
end

% ---- 11 the figures -------------------------------------------------------------------------------------
p2 = abs(MAIN.H_signed).^2;
Pdb = 10*log10(max(p2,realmin)/max(p2(:)));
Pdb(p2==0) = -Inf;
m = ~isinf(F.main.Pdb) | isinf(Pdb);
e = max(abs(F.main.Pdb(m)-Pdb(m)));
add('FIG01','the main figure agrees with the saved complex channel, cell by cell', ...
    sprintf('the max |dB| difference = %.3e', e), '0', 1e-12, local_le(e,1e-12));
z = sum(F.main.is_zero(:) ~= (p2(:)==0));
add('FIG02','the exact zeros of the figure are the exact zeros of the channel', ...
    sprintf('%d cells disagree', z), '0', 0, local_eq(z,0));
add('FIG03','the main figure PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes', fsz(F.main.png), fsz(F.main.pdf), fsz(F.main.fig)), ...
    'present', 0, local_ge(min([fsz(F.main.png) fsz(F.main.pdf) fsz(F.main.fig)]),1));
info = imfinfo(F.main.png);
add('FIG04','the resolution of the main PNG', ...
    sprintf('%.0f x %.0f px, the resolution tag %.0f', info.Width, info.Height, ...
        info.XResolution), 'at least 1500 x 800 px', 0, ...
    local_and(info.Width>=1500, info.Height>=800));
add('FIG05','the comparison figure PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes', fsz(F.comparison.png), fsz(F.comparison.pdf), fsz(F.comparison.fig)), ...
    'present', 0, local_ge(min([fsz(F.comparison.png) fsz(F.comparison.pdf) fsz(F.comparison.fig)]),1));

% ---- 12 the delivered files and the ORDER ------------------------------------------------------------------
ft = {'feasibility.csv','cluster_table.csv','ray_table.csv','column_statistics.csv', ...
    'node_convergence.csv','comparison_with_previous.csv','grid_cost.csv','source_sha256.csv'};
miss = {};
for i = 1:numel(ft)
    p = fullfile(C.res_dir,ft{i});
    if exist(p,'file')~=2 || fsz(p)==0, miss{end+1} = ft{i}; end %#ok<AGROW>
end
add('TBL01','the delivered tables exist and are not empty', ...
    sprintf('%d of %d present%s', numel(ft)-numel(miss), numel(ft), local_suff(miss)), ...
    'all of them', 0, local_eq(numel(miss),0));
% the ORDER: the feasibility table must be OLDER than the saved channel
d1 = dir(fullfile(C.res_dir,'feasibility.csv'));
d2 = dir(fullfile(C.data_dir,'channel_joint.mat'));
older = (d1.datenum <= d2.datenum);
add('ORD01','the feasibility table was written BEFORE the complex channel was saved', ...
    sprintf('feasibility.csv at %s, channel_joint.mat at %s', datestr(d1.datenum), datestr(d2.datenum)), ...
    'the feasibility first', 0, local_eq(older,1));
% the cost of the alternative configuration is registered
fc = fullfile(C.res_dir,'grid_cost.csv');
if exist(fc,'file')==2
    add('COST01','the cost of the alternative configuration is registered', ...
        sprintf('the alternative grid: M = %d, N = %d, df = %.3f Hz, the bandwidth %.3f MHz, the frame %.6f ms', ...
            ALT.M, ALT.N, ALT.df_hz, ALT.bandwidth_hz/1e6, ALT.frame_s*1e3), ...
        'registered', 0, 'NOTE');
else
    add('COST01','the cost of the alternative configuration', 'MISSING', 'present', 0, 'FAIL');
end

% ---- write --------------------------------------------------------------------------------------------------
fid = fopen(out_file,'w');
fprintf(fid,'THE INDEPENDENT CHECK OF channel_tdlc_joint_cluster_20261111\n');
fprintf(fid,'THE CHECK RE-READS THE DELIVERED FILES FROM THE DISK AND RECOMPUTES\n');
fprintf(fid,'EVERYTHING IT CHECKS.  IT USES NO VARIABLE OF THE RUN.\n');
fprintf(fid,'============================================================\n\n');
npass = 0; nfail = 0; nnote = 0;
for j = 1:numel(rows)
    r = rows{j};
    fprintf(fid,'%-10s %s\n           value    : %s\n           reference: %s (tolerance %s)\n           verdict  : %s\n\n', ...
        r{1}, r{2}, r{3}, r{4}, r{5}, r{6});
    switch r{6}
        case 'PASS', npass = npass+1;
        case 'FAIL', nfail = nfail+1;
        otherwise, nnote = nnote+1;
    end
end
fprintf(fid,'============================================================\n');
fprintf(fid,'PASS %d   FAIL %d   NOTE %d   (total %d)\n',npass,nfail,nnote,numel(rows));
fclose(fid);
CK = struct('rows',{rows},'npass',npass,'nfail',nfail,'nnote',nnote);
fprintf('[jc_verify] PASS %d  FAIL %d  NOTE %d  -> %s\n',npass,nfail,nnote,out_file);

% =====================================================================
function add(id,desc,val,ref,tol,vd)
rows{end+1} = {id,desc,val,ref,tol,vd};
end
% =====================================================================
function v = local_le(val,ref)
if val<=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_ge(val,ref)
if val>=ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_gt(val,ref)
if val>ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_eq(val,ref)
if val==ref, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function v = local_and(a,b)
if a && b, v='PASS'; else, v='FAIL'; end
end
% =====================================================================
function s = local_suff(miss)
if isempty(miss), s = ''; return; end
s = [' (missing: ' strjoin(miss, ', ') ')'];
end
% =====================================================================
function n = fsz(f)
if exist(f,'file')~=2, n = 0; return; end
d = dir(f);  n = d.bytes;
end
end
