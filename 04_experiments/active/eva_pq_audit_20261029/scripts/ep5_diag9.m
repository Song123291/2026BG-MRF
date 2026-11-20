function ep5_diag9()
% EP5_DIAG9 -- which physical model variant does MATLAB's RayleighChannel use?
%
% diag8 found an inconsistency that cannot be true: the DD-domain residual
% (dictionary + truth from pg*coeff) is 1e-5, but the equivalent time-domain
% model gave a relative error of 1.5e9.  Both use the same h and the same
% basis, so one of them is wrong.  Candidates:
%
%   A  y[n] = sum_l (pg*coeff)(:,l+1) .* x[n-l]          (gain at OUTPUT time)
%   B  y[n] = sum_i filter(coeff_i,1, pg_i .* x)[n]       (gain at DELAYED time)
%   R  y[n] = sum_i pg_i[n] .* filter(coeff_i,1,x)[n]     (same as A, algebraically)
%
% MATLAB documents chan(x) == sum_i pathGain_i .* filter(coeff_i,1,x) -- but
% whether pathGain_i[n] multiplies the filtered signal or the delayed signal
% in the TIME-VARYING case is exactly what has to be measured.
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns;
Xdd = ep5_pilot_band(C, C.pilot_seed, 9);
tx  = ep5_otfs_tx(Xdd, C);
seed = C.dev_chan_seeds(1);

for fd = [0 C.fd]
    ch = mkchan(C, fd, seed);
    [y, pg] = ch(tx);
    coeff = info(ch).ChannelFilterCoefficients;
    nf = size(coeff,2); nPath = size(pg,2);
    fprintf('\n=== fd = %.2f Hz   nf = %d   nPath = %d   mean|y|^2 = %.6e\n', ...
        fd, nf, nPath, mean(abs(y).^2));

    % A / R : gain at output time
    g = pg*coeff;
    yA = complex(zeros(ns,1));
    for l = 0:nf-1
        if l==0, d = tx; else, d = [zeros(l,1); tx(1:end-l)]; end
        yA = yA + g(:,l+1).*d;
    end
    % B : gain at delayed time
    yB = complex(zeros(ns,1));
    for il = 1:nPath
        xi = filter(coeff(il,:), 1, pg(:,il).*tx);
        yB = yB + xi(1:ns);
    end
    fprintf('    variant A (gain at output time) : mean|y-yA|^2 = %.4e   rel = %.3e\n', ...
        mean(abs(y-yA).^2), mean(abs(y-yA).^2)/mean(abs(y).^2));
    fprintf('    variant B (gain at delayed time) : mean|y-yB|^2 = %.4e   rel = %.3e\n', ...
        mean(abs(y-yB).^2), mean(abs(y-yB).^2)/mean(abs(y).^2));
    % DD-domain residual with the same h (the design under test)
    if fd ~= 0
        c0 = floor(M/2);
        oi = ep5_pick_obs(C, 128, 'random', C.obs_seed, (c0-4)+(0:8));
        A  = ep5_dict(C, tx, -8:8, 0:24, oi);
        hK = ep5_truth(pg, coeff, -8:8, ns);
        Y  = ep5_otfs_rx(y, C);
        eDD = Y(oi) - A*hK(:);
        fprintf('    DD-domain residual (K=+-8)      : mean|e|^2 = %.4e\n', mean(abs(eDD).^2));
    end
    fprintf('    y(1:4) = %s\n', mat2str(y(1:4).', 4));
    fprintf('    yA(1:4)= %s\n', mat2str(yA(1:4).', 4));
    fprintf('    yB(1:4)= %s\n', mat2str(yB(1:4).', 4));
    fprintf('    max|pg| = %.4f   mean|pg| = %.4f\n', max(abs(pg(:))), mean(abs(pg(:))));
end
fprintf('\n=== done ===\n');
end

function ch = mkchan(C, fd, seed)
ch = comm.RayleighChannel('SampleRate', C.Fs, ...
    'PathDelays', C.path_delay_ns*1e-9, ...
    'AveragePathGains', C.path_power_db, ...
    'NormalizePathGains', true, ...
    'MaximumDopplerShift', fd, ...
    'DopplerSpectrum', doppler('Jakes'), ...
    'PathGainsOutputPort', true, ...
    'RandomStream','mt19937ar with seed','Seed',seed);
end
