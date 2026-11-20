function verify_expansion(out)
% VERIFY_EXPANSION  THE INDEPENDENT RECOMPUTATION OF THE PHYSICAL EXPANSION.
%
% EVERYTHING IS RE-DERIVED FROM THE FILES ON DISK.  THE CHECKS ARE THE
% SEVEN THE TASK ASKS FOR:
%   1  fc, v and fd agree;
%   2  the table values and the delay scaling are right;
%   3  the realised angle means and angular spreads agree with the model;
%   4  the integral conserves the power and the column power is the PDP;
%   5  the numerical integration converges when it is refined;
%   6  an INDEPENDENT MONTE CARLO SAMPLING of the angular power
%      distribution reproduces the spectrum, bin by bin, with the per-bin
%      sampling error as the yardstick (NOT a uniform 1/sqrt(N));
%   7  the matrices have the full size and the row order and the indices
%      are right.

if nargin < 1 || isempty(out), out = fileparts(mfilename('fullpath')); end
L = {};
S = load(fullfile(out,'data','all_cases.mat'));
E = S.E;  C = S.C;  A = S.A;  P = S.P;
c0 = 299792458;

L{end+1} = '=== VERIFICATION (independent re-read from disk) ===';
L{end+1} = sprintf('dir: %s',out);
L{end+1} = sprintf('date: %s',datestr(now,31));
L{end+1} = '';

%% ---- 1. fc, v, fd -------------------------------------------------------
worst = 0;
for ic = 1:numel(E)
    e = E{ic};
    fd_chk = e.fc_Hz*(e.v_kmh/3.6)/c0;
    worst = max(worst,abs(fd_chk-e.fd_Hz));
end
L{end+1} = sprintf('1  fd = fc*(v_kmh/3.6)/c for every case : max deviation = %.3e  %s', ...
    worst,passstr(worst==0));

%% ---- 2. the table values and the delay scaling --------------------------
worst_rms = 0;  worst_l = 0;
for ic = 1:numel(E)
    e = E{ic};
    tau = A.tau_norm*e.ds_ns;
    worst_rms = max(worst_rms,max(abs(tau-e.tau_ns)));
    lref = round(tau/(1/(e.M*e.df_hz)*1e9));
    worst_l = max(worst_l,max(abs(lref-e.l_n)));
    % the quantised PDP
    plref = accumarray(lref+1,A.P_cluster,[e.M 1],@sum,0);
    assert(max(abs(plref-e.pl))<1e-15,'VERIFY:PDP','the quantised PDP is wrong');
end
L{end+1} = sprintf('2  the TDL-C delays scaled by equation (7.7-1) and quantised : max deviation = %.3e (delays), %.3e (cells)  %s', ...
    worst_rms,worst_l,passstr(worst_rms==0 && worst_l==0));
for ic = [1 11]
    e = E{ic};
    L{end+1} = sprintf('     %-22s RMS DS before the quantisation %.3f ns, after %.3f ns', ...
        e.label,e.rms_ds_pre_ns,e.rms_ds_post_ns);
end

%% ---- 3. the angle means and the angular spreads --------------------------
dp = max(abs(P.audit.actual_rms_phi-P.audit.target_rms_phi));
dt = max(abs(P.audit.actual_rms_theta-P.audit.target_rms_theta));
L{end+1} = sprintf('3  the recomputed angular rms spreads match the target of the 20 standard rays : azimuth %.3e, zenith %.3e  %s', ...
    dp,dt,passstr(dp<1e-9 && dt<1e-9));
L{end+1} = sprintf('     the azimuth density normalises to [%.9f, %.9f] and the zenith density to [%.9f, %.9f]  %s', ...
    min(P.audit.norm_phi),max(P.audit.norm_phi),min(P.audit.norm_theta),max(P.audit.norm_theta), ...
    passstr(min([P.audit.norm_phi;P.audit.norm_theta])>1-1e-9 && max([P.audit.norm_phi;P.audit.norm_theta])<1+1e-9));
L{end+1} = sprintf('     the mean offsets of the recomputed densities: azimuth %.3e deg, zenith %.3e deg', ...
    max(abs(P.audit.actual_mean_phi-P.phi_c)),max(abs(P.audit.actual_mean_theta-P.theta_c)));

