function L = ep5_link(C, Xdd, chanSeed)
% EP5_LINK -- physical EVA channel + CP-OTFS transmit/receive chain.
%
%   Xdd : N x M transmit delay-Doppler grid (dim1 = delay, dim2 = doppler)
%   chanSeed : channel random seed
%
% Returns the physical receive waveform, the per-path LTV gains, the
% MathWorks fractional-delay FIR coefficients, the time-domain channel
% impulse g[n,path], and the noise-free received DD grid.
%
% Physical reconstruction check (task section A): MATLAB documents
%   chan(x) == sum_i pathGain_i .* filter(coeff_i, 1, x)
% and this identity is verified here on every call (rel. error < 1e-9).
%
% 2026-10-29
assert(isequal(size(Xdd), [C.N C.M]), 'EP5:XDD_DIM');

chan = comm.RayleighChannel( ...
    'SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', C.fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream', 'mt19937ar with seed', ...
    'Seed', chanSeed);

tx = ep5_otfs_tx(Xdd, C);
[yPhys, pathGains] = chan(tx);
coeff = info(chan).ChannelFilterCoefficients;   % nPath x FIR length

nPath = numel(C.path_delay_ns);
assert(size(pathGains,1) == C.ns && size(pathGains,2) == nPath, 'EP5:PATH_GAINS');
assert(size(coeff,1) == nPath, 'EP5:FIR_SHAPE');
% CP must cover the last supported tap of the fractional-delay FIR.
assert(size(coeff,2)-1 <= C.cp, 'EP5:CP_SHORT', ...
    'CP %d does not cover FIR length %d', C.cp, size(coeff,2));

% Independent reconstruction of the physical output from the tap model.
yRecon = complex(zeros(C.ns,1));
for il = 1:nPath
    xi = filter(coeff(il,:), 1, tx);
    xi = xi(1:C.ns);
    yRecon = yRecon + pathGains(:,il).*xi;
end
phys_recon_err = norm(yPhys-yRecon)/max(norm(yPhys),eps);
assert(phys_recon_err < 1e-9, 'EP5:PHYSICAL_RECON', ...
    'physical reconstruction mismatch %.3e', phys_recon_err);

% time-domain impulse of each path: g[n,path] = pathGain[n,path] * coeff[path,n]
g = complex(zeros(C.ns, nPath));
nf = size(coeff, 2);
for il = 1:nPath
    g(1:nf, il) = pathGains(1:nf, il).*coeff(il,:).';
end

Ydd = ep5_otfs_rx(yPhys, C);

L = struct('tx', tx, 'yPhys', yPhys, 'pathGains', pathGains, 'coeff', coeff, ...
    'g', g, 'Ydd', Ydd, 'ns', C.ns, 'nl', nPath, 'chan', chan, ...
    'phys_recon_err', phys_recon_err, 'chanSeed', chanSeed);
end
