% identity_group: EST

function [tx, tx_imp, info] = dd_make_waveform(Cv, seed)
%DD_MAKE_WAVEFORM  The transmitted waveforms of the round.
%   [tx, tx_imp, info] = dd_make_waveform(Cv, seed)
%
%   tx      : the OTFS waveform of a seeded QPSK training grid, WITH the
%             cyclic prefix (the upstream modulator, read-only; its
%             SECOND output is the frame including the CP).
%             This is the BROADBAND signal whose propagation the impact
%             experiment measures: a delay drift moves the whole
%             spectrum, so a broadband probe is the right observable.
%   tx_imp  : the OTFS waveform of the delay-axis pilot (X = ones), whose
%             waveform is a time impulse. Its propagation IS the channel
%             operator's impulse response, which gives the operator error
%             on a probe that is INDEPENDENT of the observation.
%   info    : the generator parameters, for the record.

M = Cv.waveform.M;
N = Cv.waveform.N;

rsq = RandStream('mt19937ar', 'Seed', seed);
X = (2*rand(rsq, N, M) - 1) + 1j*(2*rand(rsq, N, M) - 1);
X = X / sqrt(mean(abs(X(:)).^2));
[~, tx] = ns_otfs_mod(X, Cv);

Ximp = ones(N, M);
[~, tx_imp] = ns_otfs_mod(Ximp, Cv);

info = struct();
info.seed = seed;
info.M = M;
info.N = N;
info.n_tx = numel(tx);
info.n_tx_imp = numel(tx_imp);
info.cp_samples = Cv.waveform.cp_samples;
info.tx_energy = sum(abs(tx).^2);
info.tx_rms = sqrt(mean(abs(tx).^2));
info.tx_imp_energy = sum(abs(tx_imp).^2);
end
