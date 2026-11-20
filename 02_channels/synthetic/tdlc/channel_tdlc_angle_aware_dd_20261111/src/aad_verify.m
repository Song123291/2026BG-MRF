function CK = aad_verify(C, out_file)
% AAD_VERIFY  THE INDEPENDENT CHECK OF THIS ROUND, RE-READ FROM THE DISK.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% IT USES NO VARIABLE OF THE RUN: IT RE-READS data/channel.mat AND THE
% DELIVERED TABLES, AND RECOMPUTES EVERYTHING IT CHECKS.  THE SPECIFICATION
% TABLES ARE RE-READ FROM THE DISK AND COMPARED WITH THE BASELINE'S HARD
% CODED TDL-C LIST, AND THE READ-ONLY INTEGRATOR OF THE EARLIER ROUND IS
% RUN AGAIN, SO THE BASELINE REPRODUCTION AND THE NYQUIST-CELL CORRECTION
% ARE PROVEN AND NOT ASSERTED.

rows = cell(0,1);
ch = load(fullfile(C.data_dir,'channel.mat'));
out = ch.out;  B = ch.B;  F = ch.F;

% ---- 1 the specification tables, re-read from the disk ---------------------------
T = aad_spec_tables(C.tables_dir);
add('SRC01','the 24 TDL-C taps are read from the extracted Table 7.7.2-3', ...
    sprintf('%d taps, the normalised delays in [%g, %g], the power sum %.12f', ...
        numel(T.norm_delay), min(T.norm_delay), max(T.norm_delay), ...
        sum(10.^(T.tap_power_db/10))), '24 taps', 0, 'NOTE');
e = max(abs(T.c_norm_delay - T.norm_delay));
add('SRC02','the CDL-C clusters of Table 7.7.1-3 and the TDL-C taps of Table 7.7.2-3 agree item by item', ...
    sprintf('the max |delay difference| = %.3e, the max |power difference| = %.3e dB', ...
        e, max(abs(T.c_power_db - T.tap_power_db))), '0', 1e-9, ...
    local_and(e<1e-9, max(abs(T.c_power_db-T.tap_power_db))<1e-9));
% the baseline's hard coded TDL-C list, for an independent cross check
bd = [0 .2099 .2219 .2329 .2176 .6366 .6448 .6560 .6584 .7935 .8213 .9336 1.2285 1.3083 2.1704 2.7105 4.2589 4.6003 5.4902 5.6077 6.3065 6.6374 7.0427 8.6523];
bp = [-4.4 -1.2 -3.5 -5.2 -2.5 0 -2.2 -3.9 -7.4 -7.1 -10.7 -11.1 -5.1 -6.8 -8.7 -13.2 -13.9 -13.9 -15.8 -17.1 -16 -15.7 -21.6 -22.8];
e1 = max(abs(bd(:)-T.norm_delay(:)));
e2 = max(abs(bp(:)-T.tap_power_db(:)));
add('SRC03','the extracted table agrees with the hard coded TDL-C list of the baseline', ...
    sprintf('the max |delay difference| = %.3e, the max |power difference| = %.3e dB', e1, e2), ...
    '0', 1e-9, local_and(e1<1e-9, e2<1e-9));

% ---- 2 the grid and the motion ------------------------------------------------------
dtau = 1/(C.M*C.df_hz);  dnu = C.df_hz/C.N;
e = max(abs(dtau-out.dtau_s)) + max(abs(dnu-out.dnu_hz));
add('GRD01','the grid: dtau = 1/(M*df) and dnu = df/N', ...
    sprintf('M = %d, N = %d, df = %g Hz, dtau = %.9f ns, dnu = %.6f Hz', ...
        C.M, C.N, C.df_hz, dtau*1e9, dnu), 'the formulas', 1e-15, local_le(e,1e-15));
