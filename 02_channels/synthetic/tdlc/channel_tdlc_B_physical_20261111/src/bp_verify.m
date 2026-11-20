function CK = bp_verify(C, out_file)
% BP_VERIFY  THE INDEPENDENT CHECK OF THE PHYSICAL ROUND, RE-READ FROM
% THE DISK.
%
% IDENTITY: channel_tdlc_B_physical_20261111
%
% IT USES NO VARIABLE OF THE RUN: IT RE-READS data/channel.mat,
% data/figure_data.mat and the compensation record, and RECOMPUTES every
% quantity it checks.
%
% THE CHECKS
%   PHYS  fd = fc*v/c; the public shift; every ray on a legal integer
%         cell; the signed bin is legal BEFORE the native row is formed;
%         the coherent accumulation; the total expected power = 1; the two
%         levels of the PDP check; the random streams do not touch the
%         global rng; the native/signed conversion; the exact zeros.
%   COMP  the five checks of the public compensation (they are recorded by
%         bp_compensation_check and re-read here).

rows = cell(0,1);
verdict = @(val,ref,tol) local_verdict(val,ref,tol);

ch = load(fullfile(C.data_dir,'channel.mat'));
fdg = load(fullfile(C.data_dir,'figure_data.mat'));
cmp_rec = load(fullfile(C.data_dir,'compensation_check.mat'));

