function P = angle_pas_continuous(A)
% ANGLE_PAS_CONTINUOUS  THE CONTINUOUS ANGULAR POWER DISTRIBUTION OF EVERY TAP.
%
% THIS IS THE CONTINUOUS MODEL OF THIS ROUND AND IS SEPARATELY NAMED:
%   "TDL-C power delay profile with a literature-supported continuous PAS,
%    integer DD extension".
% IT IS NOT the standard 20-ray model, which is kept as the reference group.
%
% THE PAS SHAPES ARE THE ONES CLAUSE 7.5 ITSELF USES:
%   AZIMUTH : a WRAPPED GAUSSIAN about the cluster azimuth
%             (clause 7.5, equations (7.5-11)/(7.5-13); the note in clause
%             7.5 states that the composite azimuth PAS is a wrapped
%             Gaussian).  The azimuth is wrapped into [-180,180).
%   ZENITH  : a LAPLACIAN about the cluster zenith (clause 7.5, equations
%             (7.5-14)/(7.5-16)/(7.5-18); the note in clause 7.5 states
%             that the ZOD/ZOA distributions are modelled by a Laplacian).
%             The zenith is TRUNCATED TO [0,180] AND RENORMALISED, because
%             the zenith is an angle of [0,180] degrees.  THE REFLECTION RULE
%             OF CLAUSE 7.5 (AFTER EQUATION (7.5-18)) GOVERNS THE OFFSET OF
%             A RAY ANGLE FROM ITS CLUSTER ANGLE AND IS NOT USED FOR THIS
%             CONTINUOUS DISTRIBUTION: REFLECTING IT WOULD MOVE THE MEAN OF
%             THE DISTRIBUTION BY UP TO 100 DEGREES.
%
% MEASURE AND UNIT: the densities are with respect to dphi and dtheta IN
% DEGREES, so their unit is 1/degree, and each integrates to one over its
% own support (the azimuth circle and [0,180]).
%
% THE SCALES ARE NOT CHOSEN: for every cluster the rms angular spread of its
% OWN 20 standard rays is measured (about the cluster angle), and the
% continuous model is scaled to REPRODUCE that rms spread.  The minimum and
% the maximum ray angle are NOT used as a physical boundary, and no tail is
% truncated to reach a wanted profile.
%
% INDEPENDENCE: the azimuth and the zenith are assumed INDEPENDENT, which is
% how clause 7.5 generates them (separate draws in (7.5-11) and (7.5-16)).
% This is registered as an explicit modelling assumption.

if nargin < 1 || isempty(A), error('EXP:PAS:ARGS','the ray-angle structure is required'); end

ncl = A.n_taps;
phi_c = A.clusters.aoa_deg(:);          % the cluster azimuth, degrees
theta_c = A.clusters.zoa_deg(:);        % the cluster zenith, degrees

% ---- the target rms spreads, measured on the 20 standard rays -------------
target_rms_phi = zeros(ncl,1);
target_rms_theta = zeros(ncl,1);
for n = 1:ncl
    dphi = mod(A.aoa_deg(n,:) - phi_c(n) + 180, 360) - 180;
    target_rms_phi(n) = sqrt(mean(dphi.^2));
    target_rms_theta(n) = sqrt(mean((A.zoa_deg(n,:) - theta_c(n)).^2));
end

% ---- the azimuth scale: the wrapped Gaussian -------------------------------
% For a Gaussian the rms spread is the standard deviation.  The wrapping can
% change it when the cluster azimuth sits near +/-180, so the scale is then
% refined by a fixed-point iteration against the NUMERICAL recomputation.
sigma_phi = target_rms_phi;
for it = 1:15
    for n = 1:ncl
        r = local_rms_azimuth(phi_c(n), sigma_phi(n));
        sigma_phi(n) = sigma_phi(n)*target_rms_phi(n)/max(r,1e-12);
    end
end

% ---- the zenith scale: the folded Laplacian --------------------------------
% The rms spread of the folded Laplacian is a monotone increasing function of
% b, so the scale is found by BISECTION, which cannot run away.
b_theta = target_rms_theta/sqrt(2);
for n = 1:ncl
    blo = 1e-3;  bhi = 200;
    for it = 1:60
        bm = (blo+bhi)/2;
        r = local_rms_zenith(theta_c(n), bm);
        if r < target_rms_theta(n), blo = bm; else, bhi = bm; end
    end
    b_theta(n) = (blo+bhi)/2;
end

% ---- the numerical audit of the continuous model --------------------------
actual_rms_phi = zeros(ncl,1);
actual_rms_theta = zeros(ncl,1);
actual_mean_phi = zeros(ncl,1);       % the circular mean, degrees
actual_mean_theta = zeros(ncl,1);
norm_phi = zeros(ncl,1);
norm_theta = zeros(ncl,1);
for n = 1:ncl
    [m,s,nrm] = local_azimuth_stats(phi_c(n), sigma_phi(n));
    actual_mean_phi(n) = m;
    actual_rms_phi(n) = s;
    norm_phi(n) = nrm;
    [m,s,nrm] = local_zenith_stats(theta_c(n), b_theta(n));
    actual_mean_theta(n) = m;
    actual_rms_theta(n) = s;
    norm_theta(n) = nrm;
end

