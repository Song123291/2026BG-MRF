function ep5_diag5()
% EP5_DIAG5 -- bisect the model-closure failure with controlled channels.
%
% T1  TI channel (fd = 0), CP = 24          -- isolates the algebra/indexing
% T2  TI channel,        CP = 0
% T3  single path (delay 0), CP = 0         -- analytic reference
% T4  LTV Jakes,         CP = 0
% T5  LTV Jakes,         CP = 24
%
% For each: residual power, coherence |<y,Ah>|^2/(||y||^2||Ah||^2), and the
% optimum scalar gain.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C0 = ep5_config();

cases = { ...
    'T1 TI  cp24', 0,    0,   true; ...
    'T2 TI  cp0',  0,    0,   false; ...
    'T3 1path cp0',0,   1,   false; ...
    'T4 JAK cp0',  C0.fd,0,   false; ...
    'T5 JAK cp24', C0.fd,0,   true };

for c = 1:size(cases,1)
    tag = cases{c,1}; fd = cases{c,2}; npath = cases{c,3}; usecp = cases{c,4};
    C = C0;
    if ~usecp
        C.cp = 0; C.ns = C.M*C.N;
    end
    Xdd = ep5_pilot(C, C.pilot_seed);
    tx  = ep5_otfs_tx(Xdd, C);
    oi  = ep5_pick_obs(C, 128, 'random', C.obs_seed);
    k_list = -4:4; l_list = 0:24;
    ch = mkchan(C, fd, npath, C.dev_chan_seeds(1));
    [yPhys, pg] = ch(tx);
    coeff = info(ch).ChannelFilterCoefficients;
    nf = size(coeff, 2);
    l_list = 0:min(24, nf-1);
    A = ep5_dict(C, tx, k_list, l_list, oi);
    h = ep5_truth(pg, coeff, k_list, C.ns);
    hh = h(l_list+1, :); hh = hh(:);
    pred = A*hh;
    Ydd = ep5_otfs_rx(yPhys, C);
    yobs = Ydd(oi);
    e = yobs - pred;
    coh = abs(yobs'*pred)^2/( (yobs'*yobs)*(pred'*pred) );
    gopt = (pred'*yobs)/(pred'*pred);
    fprintf(['%s : mean|y|^2=%.4e  |Ah|^2=%.4e  mean|e|^2=%.4e  coh=%.4f  gopt=%.4f' ...
             '  ||e||/||y||=%.4f\n'], ...
        tag, mean(abs(yobs).^2), mean(abs(pred).^2), mean(abs(e).^2), coh, gopt, ...
        norm(e)/norm(yobs));
    % per-component diagnosis: how much of y is explained by the k=0 column?
    A0 = ep5_dict(C, tx, 0, l_list, oi);
    h0 = ep5_truth(pg, coeff, 0, C.ns);
    h0 = h0(l_list+1, :); h0 = h0(:);
    p0 = A0*h0;
    fprintf('        k=0-only model: |A0*h0|^2=%.4e  coh=%.4f\n', ...
        mean(abs(p0).^2), abs(yobs'*p0)^2/((yobs'*yobs)*(p0'*p0)));
    fprintf('        |h| : max|h|=%.3e  sum|h|^2=%.3e  (rows k=-4..4)\n', ...
        max(abs(hh)), sum(abs(hh).^2));
    fprintf('        |A| : max|A|=%.3e  Frobenius^2=%.3e\n', max(abs(A(:))), sum(abs(A(:)).^2));
end
fprintf('\n=== done ===\n');
end

% =======================================================================
function ch = mkchan(C, fd, npath, seed)
if npath == 0
    d = C.path_delay_ns; p = C.path_power_db;
else
    d = 0; p = 0;
end
ch = comm.RayleighChannel('SampleRate', C.Fs, ...
    'PathDelays', d*1e-9, 'AveragePathGains', p, ...
    'NormalizePathGains', true, 'MaximumDopplerShift', fd, ...
    'DopplerSpectrum', doppler('Jakes'), 'PathGainsOutputPort', true, ...
    'RandomStream','mt19937ar with seed','Seed',seed);
end