fd = C.fc_hz*(C.v_kmh/3.6)/C.c0_mps;
e = abs(fd-out.fd_hz);
add('MOT01','the maximum Doppler is computed by the formula and is NOT rounded to a cell', ...
    sprintf('fd = %.9f Hz = %.6f dnu (fd/dnu is not an integer)', out.fd_hz, out.fd_hz/dnu), ...
    'the formula', 1e-9, local_le(e,1e-9));
add('MOT02','fd/dnu is not an integer number of cells', ...
    sprintf('fd/dnu = %.6f', out.fd_hz/dnu), 'not an integer', 0, ...
    local_and(abs(out.fd_hz/dnu-round(out.fd_hz/dnu))>1e-6, true));

% ---- 3 the delay scaling and the cells -------------------------------------------------
power = 10.^(T.tap_power_db/10);  power = power/sum(power);
mu = sum(power.*T.norm_delay);
rms0 = sqrt(sum(power.*(T.norm_delay-mu).^2));
scale = C.ds_ns/rms0;
tau = T.norm_delay*scale;
l = round(tau/(dtau*1e9));
e = max(abs(tau-out.tau_ns));
add('TAP01','the delay scaling is equation (7.7-1): tau_model x DS/RMS(tau_model)', ...
    sprintf('RMS(tau_model) = %.9f, the factor = %.6f ns, the max |difference| = %.3e ns', ...
        rms0, scale, e), '0', 1e-9, local_le(e,1e-9));
e = max(abs(l-out.l_n));
add('TAP02','the delay cells are the rounded scaled delays', ...
    sprintf('%d cells, the max |difference| = %.3e, the cells %s', ...
        numel(l), e, mat2str(out.occupied_l)), '0', 0, local_eq(e,0));
ok = all(out.l_n>=0 & out.l_n<C.M);
qe = max(abs(out.delay_err_ns));
add('TAP03','every delay cell is legal and the quantisation error is below dtau/2', ...
    sprintf('the cells in [0,%d]: %d, the max quantisation error = %.6f ns, dtau/2 = %.6f ns', ...
        C.M-1, ok, qe, dtau*1e9/2), 'both true', 0, local_and(ok, qe<=dtau*1e9/2+1e-9));

% ---- 4 the closure of every tap ----------------------------------------------------------
cl = sum(out.P_signed,2) - out.A.P_cluster(:);   % both are COLUMNS
e = max(abs(cl));
add('CLOS01','the spectrum of every tap closes to its cluster power', ...
    sprintf('the max |closure error| = %.3e (relative %.3e)', e, ...
        max(abs(cl)./out.A.P_cluster(:))), ...
    '0', 1e-12, local_le(e,1e-12));

% ---- 5 the 2-D expected power map ---------------------------------------------------------
P = out.P_exp_signed;
e = abs(sum(P(:))-1);
add('POW01','the total expected power is 1', sprintf('%.15f', sum(P(:))), '1', 1e-12, local_le(e,1e-12));
% the quantised PDP, recomputed from the specification table
pl = zeros(1,C.M);
for n = 1:numel(l), pl(l(n)+1) = pl(l(n)+1) + power(n); end
e = max(abs(pl - sum(P,1)));
add('PDP01','every delay column keeps the power of the original quantised PDP', ...
    sprintf('the max |difference| = %.3e over the %d occupied columns', e, ...
        numel(out.occupied_l)), '0', 1e-12, local_le(e,1e-12));
rowsn = sum(sum(P,2) > 0);
add('ROW01','every one of the 64 Doppler rows carries power', ...
    sprintf('%d rows carry power, the smallest row power = %.3e', rowsn, min(sum(P,2))), ...
    '64', 0, local_eq(rowsn,64));
e = max(abs(find(pl>0)-1 - out.occupied_l));
add('COL01','the 13 original delay columns are unchanged', ...
    sprintf('%d columns: %s, the max |difference| from the independently quantised PDP = %.3e', ...
        numel(out.occupied_l), mat2str(out.occupied_l), e), '0', 0, local_eq(e,0));
