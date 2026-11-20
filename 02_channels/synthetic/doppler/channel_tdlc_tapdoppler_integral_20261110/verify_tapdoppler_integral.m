function verify_tapdoppler_integral(out)
% VERIFY_TAPDOPPLER_INTEGRAL  INDEPENDENT RE-READ AND RECOMPUTATION.
%
% EVERYTHING IS RE-DERIVED FROM THE FILES ON DISK.  THE ANGULAR
% DISTRIBUTIONS, THE DOPPLER INTERVAL INTEGRALS, THE DELAY-DOPPLER POWER
% AND THE REALISED CHANNEL ARE ALL REBUILT, AND THE TAP SPECTRA ARE CHECKED
% AGAINST A MONTE CARLO SAMPLING OF THE SAME ANGULAR DISTRIBUTIONS (an
% INDEPENDENT estimator of the same quantity).
%
% Writes <out>/checks.txt.

if nargin < 1 || isempty(out), out = fileparts(mfilename('fullpath')); end
L = {};
S = load(fullfile(out,'data','all_tapdoppler.mat'));
R = S.R;  A = S.A;  Z = S.Z;  fdlist = S.fdlist;
N = R{1}.N;  M = R{1}.M;  df = R{1}.df_hz;
dnu = df/N;  dtau = 1/(M*df);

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
L{end+1} = '';

%% ---- B. the angular distributions are reproduced --------------------------
A2 = build_tap_angle_distributions(struct('tables_dir',fullfile(out,'tables'), ...
    'seed_geometry',A.seed_geometry,'n_rays',A.n_rays, ...
    'theta_v_deg',A.theta_v_deg,'phi_v_deg',A.phi_v_deg));
dphi = max(max(abs(A2.phi_edges(:)-A.phi_edges(:))));
dw   = max(max(abs(A2.phi_weight(:)-A.phi_weight(:))));
dao  = max(max(abs(A2.aoa_deg(:)-A.aoa_deg(:))));
dzo  = max(max(abs(A2.zoa_deg(:)-A.zoa_deg(:))));
L{end+1} = sprintf('B1  the angular distributions rebuild identically : edges %.3e, weights %.3e, AOA %.3e, ZOA %.3e  %s', ...
    dphi,dw,dao,dzo,passstr(max([dphi dw dao dzo])<1e-12));
L{end+1} = sprintf(['B2  the azimuth cells of every tap carry the CLUSTER POWER : ' ...
    'max |sum-P_n| = %.3e  %s'], ...
    max(abs(sum(A.phi_weight,2)-A.P_cluster)), ...
    passstr(max(abs(sum(A.phi_weight,2)-A.P_cluster))<1e-12));
L{end+1} = sprintf('B3  the angle handling was exercised: %d azimuth wraps, %d zenith reflections', ...
    A.counters.azimuth_wraps,A.counters.zenith_reflections);
L{end+1} = '';

%% ---- C. the interval integrals are reproduced ----------------------------
for j = 1:numel(R)
    [Pt,sm] = tap_doppler_integral(A, R{j}.fd_hz, dnu, N, R{j}.spectrum_meta.n_theta_nodes);
    d = max(max(abs(Pt(:)-R{j}.P_tap_signed(:))));
    L{end+1} = sprintf('C1  fd=%5g Hz : the tap spectra rebuild identically : max diff = %.3e  %s', ...
        R{j}.fd_hz,d,passstr(d<1e-12));
    L{end+1} = sprintf(['C2  fd=%5g Hz : every tap spectrum closes to its cluster power : ' ...
        'max |sum-P_n| = %.3e  %s'], ...
        R{j}.fd_hz,max(abs(sm.closure-sm.cluster_power)), ...
        passstr(max(abs(sm.closure-sm.cluster_power))<1e-9));
end
L{end+1} = '';