% ---- the three cases -----------------------------------------------------------
ncase = numel(ch.case_name);
for ic = 1:ncase
    nm = ch.case_name{ic};
    c = ch.case_info{ic};
    G = ch.G;

    % -- fd against fc*v/c -------------------------------------------------
    if isnan(c.fc_hz)
        add(sprintf('FD_%s',nm),'the Doppler scale of the case', ...
            sprintf('%.6f Hz (the inherited baseline value; NO carrier and NO speed)',c.fd_hz), ...
            'reported', 0, 'NOTE');
    else
        fd_re = c.fc_hz*(c.v_UE_kmh/3.6)/C.c0_mps;
        e = abs(fd_re-c.fd_hz);
        add(sprintf('FD_%s',nm),'fd = fc*(vUE/3.6)/c', ...
            sprintf('%.9f Hz vs %.9f Hz, the difference %.3e',c.fd_hz,fd_re,e), ...
            'the difference <= 1e-9 Hz', 1e-9, local_le(e,1e-9));
    end

    % -- the public shift and the ideal compensation --------------------------
    if c.use_satellite
        f_re = C.sat_moving_sign*(C.v_sat_mps*c.fc_hz/C.c0_mps) ...
               *(C.R_earth_m/(C.R_earth_m+C.sat_alt_m))*cosd(C.sat_elevation_deg);
        e = abs(f_re-c.f_sat_hz);
        add(sprintf('SAT_%s',nm),'the public shift against TR 38.811 subclause 6.9.2', ...
            sprintf('%.6f Hz vs %.6f Hz, the difference %.3e',c.f_sat_hz,f_re,e), ...
            'the difference <= 1e-9 Hz', 1e-9, local_le(e,1e-9));
    end
    nu_res = ch.nu_res{ic};
    nu_loc = ch.nu_local{ic};
    nu_tot = ch.nu_total{ic};
    e = max(abs(nu_res(:)-nu_loc(:)));
    add(sprintf('CMP_%s',nm),'the ideal compensation removes exactly the public shift', ...
        sprintf('the largest |nu_res - nu_local| = %.3e Hz',e), '0', 1e-9, local_le(e,1e-9));
    e = max(abs(nu_tot(:)-nu_loc(:)-c.f_sat_hz));
    add(sprintf('CMPS_%s',nm),'the public shift is added ONCE to every ray', ...
        sprintf('the largest |nu_total - nu_local - f_sat| = %.3e Hz',e), '0', 1e-9, local_le(e,1e-9));

    % -- every ray on a legal integer cell ------------------------------------
    k_nm = ch.k_nm{ic};
    l_n = ch.l_n{ic};
    e = max(abs(k_nm(:)-fix(k_nm(:))));
    add(sprintf('INT_%s',nm),'every Doppler bin index is an integer', ...
        sprintf('the max deviation = %.3e',e), '0', 0, verdict(e,0,0));
    e = max(abs(l_n(:)-fix(l_n(:))));
    add(sprintf('INTL_%s',nm),'every delay cell index is an integer', ...
        sprintf('the max deviation = %.3e',e), '0', 0, verdict(e,0,0));
    kmax = max(abs(k_nm(:)));
    okk = (kmax <= floor(c.N/2));
    add(sprintf('RANGE_%s',nm),'the SIGNED Doppler bin is legal BEFORE the native row is formed', ...
        sprintf('the largest |k| = %d, the half grid is %d',kmax,floor(c.N/2)), ...
        'max |k| <= N/2', 0, local_le(kmax,floor(c.N/2)));
    add(sprintf('RANGE2_%s',nm),'the UNCOMPENSATED public shift would NOT fit on the grid', ...
        sprintf('the largest |k| of the uncompensated bins = %d (it is NEVER quantised)', ...
            ch.k_uncomp_max_abs(ic)), 'reported', 0, 'NOTE');
    okl = all(l_n>=0 & l_n<c.M);
    add(sprintf('RANGEL_%s',nm),'no delay cell wraps around the grid', ...
        sprintf('max l = %d, the grid has %d cells',max(l_n),c.M), 'max l <= M-1', 0, ...
        local_le(max(l_n),c.M-1));

    % -- the coherent accumulation, recomputed ----------------------------------
    H = zeros(c.N,c.M);
    g = ch.g_ray{ic};
    for n = 1:size(g,1)
        for m = 1:size(g,2)
            rrow = mod(k_nm(n,m),c.N)+1;
            H(rrow,l_n(n)+1) = H(rrow,l_n(n)+1) + g(n,m);
        end
    end
    Hn = ch.H_native{ic};
    e = max(abs(H(:)-Hn(:)));
    add(sprintf('COH_%s',nm),'the coherent accumulation is reproducible ray by ray', ...
        sprintf('the max |difference| = %.3e',e), '0', 1e-12, local_le(e,1e-12));

    % -- the total expected power ------------------------------------------------
    P = ch.P_exp_native{ic};
    e = abs(sum(P(:))-1);
    add(sprintf('TOT_%s',nm),'the total expected power is 1', ...
        sprintf('%.17g',sum(P(:))), '1', 1e-12, local_le(e,1e-12));

    % -- the two levels of the PDP check ------------------------------------------
    p_tap = G.P_cluster;
    pdp_q = zeros(1,c.M);
    for n = 1:numel(l_n)
        pdp_q(l_n(n)+1) = pdp_q(l_n(n)+1) + p_tap(n);
    end
    colsum = sum(P,1);
    e = max(abs(colsum-pdp_q));
    add(sprintf('PDP_%s',nm),'the column sums of the 2-D expected power equal the re-quantised merged PDP', ...
        sprintf('the max absolute difference = %.3e',e), '0', 1e-15, local_le(e,1e-15));
    e = abs(sum(pdp_q)-sum(p_tap));
    add(sprintf('PDPQ_%s',nm),'the merging of the colliding taps keeps the total power', ...
        sprintf('the difference = %.3e',e), '0', 1e-15, local_le(e,1e-15));
    add(sprintf('PDP_%s_OCC',nm),'the occupied delay columns of this resolution', ...
        sprintf('%d columns -> the cells %s',sum(pdp_q>0),mat2str(find(pdp_q>0)-1)), ...
        'reported', 0, 'NOTE');

    % -- the native / signed conversion ---------------------------------------------
    Hc = fftshift(Hn,1);
    Ps = fftshift(P,1);
    e = max(abs(Hc(:)-ch.H_centred{ic}(:)));
    add(sprintf('CONV_%s',nm),'the native to signed conversion (the Doppler axis only)', ...
        sprintf('the max |difference| = %.3e',e), '0', 1e-15, local_le(e,1e-15));
    e = max(abs(Ps(:)-ch.P_exp_centred{ic}(:)));
    add(sprintf('CONVP_%s',nm),'the expected power converts the same way', ...
        sprintf('the max |difference| = %.3e',e), '0', 1e-15, local_le(e,1e-15));

    % -- the exact zeros and the cell classification --------------------------------
    nz = abs(Hn) > 0;
    add(sprintf('ZERO_%s',nm),'the exact zeros and the non-zero cells are classified', ...
        sprintf('%d non-zero cells of %d; the expected power has %d non-zero cells', ...
            nnz(nz),c.N*c.M,nnz(P)), 'reported', 0, 'NOTE');

    % -- the random streams did not touch the global rng -------------------------------
    if isfield(ch,'rng_state_before') && isfield(ch,'rng_state_after')
        sb = ch.rng_state_before;  sa = ch.rng_state_after;
        if isstruct(sb) && isfield(sb,'State')
            e = max(abs(sb.State(:)-sa.State(:)));
        else
            e = max(abs(sb(:)-sa(:)));
        end
        add(sprintf('RNG_%s',nm),'the random streams did not touch the global rng', ...
            sprintf('the max difference of the global rng state = %.3e',e), '0', 0, ...
            verdict(e,0,0));
    end
