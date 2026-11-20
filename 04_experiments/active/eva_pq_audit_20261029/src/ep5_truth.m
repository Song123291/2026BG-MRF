function h = ep5_truth(pg, coeff, k_list, ns)
% EP5_TRUTH -- physical (lag, Doppler) channel coefficients of the EVA channel.
%
%   pg     : ns x nPath   time-varying path gains, sampled at the OUTPUT time
%   coeff  : nPath x nf   MathWorks fractional-delay FIR taps (lag = tap-1)
%   k_list : Doppler bins; frequency of bin k is k/ns cycles/sample
%   h      : numel(k_list) x nf matrix, ROWS = Doppler k, COLS = lag l (0..nf-1)
%
% The physical channel is  y[n] = sum_l ghat_l[n] * x[n-l]  with
%   ghat_l[n] = sum_i pg[n,i] * coeff(i,l+1)
% (the gain multiplies the FILTERED signal, so the FIR tap index -- not the
% path index -- is the lag).  Expanding ghat_l in the exact frame DFT gives
%   h[k,l] = (1/ns) sum_n ghat_l[n] exp(-j2*pi*k*n/ns)
% and therefore  y[n] = sum_k sum_l h[k,l] * x[n-l] * exp(j2*pi*k*n/ns),
% i.e. the (lag, Doppler) coefficients are the OTFS delay-Doppler channel.
%
% LAYOUT CONTRACT: h(k_idx, l+1).  The returned VECTOR is flattened with the
% LAG axis fastest, i.e. q = (k_idx-1)*L_grid + l_idx -- exactly the column
% order of ep5_dict (meshgrid with k slow, l fast) and the frozen
% production's cand_grid_local order.  Keep the two in step.
%
% The layout is the frozen production's: the fast axis is the LAG axis and
% the slow one the DOPPLER axis, so the frozen arms' flat couplings act
% along the Doppler axis here exactly as they do there (production:
% cand_l has 6 values and cand_k 17; nD = nL = 6 = the lag count).
% See PROTOCOL/GEOMETRY_ZH.md.
%
% 2026-10-29
g = pg * coeff;                         % ns x nf  : per-lag gain (correct pairing)
G = fft(g, [], 1)/ns;                  % exact DFT over the frame
nf = size(g,2);
h = complex(zeros(numel(k_list), nf));
for i = 1:numel(k_list)
    h(i,:) = G(mod(k_list(i), ns)+1, :);
end
% flatten with the lag axis fastest (the registered node order)
h = reshape(h.', [], 1);
end