P = struct();
P.phi_c = phi_c;
P.theta_c = theta_c;
P.sigma_phi = sigma_phi;
P.b_theta = b_theta;
P.target_rms_phi = target_rms_phi;
P.target_rms_theta = target_rms_theta;
P.audit = struct('sigma_phi',sigma_phi,'b_theta',b_theta, ...
    'target_rms_phi',target_rms_phi,'target_rms_theta',target_rms_theta, ...
    'actual_rms_phi',actual_rms_phi,'actual_rms_theta',actual_rms_theta, ...
    'actual_mean_phi',actual_mean_phi,'actual_mean_theta',actual_mean_theta, ...
    'norm_phi',norm_phi,'norm_theta',norm_theta);
P.azimuth_model = 'wrapped Gaussian about the cluster azimuth, clause 7.5 (7.5-11)/(7.5-13)';
P.zenith_model  = 'Laplacian about the cluster zenith, TRUNCATED to [0,180] and renormalised (pas_zenith_density.m)';
P.measure = 'dphi and dtheta in DEGREES; the densities have the unit 1/degree and integrate to one';
P.independence = 'the azimuth and the zenith are INDEPENDENT (an explicit modelling assumption, as in clause 7.5)';
P.name = 'TDL-C power delay profile with a literature-supported continuous PAS, integer DD extension';
end

% ===========================================================================
function p = local_wrapped_normal(u_deg, sigma_deg)
% THE WRAPPED GAUSSIAN DENSITY ABOUT 0, w.r.t. dphi IN DEGREES.
% (u_deg IS THE OFFSET FROM THE CLUSTER AZIMUTH.)
u_deg = u_deg(:);
J = 8;
acc = zeros(size(u_deg));
for j = -J:J
    acc = acc + exp(-((u_deg + 360*j).^2)/(2*sigma_deg^2));
end
p = acc/(sigma_deg*sqrt(2*pi));
end

% ===========================================================================
function p = local_folded_laplace(theta_deg, centre_deg, b_deg)
% THE TRUNCATED, RENORMALISED LAPLACIAN OF pas_zenith_density.m, THE SAME
% DENSITY THAT THE ANGLE AUDIT USES.
p = pas_zenith_density(theta_deg,centre_deg,b_deg);
end

% ===========================================================================
function [m,s,nrm] = local_azimuth_stats(centre_deg, sigma_deg)
% THE CIRCULAR MEAN, THE RMS SPREAD ABOUT THE CENTRE AND THE NORMALISATION
% OF THE WRAPPED GAUSSIAN, ALL BY NUMERICAL RECOMPUTATION.
% THE INTEGRAL VARIABLE IS THE OFFSET u = phi - centre, SO THE DENSITY IS
% THE WRAPPED GAUSSIAN ABOUT ZERO AND IT NORMALISES TO ONE.
% THE INTERVAL IS SPLIT AROUND THE PEAK, BECAUSE A 15 DEGREE WIDE PEAK
% INSIDE A 360 DEGREE INTERVAL IS MISSED BY A COARSE QUADRATURE.
% THIS RECOMPUTATION IS INDEPENDENT OF THE CUMULATIVE TABLE THAT THE
% DOPPLER INTEGRAL USES, SO THE TWO CROSS-CHECK EACH OTHER.
cuts = unique([-180 -3*sigma_deg -sigma_deg 0 sigma_deg 3*sigma_deg 180]);
cuts = cuts(cuts>=-180 & cuts<=180);
u = [];  w = [];
for q = 1:numel(cuts)-1
    [x,ww] = gauss_legendre(24,cuts(q),cuts(q+1));
    u = [u; x]; %#ok<AGROW>
    w = [w; ww.*local_wrapped_normal(x,sigma_deg)]; %#ok<AGROW>
end
tot = sum(w);
d = mod(u+180,360)-180;                % the offset on the circle
m = centre_deg + sum(w.*d)/tot;
s = sqrt(sum(w.*(d.^2))/tot);
nrm = tot;
end

% ===========================================================================
function [m,s,nrm] = local_zenith_stats(centre_deg, b_deg)
% THE ZENITH INTERVAL IS SPLIT AT THE FOLDING POINTS, WHERE THE FOLDED
% LAPLACIAN IS NOT SMOOTH, AND EVERY PIECE IS QUADRATURED ON ITS OWN.
cuts = [0 centre_deg 180-centre_deg 180];
cuts = unique(cuts(cuts>=0 & cuts<=180));
th = [];  w = [];
for q = 1:numel(cuts)-1
    [x,ww] = gauss_legendre(24,cuts(q),cuts(q+1));
    th = [th; x]; %#ok<AGROW>
    w  = [w;  ww.*local_folded_laplace(x,centre_deg,b_deg)]; %#ok<AGROW>
end
tot = sum(w);
d = th-centre_deg;
% THE MEAN IS AN ABSOLUTE ANGLE, LIKE THE AZIMUTH ONE
m = centre_deg + sum(w.*d)/tot;
s = sqrt(sum(w.*(d.^2))/tot);
nrm = tot;
end

% ===========================================================================
function r = local_rms_azimuth(centre_deg, sigma_deg)
[~,r,~] = local_azimuth_stats(centre_deg, sigma_deg);
end

function r = local_rms_zenith(centre_deg, b_deg)
[~,r,~] = local_zenith_stats(centre_deg, b_deg);
end
