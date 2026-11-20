function db = algo_nmse(h_true, h_hat)
% ALGO_NMSE -- THE NMSE IN dB AND IN LINEAR SCALE.
%
% IDENTITY: BGMRF_ALGO_PACKAGE_20261113
%
%   db = 10*log10( ||h_true - h_hat||^2 / ||h_true||^2 )
%
% THE CONVENTION IS THE STANDARD ONE (THE ERROR ENERGY OVER THE SIGNAL
% ENERGY). A VALUE OF 0 dB MEANS A PERFECT ESTIMATE; NEGATIVE VALUES MEAN
% THE ESTIMATE IS WORSE THAN THE ZERO VECTOR.
%
% THE TRUTH IS NEVER PASSED TO AN ESTIMATOR -- IT IS ONLY USED HERE, BY THE
% CALLER, FOR SCORING.

h_true = h_true(:); h_hat = h_hat(:);
if numel(h_true) ~= numel(h_hat)
    error('PKG:NMSE_DIM', 'the truth has %d entries and the estimate %d', ...
        numel(h_true), numel(h_hat));
end
den = sum(abs(h_true).^2);
if den <= 0
    db = NaN;
else
    lin = sum(abs(h_true - h_hat).^2) / den;
    db = 10 * log10(max(lin, realmin));
end
db = db;
end