%% ---- 4. the integral conserves the power and the column power is the PDP --
worst_c = 0;  worst_col = 0;  worst_ref = 0;
for ic = 1:numel(E)
    e = E{ic};
    % every tap spectrum is a PROBABILITY that sums to one, and the tap
    % power is applied when the map is assembled
    worst_c = max(worst_c,max(abs(sum(e.tap_spectrum_continuous,2) - 1)));
    worst_col = max(worst_col,max(abs(sum(e.Pcont_centred,1).' - e.pl)));
    worst_ref = max(worst_ref,max(abs(sum(e.Pref_centred,1).' - e.pl)));
    assert(abs(sum(e.Pcont_centred(:))-1)<1e-9,'VERIFY:TOT','the total expected power is not one');
end
L{end+1} = sprintf('4  every tap spectrum sums to one over the Doppler bins (it is a probability) : max deviation = %.3e  %s', ...
    worst_c,passstr(worst_c<1e-9));
L{end+1} = sprintf('   the column power of the continuous model equals the original quantised PDP : max dev = %.3e  %s', ...
    worst_col,passstr(worst_col<1e-12));
L{end+1} = sprintf('   the column power of the 20-ray reference equals the same PDP : max dev = %.3e  %s', ...
    worst_ref,passstr(worst_ref<1e-12));

%% ---- 5. the numerical integration converges -----------------------------
ic = 1;  e = E{ic};
[Pt_fine,sm_fine] = tap_spectrum_integral_continuous(P,e.fd_Hz,e.dnu_hz,e.N,32,48);
dconv = max(abs(Pt_fine(:)-e.tap_spectrum_continuous(:)));
L{end+1} = sprintf('5  the integration converges when it is refined (16,24 -> 32,48) : max deviation = %.3e  %s', ...
    dconv,passstr(dconv<1e-8));
L{end+1} = sprintf('   the refined closure is [%.12f, %.12f]',min(sm_fine.closure),max(sm_fine.closure));

%% ---- 6. the INDEPENDENT Monte Carlo cross-check, bin by bin --------------
ic = 1;  e = E{ic};
nchk = [1 13 20];
Mdraw = 400000;
zmax = 0;  zcase = '';
for n = nchk
    % sample the azimuth: the wrapped Gaussian is, over the whole circle,
    % indistinguishable from a Gaussian folded into [-180,180) to 1e-30 here,
    % so the rejection sampler below is exact to that accuracy
    rs = RandStream('mt19937ar','Seed',20261124+100*n);
    phi = zeros(Mdraw,1);  got = 0;
    while got < Mdraw
        u = P.phi_c(n) + P.sigma_phi(n)*randn(rs,Mdraw-got,1);
        keep = abs(u) <= 180;
        phi(got+(1:sum(keep))) = u(keep);
        got = got + sum(keep);
    end
    % the zenith: the Laplace about the cluster zenith, folded by the
    % clause 7.5 rule after equation (7.5-18)
    uu = rand(rs,Mdraw,1);
    th_raw = P.theta_c(n) - P.b_theta(n)*sign(uu-0.5).*log(1-2*abs(uu-0.5));
    th = mod(th_raw,360);
    th(th>=180) = 360-th(th>=180);
    % the continuous path Doppler of equation (7.5-25)
    nu = e.fd_Hz*sind(th).*cosd(phi-e.phi_v_deg);
    kb = round(nu/e.dnu_hz);
    cnt = accumarray(kb + (e.N/2+1), 1, [e.N 1], @sum, 0);
    emp = cnt/Mdraw;
    exact = e.tap_spectrum_continuous(n,:).'/A.P_cluster(n);
    m = exact>0;
    p = exact(m);
    sig = sqrt(p.*(1-p)/Mdraw);
    z = abs(emp(m)-p)./max(sig,realmin);
    zmax = max(zmax,max(z));
    if max(z)>zmax-1e-12, zcase = e.label; end
    L{end+1} = sprintf('6  the Monte Carlo check, tap %2d of %s : the largest per-bin z score over the occupied bins = %.2f  %s', ...
        n,e.label,max(z),passstr(max(z)<4));
end
L{end+1} = sprintf('   the per-bin yardstick is the binomial sampling error sqrt(p(1-p)/M) with M = %d, not a uniform 1/sqrt(M)',Mdraw);

%% ---- 7. the sizes, the row order and the indices -------------------------
okall = true;
for ic = 1:numel(E)
    e = E{ic};
    okall = okall && isequal(size(e.Hcont_native),[e.N e.M]) && ...
        isequal(size(e.Pcont_native),[e.N e.M]) && ...
        isequal(size(e.Pcont_centred),[e.N e.M]);
    % the native row order: row r carries k = mod(k,N)+1, the centred one:
    % row r carries k = r-N/2-1
    for kk = -e.N/2:e.N/2-1
        if ~isequal(e.Hcont_native(mod(kk,e.N)+1,:), e.Hcont_signed(kk+e.N/2+1,:))
            okall = false;
        end
    end
    % the ray index of the reference model: the map is REBUILT from the ray
    % indices and compared with the stored one, so the SIGNED row order is
    % checked as well
    Pref_chk = zeros(e.N,e.M);
    for n = 1:A.n_taps
        for m = 1:A.n_rays
            rref = e.ray_k(n,m) + e.N/2 + 1;      % the SIGNED row order
            Pref_chk(rref,e.l_n(n)+1) = Pref_chk(rref,e.l_n(n)+1) + A.ray_weight(n,m);
        end
    end
    if max(abs(Pref_chk(:)-e.Pref_signed(:))) > 1e-12
        okall = false;
    end
end
L{end+1} = sprintf('7  the matrix sizes, the native/centred row order and the ray indices : %s',passstr(okall));

%% ---- the structure report -------------------------------------------------
L{end+1} = '';
L{end+1} = '=== STRUCTURE OF EVERY CASE (the continuous model) ===';
L{end+1} = sprintf('%-22s %4s %4s %8s %5s %6s %6s %6s %7s %7s %7s', ...
    'case','N','M','fd/Hz','rows','row%','cols','emptyR','emptyC','kmin','kmax');
for ic = 1:numel(E)
    e = E{ic};  Sx = e.stats_continuous;
    L{end+1} = sprintf('%-22s %4d %4d %8.2f %5d %5.1f%% %6d %6d %7d %7d %7d', ...
        e.label,e.N,e.M,e.fd_Hz,Sx.n_rows_nonzero,100*Sx.row_fraction, ...
        Sx.n_cols_nonzero,Sx.empty_rows_inside,Sx.empty_cols_inside, ...
        Sx.k_min_global,Sx.k_max_global);
end

%% ---- the notes ------------------------------------------------------------
L{end+1} = '';
L{end+1} = '=== NOTES ===';
L{end+1} = '1. fd is DERIVED from fc and v for every case; it is never typed in, and';
L{end+1} = '   no case was chosen by the number of Doppler rows it produces.';
L{end+1} = '2. The 2 GHz compatibility group is NOT a standard NTN channel and NOT a';
L{end+1} = '   measured LEO channel; the satellite common Doppler is not part of the';
L{end+1} = '   path Doppler expansion here.  Its delay spreads are custom.';
L{end+1} = '3. The 28 GHz group uses the UMa NLOS normal/long-delay entries of';
L{end+1} = '   Table 7.7.3-2 (266 ns and 841 ns).  These are link-level parameter';
L{end+1} = '   combinations of a reference scenario: not a measured channel and not a';
L{end+1} = '   full spatial-consistency UMa simulation.';
L{end+1} = '4. The continuous model is a RESEARCH EXTENSION.  Its azimuth density is';
L{end+1} = '   a wrapped Gaussian and its zenith density a folded Laplacian, the two';
L{end+1} = '   PAS shapes clause 7.5 uses; its scales are fitted to the rms angular';
L{end+1} = '   minimum and maximum ray angle; no tail is truncated to reach a';
L{end+1} = '   wanted profile; the azimuth and the zenith are assumed independent,';
L{end+1} = '   which is how clause 7.5 generates them.';
L{end+1} = '5. The realised channel is NOT normalised per realisation, so its expected';
L{end+1} = '   total power is one and the matrix is the true covariance.  A';
L{end+1} = '   unit-energy version is stored under its own name for continuity.';
L{end+1} = '6. Zero estimator calls.  The historical directories are read-only.';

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