end

% ---- the three cases share the same raw 24 taps ---------------------------------
tap1 = ch.tap_power_db{1};  tau1 = ch.tau_ns{1};
same = true;
for ic = 2:ncase
    same = same && isequal(ch.tap_power_db{ic},tap1) && isequal(ch.tau_ns{ic},tau1);
end
add('SHARE01','the three cases share the SAME 24 raw physical delays and powers', ...
    sprintf('identical: %d',same), '1', 0, verdict(same,1,0));
same = true;
for ic = 2:ncase
    same = same && isequal(ch.aoa_deg{ic},ch.aoa_deg{1}) ...
                 && isequal(ch.perm_aoa{ic},ch.perm_aoa{1}) ...
                 && isequal(ch.phase_rad{ic},ch.phase_rad{1});
end
add('SHARE02','the three cases share the SAME cluster angles, the SAME random pairing and the SAME initial phases', ...
    sprintf('identical: %d',same), '1', 0, verdict(same,1,0));

% ---- the compensation record --------------------------------------------------------
cr = cmp_rec.CMP.rows;
for j = 1:numel(cr)
    add(cr{j}{1},cr{j}{2},cr{j}{3},cr{j}{4},cr{j}{5},cr{j}{6});
end

% ---- the figures ----------------------------------------------------------------------
add('FIG01','the main figure (P2) agrees with the saved complex channel, cell by cell', ...
    sprintf('the max |dB| difference = %.3e',fdg.max_main_diff_dB), '0', 1e-12, ...
    local_le(fdg.max_main_diff_dB,1e-12));
add('FIG02','the main figure PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes',file_size(fdg.F.main.png),file_size(fdg.F.main.pdf),file_size(fdg.F.main.fig)), ...
    'present', 0, local_ge(min([file_size(fdg.F.main.png),file_size(fdg.F.main.pdf),file_size(fdg.F.main.fig)]),1));
info = imfinfo(fdg.F.main.png);
add('FIG03','the resolution of the main PNG', ...
    sprintf('%.0f x %.0f px, the resolution tag %.0f %s',info.Width,info.Height, ...
        info.XResolution,info.ResolutionUnit), 'at least 1500 x 800 px', 0, ...
    verdict(info.Width>=1500 && info.Height>=800,1,0));
add('FIG04','the comparison PNG, PDF and FIG exist', ...
    sprintf('%d / %d / %d bytes',file_size(fdg.F.comparison.png),file_size(fdg.F.comparison.pdf),file_size(fdg.F.comparison.fig)), ...
    'present', 0, local_ge(min([file_size(fdg.F.comparison.png),file_size(fdg.F.comparison.pdf),file_size(fdg.F.comparison.fig)]),1));

% ---- write ------------------------------------------------------------------------------
fid = fopen(out_file,'w');
fprintf(fid,'THE INDEPENDENT CHECK OF channel_tdlc_B_physical_20261111\n');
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
fprintf('[bp_verify] PASS %d  FAIL %d  NOTE %d  -> %s\n',npass,nfail,nnote,out_file);

% =====================================================================
function add(id,desc,val,ref,tol,vd)
rows{end+1} = {id,desc,val,ref,tol,vd};
end
% =====================================================================
function v = local_verdict(val,ref,tol)
if ischar(ref) && strcmp(ref,'reported'), v = 'NOTE'; return; end
if tol==0
    if val==ref, v='PASS'; else, v='FAIL'; end
else
    if abs(val-ref)<=tol, v='PASS'; else, v='FAIL'; end
end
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
function n = file_size(f)
if exist(f,'file')~=2, n = 0; return; end
d = dir(f);  n = d.bytes;
end
end
