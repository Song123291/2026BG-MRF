function CASE = eva_pq_case(C,G,channelSeed,snr_dB,noiseSeed)
% True 3GPP-EVA delay/PDP, classical Jakes Doppler, actual MATLAB channel.
% Exact sampled channel is reconstructed from path gains + MathWorks FIRs.
% h := truncated Fourier coefficients of the time-varying sample taps.
% This is NOT the 9-path physical gain vector and may be approximately dense.
chan = comm.RayleighChannel( ...
    'SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', C.fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream', 'mt19937ar with seed', ...
    'Seed', channelSeed);
[yPhys, pathGains] = chan(G.tx);
channelInfo = info(chan);
coeff = channelInfo.ChannelFilterCoefficients; % nPath x FIR length
assert(size(pathGains,1)==numel(G.tx) && ...
       size(pathGains,2)==numel(C.path_delay_ns), 'EVA:PATH_GAINS');
assert(size(coeff,1)==numel(C.path_delay_ns), 'EVA:FIR_SHAPE');
% CP must cover fractional-delay FIR's last supported tap, not just max delay.
assert(size(coeff,2)-1 <= C.cp, 'EVA:CP_SHORT', ...
    'Increase C.cp to >= length(ChannelFilterCoefficients)-1');
% MATLAB docs reproduce chan output exactly by sum(pathGain.*filter(coeff,x)).
g = pathGains * coeff; % physical sample-time impulse g[n,l], each l integer lag
ns = size(g,1); nl = size(g,2);
yRecon = complex(zeros(ns,1));
for il=1:nl
    lag=il-1;
    if lag<ns
        yRecon(lag+1:end) = yRecon(lag+1:end) + ...
            g(lag+1:end,il).*G.tx(1:end-lag);
    end
end
physical_reconstruction_error = norm(yPhys-yRecon)/max(norm(yPhys),eps);
assert(physical_reconstruction_error < 1e-7, 'EVA:PHYSICAL_RECON', ...
    'Physical channel reconstruction mismatch: %.3e',physical_reconstruction_error);
% Time Fourier expansion: g_l[n] = sum_k h[k,l] exp(j2*pi*k*n/ns).
allh = fft(g, [], 1)/ns;
h = complex(zeros(G.Q,1));
for q=1:G.Q
    lag = G.cl(q)+1;
    if lag<=nl
        h(q)=allh(mod(G.ck(q),ns)+1, lag);
    end
end
window_energy = sum(abs(h).^2)/max(sum(abs(allh(:)).^2),eps);
Ydd = eva_pq_otfs_rx(yPhys,C);
yClean=Ydd(G.obsIndex);
yLinear=G.A*h;
model_resid = norm(yClean-yLinear)/max(norm(yClean),eps);
% Noise is added in TIME domain, then transformed through actual CP-OTFS RX.
% Unitary Doppler FFT: observed noise variance is the same sigma2.
sigma2 = C.pilot_symbol_power*10^(-snr_dB/10); % fixed noise across fades
assert(sigma2 > 0 && isfinite(sigma2));
rsNoise = RandStream('mt19937ar','Seed',noiseSeed);
wWave = sqrt(sigma2/2)*(randn(rsNoise,ns,1)+1i*randn(rsNoise,ns,1));
yNoisyDD = eva_pq_otfs_rx(yPhys+wWave,C);
y = yNoisyDD(G.obsIndex);
CASE = struct('Y',y,'A',G.A,'sigma2',sigma2, ...
    'truth',struct('h',h,'h2',sum(abs(h).^2)), ...
    'diag',struct('window_energy',window_energy, 'model_resid',model_resid, ...
        'physical_reconstruction_error',physical_reconstruction_error, ...
        'filter_length',nl,'P',G.P,'Q',G.Q,'snr_dB',snr_dB, ...
        'seed',channelSeed,'noise_seed',noiseSeed, ...
        'measured_obs_snr_dB',10*log10(mean(abs(yClean).^2)/sigma2)));
end