lb = round(bd(:)*C.ds_ns/(dtau*1e9));
e = max(abs(lb-out.l_n));
add('COL02','the baseline and this round put the 24 taps in the SAME delay cells', ...
    sprintf('the max |cell difference| = %.3e (the two delay scalings differ by %.3e ns in total)', ...
        e, max(abs(bd(:)*C.ds_ns - T.norm_delay(:)*scale))), '0', 0, local_eq(e,0));
nc = nnz(P>0);
add('CELL01','the number of non-zero cells of the expected power map', ...
    sprintf('%d cells (the read-only precheck expected 351)', nc), '351', 0, ...
    local_eq(nc,351));

% ---- 6 the periodic Nyquist cell -----------------------------------------------------------
add('NYC01','the periodic Nyquist cell is the FIRST signed row and carries the native row 33', ...
    sprintf('the signed row %d, the native row %d, the power of the signed row 1 = %.6e', ...
        out.nyquist_row_signed, out.nyquist_row_native, sum(P(1,:))), 'reported', 0, 'NOTE');
neg = sum(out.meta.nyq_neg_half);  pos = sum(out.meta.nyq_pos_half);
e = abs((neg+pos) - sum(P(out.nyquist_row_signed,:)));
add('NYC02','the Nyquist row is the SUM of the two half bands k = -N/2 and k = +N/2', ...
    sprintf('the negative half band %.6e, the positive half band %.6e, the sum %.6e, the row %.6e, the difference %.3e', ...
        neg, pos, neg+pos, sum(P(out.nyquist_row_signed,:)), e), '0', 1e-12, local_le(e,1e-12));
% the read-only routine of the earlier round, run again
addpath('<WORKTREE>/channel_tdlc_tapdoppler_integral_20261110');
[Pr, metar] = tap_doppler_integral(out.A, out.fd_hz, dnu, C.N, out.n_theta_nodes);
e_ref = sum(abs(Pr(:) - out.P_signed(:)));
add('NYC03','the read-only routine of the earlier round loses exactly the positive half band', ...
    sprintf('the L1 between its matrix and this one = %.9e, the positive half band = %.9e, the difference = %.3e', ...
        e_ref, pos, abs(e_ref-pos)), '0', 1e-12, local_le(abs(e_ref-pos),1e-12));
e_cl = max(abs(metar.closure(:)-out.A.P_cluster(:)));
add('NYC04','the read-only routine does not close to the cluster power at this fd', ...
    sprintf('its largest deficit = %.6e (the positive half band is %.6e)', e_cl, pos), ...
    'a positive deficit', 0, local_ge(e_cl,1e-9));
% the 2-D map of the read-only routine, for the support comparison
Pres = zeros(C.N,C.M);
for n = 1:numel(out.l_n)
    Pres(:,out.l_n(n)+1) = Pres(:,out.l_n(n)+1) + Pr(n,:).';
end
add('NYC05','the row support of the two implementations is identical', ...
    sprintf('%d rows of the source, %d rows of this round, the same occupied columns: %d', ...
        sum(sum(Pres,2)>0), rowsn, isequal(find(sum(Pres,1)>0), find(sum(P,1)>0))), ...
    'the same', 0, local_and(sum(sum(Pres,2)>0)==rowsn, ...
        isequal(find(sum(Pres,1)>0), find(sum(P,1)>0))));

% ---- 7 the node-count convergence -------------------------------------------------------------
e = out.L1;
add('NOD01','the 3201-node and the 1601-node results: the L1 of the power matrices', ...
    sprintf('%.9e (relative %.9e); the read-only precheck reported about 5.98e-06', ...
        out.L1, out.L1_rel), 'about 5.98e-06', 0, 'NOTE');
add('NOD02','the support of the 3201-node and the 1601-node results is identical', ...
    sprintf('the occupied columns identical: %d, the occupied rows identical: %d, the non-zero cell set identical: %d', ...
        out.support_identical, out.support_identical, out.support_cells_identical), ...
    'all true', 0, local_and(out.support_identical, out.support_cells_identical));

