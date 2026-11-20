function E = build_expansion_case(A, P, cfg, N, M, Z)
% BUILD_EXPANSION_CASE  ONE CASE OF THE PHYSICAL EXPANSION ROUND.
%
% TWO MODELS ARE BUILT FROM THE SAME PHYSICAL GEOMETRY:
%   CONTINUOUS : "TDL-C power delay profile with a literature-supported
%                 continuous PAS, integer DD extension" - the Doppler
%                 spectrum of every tap is the integral of its continuous
%                 angular power distribution over the integer Doppler
%                 intervals.
%   REFERENCE  : the STANDARD 20-RAY PROGRAMME of clause 7.7.1, each ray
%                 placed on ONE integer Doppler bin, which is the standard
%                 integer delay-Doppler approximation.
%
% THE DELAY AXIS IS THE ORIGINAL TDL-C ONE IN BOTH MODELS: the 24 taps of
% Table 7.7.2-3, scaled to the case's DS by equation (7.7-1) and rounded
% to the delay cell, with the colliding tap powers added.
%
% THE POWER CONVENTION: THE REALISED COMPLEX CHANNEL IS **NOT** NORMALISED
% PER REALISATION, SO ITS EXPECTED TOTAL POWER IS ONE AND THE MATRIX IS THE
% TRUE COVARIANCE.  A UNIT-ENERGY VERSION IS ALSO STORED, UNDER ITS OWN
% NAME, FOR CONTINUITY WITH THE EARLIER ROUNDS.
%
% Z  the shared complex Gaussian field of this grid size, so that every case
%    on the same grid is driven by the SAME underlying random numbers.

c0 = 299792458;
M = M;  N = N;
df = 15e3;
dtau = 1/(M*df);            % seconds
dtau_ns = dtau*1e9;
dnu = df/N;
fd = cfg.fc_Hz*(cfg.v_kmh/3.6)/c0;

% ---- the delay axis: the original TDL-C quantisation --------------------
tau_ns = A.tau_norm*cfg.ds_ns;              % clause 7.7.3, equation (7.7-1)
l_n = round(tau_ns/dtau_ns);
delay_err_ns = tau_ns - l_n*dtau_ns;
assert(all(all(l_n>=0 & l_n<M)),'EXP:CASE:L','a delay cell left the grid');
pl = accumarray(l_n+1, A.P_cluster, [M 1], @sum, 0);

% the RMS delay spread before and after the quantisation
mean_tau = sum(A.P_cluster.*tau_ns);
rms_pre = sqrt(sum(A.P_cluster.*(tau_ns-mean_tau).^2));
q_tau = l_n*dtau_ns;
mean_q = sum(A.P_cluster.*q_tau);
rms_post = sqrt(sum(A.P_cluster.*(q_tau-mean_q).^2));

% =================== MODEL 1 : the continuous PAS ==========================
[Ptap, smeta] = tap_spectrum_integral_continuous(P, fd, dnu, N, 16, 24);
% THE INTEGRAL OF A TAP'S ANGULAR DENSITY OVER THE DOPPLER BINS IS A
% PROBABILITY (ITS SUM OVER THE BINS IS ONE), SO THE TAP POWER IS APPLIED
% HERE.  THE COLUMN SUM IS THEREFORE THE ORIGINAL QUANTISED PDP.
Pcont_signed = zeros(N,M);
for n = 1:A.n_taps
    Pcont_signed(:,l_n(n)+1) = Pcont_signed(:,l_n(n)+1) + A.P_cluster(n)*Ptap(n,:).';
end
assert(abs(sum(Pcont_signed(:))-1)<1e-8,'EXP:CASE:PC','the continuous expected power is not one');

% =================== MODEL 2 : the standard 20-ray reference ===============
% THE RAY ARRAYS ARE KEPT 24 x 20, SO THAT k_ray(n,m) ADDRESSES THE RIGHT
% RAY: A COLUMN VECTOR WOULD BE ADDRESSED LINEARLY AND WOULD PICK THE WRONG
% ELEMENT.
nu_ray = fd*sind(A.zoa_deg).*cosd(A.aoa_deg-cfg.phi_v_deg);
k_ray = round(nu_ray/dnu);
assert(max(abs(k_ray(:)))<=N/2,'EXP:CASE:KR','a ray Doppler bin left the grid');
Pref_signed = zeros(N,M);
for n = 1:A.n_taps
    for m = 1:A.n_rays
        r = mod(k_ray(n,m),N)+1;            % the NATIVE row order
        c = l_n(n)+1;
        Pref_signed(r,c) = Pref_signed(r,c) + A.ray_weight(n,m);
    end
end
Pref_signed = ifftshift(Pref_signed,1);      % into the SIGNED row order
assert(abs(sum(Pref_signed(:))-1)<1e-12,'EXP:CASE:PR','the reference expected power is not one');

% =================== the realisations =====================================
% THE SAME COMPLEX GAUSSIAN FIELD FOR BOTH MODELS AND FOR EVERY CASE.
Hc = sqrt(Pcont_signed/2).*Z;
Hr = sqrt(Pref_signed/2).*Z;

E = struct();
E.label = cfg.label;
E.group = cfg.group;
E.fc_Hz = cfg.fc_Hz;
E.v_kmh = cfg.v_kmh;
E.ds_ns = cfg.ds_ns;
E.fd_Hz = fd;
E.M = M;  E.N = N;
E.df_hz = df;
E.dtau_ns = dtau_ns;
E.dnu_hz = dnu;
E.phi_v_deg = cfg.phi_v_deg;
E.theta_v_deg = cfg.theta_v_deg;
E.grid = cfg.grid;
E.source = cfg.source;

E.l_n = l_n;
E.tau_ns = tau_ns;
E.delay_err_ns = delay_err_ns;
E.pl = pl;                        % the quantised power delay profile
E.rms_ds_pre_ns = rms_pre;
E.rms_ds_post_ns = rms_post;
E.max_delay_pre_ns = max(tau_ns);
E.max_delay_post_ns = max(q_tau);

% the expected powers, in the SIGNED (centred) row order and in the NATIVE one
E.Pcont_signed = Pcont_signed;
E.Pcont_centred = Pcont_signed;
E.Pcont_native = ifftshift(Pcont_signed,1);
E.Pref_signed = Pref_signed;
E.Pref_centred = Pref_signed;
E.Pref_native = ifftshift(Pref_signed,1);

% the realised channels: NOT normalised per realisation
E.Hcont_signed = Hc;
E.Hcont_native = ifftshift(Hc,1);
E.Href_signed = Hr;
E.Href_native = ifftshift(Hr,1);
% the unit-energy versions, UNDER THEIR OWN NAMES
E.Hcont_unit_energy = E.Hcont_native/sqrt(sum(abs(E.Hcont_native(:)).^2));
E.Href_unit_energy = E.Href_native/sqrt(sum(abs(E.Href_native(:)).^2));

E.tap_spectrum_continuous = Ptap;
E.spectrum_meta = smeta;
E.ray_nu_hz = nu_ray;
E.ray_k = k_ray;
E.expected_total_power = sum(Pcont_signed(:));
E.realised_energy_continuous = sum(abs(Hc(:)).^2);
E.realised_energy_reference = sum(abs(Hr(:)).^2);
end