%% ---- D. the MONTE CARLO CROSS-CHECK OF THE INTEGRAL ----------------------
% An INDEPENDENT estimator of the same quantity: sample the angular power
% distribution of a tap, compute its continuous Doppler and bin it with the
% SAME integer interval rule.  The agreement is a real check of the
% integration, not a restatement of it.
rng_seed = 20261124;
for j = 1:numel(R)
    H = R{j};
    nchk = [1 9 20];
    for n = nchk
        Mdraw = 400000;
        rs = RandStream('mt19937ar','Seed',rng_seed+n*100+j);
        rng_seed = rng_seed+n*100+j;
        w = A.phi_weight(n,:);  e = A.phi_edges(n,:).';   % a column
        u = rand(rs,Mdraw,1);
        cw = cumsum(w)/sum(w);   % the cell WEIGHTS are powers, so normalise them
        idx = discretize(u,[0 cw]);
        phi = e(idx) + rand(rs,Mdraw,1).*(e(idx+1)-e(idx));
        assert(numel(phi)==Mdraw && size(phi,2)==1,'the draw must be a column');
        th  = A.theta_lo(n) + rand(rs,Mdraw,1)*(A.theta_hi(n)-A.theta_lo(n));
        nu  = H.fd_hz*sind(th).*cosd(phi);
        kb  = round(nu/dnu);
        lo = H.k_axis(1); hi = H.k_axis(end);
        keep = kb>=lo & kb<=hi;
        kbin = kb(keep) - lo + 1;        % accumarray needs POSITIVE indices
        cnt = accumarray(kbin, 1, [numel(H.k_axis) 1], @sum, 0);
        emp = cnt/Mdraw;                       % an empirical PROBABILITY
        exact = H.P_tap_signed(n,:).';         % the tap spectrum, a POWER
        Pn = A.P_cluster(n);
        exactn = exact/Pn;                     % the same spectrum, normalised
        m = exactn>0;
        dev = max(abs(emp(m)-exactn(m)));
        sig = 1/sqrt(Mdraw);
        L{end+1} = sprintf(['D1  fd=%5g Hz tap %2d : the Monte Carlo check of the interval ' ...
            'integral : max |empirical-exact| = %.5f over the occupied bins (1 sigma = %.5f)  %s'], ...
            H.fd_hz,n,dev,sig,passstr(dev<5*sig));
    end
end
L{end+1} = '';

%% ---- E. the delay-Doppler power and the realisation are rebuilt -----------
for j = 1:numel(R)
    H = R{j};
    Pl = zeros(N,M);
    for n = 1:A.n_taps
        Pl(:,H.l_n(n)+1) = Pl(:,H.l_n(n)+1) + H.P_tap_signed(n,:).';
    end
    d = max(max(abs(Pl(:)-H.P_exp_centred(:))));
    Hs = sqrt(Pl/2).*Z;
    Hn = ifftshift(Hs,1)/H.scale;
    dh = max(max(abs(Hn(:)-H.H_native(:))));
    L{end+1} = sprintf('E1  fd=%5g Hz : the delay-Doppler power rebuilds identically : max diff = %.3e  %s', ...
        H.fd_hz,d,passstr(d<1e-12));
    L{end+1} = sprintf('E2  fd=%5g Hz : the realised channel rebuilds identically : max diff = %.3e  %s', ...
        H.fd_hz,dh,passstr(dh<1e-12));
end
L{end+1} = '';

