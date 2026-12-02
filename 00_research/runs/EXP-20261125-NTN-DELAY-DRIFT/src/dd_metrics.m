% identity_group: STAT

function m = dd_metrics(y_true, y_pred, C, guard)
%DD_METRICS  The error metrics of the round.
%   m = dd_metrics(y_true, y_pred, C, guard)
%
%   y_true, y_pred : the received waveforms under the same compensation
%                    operator, over the useful part of the frame.
%   guard          : the number of samples excluded at each end (the CP /
%                    truncation / filter-transient boundary region).
%
%   REPORTED:
%     rel_err_full   : ||y_pred - y_true|| / ||y_true|| over the WHOLE
%                       observation window.
%     rel_err_guard  : the same over the window with the first and last
%                       `guard` samples removed, so that a boundary
%                       transient cannot masquerade as a drift effect.
%     rel_err_energy : the ratio of the error energy to the signal energy
%                       (the square of rel_err_full).
%
%   The guard version is the one that answers "is this a DRIFT effect or a
%   BOUNDARY effect"; both are reported, never only one.

if nargin < 4 || isempty(guard), guard = 0; end

if numel(y_true) ~= numel(y_pred)
    error('DD:METRIC:LEN', 'y_true has %d samples, y_pred has %d.', ...
        numel(y_true), numel(y_pred));
end

L = numel(y_true);
g = min(guard, floor((L-1)/2));

m = struct();
m.n = L;
m.guard = g;

e_all = y_pred - y_true;
m.rel_err_full = norm(e_all) / max(norm(y_true), eps);
m.rel_err_energy = sum(abs(e_all).^2) / max(sum(abs(y_true).^2), eps);
m.snr_err_db = 10*log10(max(sum(abs(y_true).^2), eps) / max(sum(abs(e_all).^2), eps));

if g > 0
    ig = (g+1):(L-g);
    e_g = e_all(ig);
    m.rel_err_guard = norm(e_g) / max(norm(y_true(ig)), eps);
    m.rel_err_energy_guard = sum(abs(e_g).^2) / max(sum(abs(y_true(ig)).^2), eps);
    m.snr_err_guard_db = 10*log10(max(sum(abs(y_true(ig)).^2), eps) / max(sum(abs(e_g).^2), eps));
else
    m.rel_err_guard = m.rel_err_full;
    m.rel_err_energy_guard = m.rel_err_energy;
    m.snr_err_guard_db = m.snr_err_db;
end

m.n_nonfinite = sum(~isfinite(real(y_pred)) | ~isfinite(imag(y_pred)));
m.y_energy = sum(abs(y_true).^2);
end
