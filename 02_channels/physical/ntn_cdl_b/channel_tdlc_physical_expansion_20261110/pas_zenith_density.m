function p = pas_zenith_density(theta_deg, centre_deg, b_deg)
% PAS_ZENITH_DENSITY  THE CONTINUOUS ZENITH (ELEVATION) DENSITY OF A TAP.
%
% THE SHAPE IS THE LAPLACIAN OF CLAUSE 7.5, EQUATIONS (7.5-14) AND (7.5-16),
% ABOUT THE CLUSTER ZENITH:
%     L(theta) = (1/(2b)) exp(-|theta - theta_c| / b)
%
% THE ZENITH IS AN ANGLE OF [0,180] DEGREES, SO THE DENSITY IS THE LAPLACIAN
% **TRUNCATED TO [0,180] AND RENORMALISED**.  THE NORMALISING CONSTANT IS
% EXACT:
%     Z = 1 - (1/2) exp(-theta_c/b) - (1/2) exp(-(180-theta_c)/b)
%
% THE REFLECTION RULE OF CLAUSE 7.5 (AFTER EQUATION (7.5-18)) IS NOT USED
% HERE: THAT RULE GOVERNS THE OFFSET OF A RAY ANGLE FROM ITS CLUSTER ANGLE,
% WHEREAS THIS DENSITY IS A CONTINUOUS DISTRIBUTION ABOUT THE CLUSTER ANGLE
% ITSELF.  REFLECTING IT WOULD MOVE THE MEAN OF THE DISTRIBUTION BY UP TO
% 100 DEGREES, WHICH THE NUMERICAL AUDIT WOULD SHOW.
%
% theta_deg  the angles (a vector is allowed), in DEGREES.
% centre_deg the cluster zenith, in DEGREES.
% b_deg     the scale of the Laplacian, in DEGREES.

if b_deg <= 0
    error('PAS:ZEN:B','the Laplacian scale must be positive');
end
Z = 1 - 0.5*exp(-centre_deg/b_deg) - 0.5*exp(-(180-centre_deg)/b_deg);
Z = max(Z,1e-12);
t = theta_deg(:);
p = exp(-abs(t-centre_deg)/b_deg)/(2*b_deg*Z);
end