%% ---- F. the occupancy, the interior gaps and the column boundaries -------
for j = 1:numel(R)
    H = R{j};
    P = H.P_exp_centred;
    rowpow = sum(P,2);
    used = find(rowpow>0);
    inner = used(1):used(end);
    empty_rows = inner(rowpow(inner)<=0);
    L{end+1} = sprintf('F1  fd=%5g Hz : %d Doppler rows occupied, k = %d..%d (of %d possible)', ...
        H.fd_hz,numel(used),H.k_axis(used(1)),H.k_axis(used(end)),N);
    L{end+1} = sprintf('F2  fd=%5g Hz : empty rows INSIDE the effective range : %d (this is a fact of the model, not a gate)', ...
        H.fd_hz,numel(empty_rows));
    if ~isempty(empty_rows)
        L{end+1} = sprintf('      the empty interior rows are k = %s', ...
            mat2str(H.k_axis(empty_rows).'));
    else
        L{end+1} = '      there is NO empty Doppler row between the lowest and the highest used row';
    end
    % the column boundaries
    los = [];  his = [];
    for l0 = 0:M-1
        kk = find(P(:,l0+1)>0);
        if ~isempty(kk)
            los(end+1) = H.k_axis(kk(1));  his(end+1) = H.k_axis(kk(end));
        end
    end
    pairs = [los(:) his(:)];
    nd = size(unique(pairs,'rows'),1);
    L{end+1} = sprintf('F3  fd=%5g Hz : %d occupied delay columns, %d DISTINCT (lower,upper) boundary pairs', ...
        H.fd_hz,numel(los),nd);
    L{end+1} = sprintf('      the lower boundaries are %s',mat2str(los.'));
    L{end+1} = sprintf('      the upper boundaries are %s',mat2str(his.'));
    % the column power must be the original quantised PDP
    pl_ref = accumarray(H.l_n+1, A.P_cluster, [M 1], @sum, 0);
    dpdp = max(abs(sum(P,1) - pl_ref.'));
    L{end+1} = sprintf('F4  fd=%5g Hz : the column integral power equals the ORIGINAL quantised PDP : max dev = %.3e  %s', ...
        H.fd_hz,dpdp,passstr(dpdp<1e-12));
    L{end+1} = sprintf('      the column powers are %s', ...
        mat2str(round(sum(P,1)*1e6)/1e6));
end
L{end+1} = '';

%% ---- G. the physical consistency of the three maximum Doppler ranges -----
c0 = 299792458;
L{end+1} = 'G1  the three maximum Doppler ranges and the physical condition they imply:';
for j = 1:numel(R)
    H = R{j};
    for fc = 3.5e9
        v = H.fd_hz*c0/fc;                       % the equivalent speed
        L{end+1} = sprintf(['      fd=%5g Hz : at fc = %.1f GHz the equivalent UT speed is ' ...
            '%.1f m/s (%.1f km/h); the angular geometry is unchanged'], ...
            H.fd_hz,fc/1e9,v,v*3.6);
    end
end
L{end+1} = 'G2  the physical condition is therefore NOT the same in the three ranges:';
L{end+1} = '      fd = fc*v/c is fixed by the carrier and the speed, so three different fd';
L{end+1} = '      values mean three different physical conditions.  At a fixed carrier the';
L{end+1} = '      speed has to grow in proportion to fd, or at a fixed speed the carrier has';
L{end+1} = '      to grow in proportion to fd.  The three runs therefore compare the';
L{end+1} = '      Doppler RESOLUTION AND SPAN, not three samplings of one scenario.';
L{end+1} = '      The angular geometry and the delay profile ARE identical in the three runs.';
L{end+1} = '';

%% ---- H. the forbidden operations ------------------------------------------
for j = 1:numel(R)
    H = R{j};
    zeroP = (H.P_exp_native==0);
    zeroH = (abs(H.H_native)==0);
    okz = all(zeroH(zeroP));
    kint = all(H.k_axis==fix(H.k_axis));
    L{end+1} = sprintf(['H1  fd=%5g Hz : no background fill (%d zero cells, all exactly zero ' ...
        'in the realisation) : %s | every Doppler bin is an integer : %s | the expected ' ...
        'power sums to %.15f'], ...
        H.fd_hz,sum(zeroP(:)),passstr(okz),passstr(kint),sum(H.P_exp_native(:)));
end
L{end+1} = 'H2  no 1% diffuse component and no smoothing: every expected cell power is the';
L{end+1} = '    sum of the tap spectra that fall in it, and the tap spectra are integrals of';
L{end+1} = '    the angular power distributions (see E1 and D1).';
L{end+1} = '';

%% ---- I. the realised channel is a random draw, not the expectation ---------
for j = 1:numel(R)
    H = R{j};
    ratio = sum(abs(H.H_native(:)).^2)/sum(H.P_exp_native(:));
    L{end+1} = sprintf('I1  fd=%5g Hz : realised energy / expected energy = %.6f (a random draw, not the expectation)', ...
        H.fd_hz,ratio);
end
L{end+1} = '';

%% ---- J. the figures -------------------------------------------------------
figdir = fullfile(out,'figures');
pngs = {'fig1_expected_power_three_fd.png','fig2_realised_channel_three_fd.png', ...
    'fig3_column_boundaries_and_row_power.png'};
for ii = 1:numel(pngs)
    fn = fullfile(figdir,pngs{ii});
    ex = exist(fn,'file')==2;
    if ex
        [w,h] = png_size(fn);
        L{end+1} = sprintf('J1  %-46s %8d bytes, %dx%d px  %s',pngs{ii},dir(fn).bytes,w,h, ...
            passstr(dir(fn).bytes>0));
    else
        L{end+1} = sprintf('J1  %-46s MISSING  %s',pngs{ii},passstr(false));
    end
    for ext = {'.pdf','.fig'}
        f2 = fullfile(figdir,[pngs{ii}(1:end-4) ext{1}]);
        L{end+1} = sprintf('J2  %-46s %s',[pngs{ii}(1:end-4) ext{1}],passstr(exist(f2,'file')==2));
    end
end
f = figure('Visible','off');
axv = draw_dd_power(R{1}.P_exp_centred,'verify',-60);
hv = findobj(axv,'Type','image');  C = get(hv,'CData');
xl = xlim(axv);  yl = ylim(axv);
L{end+1} = sprintf('J3  the display path: CData is %s, xlim = [%g %g], ylim = [%g %g]  %s', ...
    mat2str(size(C)),xl(1),xl(2),yl(1),yl(2), ...
    passstr(isequal(size(C),[N M]) && isequal(xl,[1 M]) && isequal(yl,[1 N])));
close(f);
L{end+1} = '';

%% ---- K. the notes ---------------------------------------------------------
L{end+1} = '=== NOTES ===';
L{end+1} = '1. The delay axis and the power delay profile are the ORIGINAL TDL-C ones';
L{end+1} = '   (Table 7.7.2-3, scaled by clause 7.7.3).  The Doppler axis is new: it is';
L{end+1} = '   the integral of each tap''s angular power distribution over the integer';
L{end+1} = '   Doppler intervals, so a tap is never a point sample on the grid.';
L{end+1} = '2. The angular power distribution of a tap is built from the arrival angles';
L{end+1} = '   of the corresponding CDL-C cluster: a piecewise constant azimuth';
L{end+1} = '   density over the ray sectors and a uniform zenith density over the ray';
L{end+1} = '   zenith range.  It is a continuous distribution, not the 20 discrete rays.';
L{end+1} = '3. The three maximum Doppler ranges share one angular geometry and one';
L{end+1} = '   complex Gaussian field, so their differences are parameter differences.';
L{end+1} = '   They do NOT share one physical scenario (see G).';
L{end+1} = '4. The seeds (20261120 geometry, 20261121 channel) were fixed a priori.';
L{end+1} = '5. Zero estimator calls.  The historical generators and results are';
L{end+1} = '   read-only and were not modified.';

txt = strjoin(L,sprintf('\n'));
fid = fopen(fullfile(out,'checks.txt'),'w');
fprintf(fid,'%s\n',txt);
fclose(fid);
fprintf('%s\n',txt);
fprintf('\nVERIFY_WRITTEN  %s\n',fullfile(out,'checks.txt'));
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