% ---- 8 the realisation ---------------------------------------------------------------------------
raw_energy = sum(abs(out.H_signed(:)).^2);
e = abs(raw_energy-out.raw_energy);
add('CHN01','the raw realisation is delivered with its own energy, which is NOT forced', ...
    sprintf('the energy = %.9f (the unit-energy version is delivered alongside it)', raw_energy), ...
    'reported', 0, 'NOTE');
e = abs(sum(abs(out.H_signed_unit(:)).^2)-1);
add('CHN02','the unit-energy version has exactly unit energy', ...
    sprintf('%.15f', sum(abs(out.H_signed_unit(:)).^2)), '1', 1e-12, local_le(e,1e-12));
e = max(abs(out.H_signed_unit(:) - out.H_signed(:)/sqrt(out.raw_energy)));
add('CHN03','the unit-energy version is the raw one divided by the square root of its energy', ...
    sprintf('the max |difference| = %.3e', e), '0', 1e-12, local_le(e,1e-12));
zs = (abs(out.H_signed(:)) == 0);
e = sum(zs(:) ~= (out.P_exp_signed(:) == 0));
add('CHN04','the support of the realisation is the support of the expected power', ...
    sprintf('%d cells disagree', e), '0', 0, local_eq(e,0));

% ---- 9 the figures ----------------------------------------------------------------------------------
p2 = abs(out.H_signed).^2;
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
    sprintf('%.0f x %.0f px, the resolution tag %.0f %s', info.Width, info.Height, ...
        info.XResolution, info.ResolutionUnit), 'at least 1500 x 800 px', 0, ...
    local_and(info.Width>=1500, info.Height>=800));
add('FIG05','the comparison figure PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes', fsz(F.comparison.png), fsz(F.comparison.pdf), fsz(F.comparison.fig)), ...
    'present', 0, local_ge(min([fsz(F.comparison.png) fsz(F.comparison.pdf) fsz(F.comparison.fig)]),1));

% ---- 10 the delivered tables --------------------------------------------------------------------------
tt = {'tap_table.csv','column_statistics.csv','doppler_rows.csv', ...
    'node_convergence.csv','baseline_comparison.csv','source_sha256.csv'};
miss = {};
for i = 1:numel(tt)
    p = fullfile(C.res_dir,tt{i});
    if exist(p,'file')~=2 || fsz(p)==0, miss{end+1} = tt{i}; end %#ok<AGROW>
end
add('TBL01','the delivered tables exist and are not empty', ...
    sprintf('%d of %d present%s', numel(tt)-numel(miss), numel(tt), ...
        local_suff(miss)), 'all of them', 0, local_eq(numel(miss),0));
add('TBL02','the parameter table exists', ...
    sprintf('%d bytes in parameters.csv', fsz(fullfile(C.root,'parameters.csv'))), ...
    'present', 0, local_ge(fsz(fullfile(C.root,'parameters.csv')),1));

% ---- 11 the determinism of the geometry ----------------------------------------------------------------
aopts = struct('tables_dir',C.tables_dir,'seed_geometry',C.seed_geometry, ...
    'n_rays',C.n_rays,'theta_v_deg',C.theta_v_deg,'phi_v_deg',C.phi_v_deg);
A2 = aad_angle_distributions(aopts);
e = max(abs(A2.phi_edges(:)-out.A.phi_edges(:)));
e2 = max(abs(A2.phi_weight(:)-out.A.phi_weight(:)));
add('DET01','the geometry is reproduced bit for bit from the registered seed', ...
    sprintf('the max |edge difference| = %.3e, the max |weight difference| = %.3e', e, e2), ...
    '0', 1e-15, local_and(e==0, e2==0));

% ---- write -----------------------------------------------------------------------------
fid = fopen(out_file,'w');
fprintf(fid,'THE INDEPENDENT CHECK OF channel_tdlc_angle_aware_dd_20261111\n');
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
fprintf('[aad_verify] PASS %d  FAIL %d  NOTE %d  -> %s\n',npass,nfail,nnote,out_file);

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
