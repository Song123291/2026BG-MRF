function ep5_diag7()
% EP5_DIAG7 -- is the B9/K+-8 closure PASS physical or an artefact?
%
% The B9/K+-8/obs9/rnd design reports mean|e|^2 = 1.0055e-05 and the SAME
% value for K = +-10 and +-12.  A genuine Doppler-truncation residual must
% keep shrinking with K.  Three independent tests:
%
%   T1  TI control (fd = 0) at K = +-8 with the band pilot -> the machinery
%       must still be exact (machine precision) at this candidate size.
%   T2  are the residual VECTORS for K = +-8 and K = +-12 identical?
%       (then the extra candidate columns contribute nothing observable and
%        the floor has a different cause) or merely equal in power?
%   T3  is the residual explained by the truth's Doppler tail, i.e. can a
%       least-squares fit of the residual onto the tail columns reproduce it?
%       (then the floor is the truncation and the saturation is numerical
%        coincidence)
%   T4  per-|k| energy of the physical truth -> how fast does the tail decay?
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config(); N = C.N; M = C.M; ns = C.ns;
c0 = floor(M/2); seed = C.dev_chan_seeds(1);

Xdd = ep5_pilot_band(C, C.pilot_seed, 9);
tx  = ep5_otfs_tx(Xdd, C);
cols = (c0 - 4) + (0:8);
oi = ep5_pick_obs(C, 128, 'random', C.obs_seed, cols);

%% T1 -- TI control at the frozen candidate size
chTI = mkchan(C, 0, seed);
[yTI, pgTI] = chTI(tx); coeff = info(chTI).ChannelFilterCoefficients;
fprintf('=== T1  TI control, B9 pilot, K=+-8\n');
for K = {-4:4, -6:6, -8:8}
    k_list = K{1};
    A = ep5_dict(C, tx, k_list, 0:24, oi);
    h = ep5_truth(pgTI, coeff, k_list, ns); hh = h(:);
    Y = ep5_otfs_rx(yTI, C); yo = Y(oi);
    e = yo - A*hh;
    fprintf('    K=%+d..%+d  nf=%d  Q=%d  mean|e|^2=%.4e  rel=%.3e\n', ...
        k_list(1), k_list(end), size(h,1), size(A,2), mean(abs(e).^2), ...
        mean(abs(e).^2)/mean(abs(yo).^2));
end

%% T2/T3 -- LTV residual structure
fprintf('\n=== T2/T3  LTV residual structure (B9 pilot)\n');
ch = mkchan(C, C.fd, seed);
[yL, pg] = ch(tx); coeff = info(ch).ChannelFilterCoefficients;
k8 = -8:8; k12 = -12:12;
A8  = ep5_dict(C, tx, k8,  0:24, oi);
A12 = ep5_dict(C, tx, k12, 0:24, oi);
h8  = ep5_truth(pg, coeff, k8,  ns); hh8 = h8(:);
h12 = ep5_truth(pg, coeff, k12, ns); hh12 = h12(:);
Y = ep5_otfs_rx(yL, C); yo = Y(oi);
e8  = yo - A8*hh8;
e12 = yo - A12*hh12;
fprintf('    mean|e8|^2  = %.6e\n', mean(abs(e8).^2));
fprintf('    mean|e12|^2 = %.6e\n', mean(abs(e12).^2));
fprintf('    ||e8-e12||/||e8|| = %.4e   (0 => the extra columns contribute nothing)\n', ...
    norm(e8-e12)/norm(e8));
fprintf('    |e8''e12|/(||e8|| ||e12||) = %.6f\n', abs(e8'*e12)/(norm(e8)*norm(e12)));

% T3: least-squares fit of e8 onto the tail columns (|k| = 9..40)
tailK = [-40:-9 9:40];
At = ep5_dict(C, tx, tailK, 0:24, oi);
ht = ep5_truth(pg, coeff, tailK, ns); htt = ht(:);
ct = At \ e8;
r8 = e8 - At*ct;
fprintf('    T3: LS fit of e8 onto tail columns (|k|=9..40, Q=%d):\n', size(At,2));
fprintf('        ||e8||^2 = %.6e -> residual after fit = %.6e  (explained %.2f%%)\n', ...
    norm(e8)^2, norm(r8)^2, 100*(1 - norm(r8)^2/norm(e8)^2));
fprintf('        ||A_tail*h_tail||^2 = %.6e  (the tail energy seen by the obs)\n', ...
    norm(At*htt)^2);
fprintf('        correlation e8 vs A_tail*h_tail: %.6f\n', ...
    abs(e8'*(At*htt))/(norm(e8)*norm(At*htt)));

% T4: per-|k| truth energy
fprintf('\n=== T4  physical truth energy per |k| (full reference grid)\n');
kref = -60:60;
href = ep5_truth(pg, coeff, kref, ns);
Ek = sum(abs(href).^2, 1);        % 1 x numel(kref)
tot = sum(Ek);
for kk = 0:16
    ii = (kref == kk) | (kref == -kk);
    if kk == 0
        fprintf('    |k|=%2d : %.6e  (%.4f%%)\n', kk, Ek(kref==0), 100*Ek(kref==0)/tot);
    else
        fprintf('    |k|=%2d : %.6e  (%.4f%%)  cumulative-outside=%.4e\n', kk, ...
            sum(Ek(ii)), 100*sum(Ek(ii))/tot, tot - sum(Ek(kref==0)));
    end
end
fprintf('    tail energy beyond |k|=8  : %.6e  (%.5f%%)\n', ...
    tot - sum(Ek(abs(kref)<=8)), 100*(tot - sum(Ek(abs(kref)<=8)))/tot);
fprintf('    tail energy beyond |k|=12 : %.6e  (%.5f%%)\n', ...
    tot - sum(Ek(abs(kref)<=12)), 100*(tot - sum(Ek(abs(kref)<=12)))/tot);

% per-observation-cell residual profile
fprintf('\n=== residual profile over the 128 observation cells (K=+-8)\n');
pc = abs(e8).^2;
[sp, ix] = sort(pc, 'descend');
fprintf('    max cell power = %.4e   median = %.4e   sum = %.4e\n', sp(1), median(pc), sum(pc));
fprintf('    top-8 cells carry %.1f%% of the residual power\n', 100*sum(sp(1:8))/sum(pc));
for j = 1:4
    [r, cc] = ind2sub([N M], oi(ix(j)));
    fprintf('      cell (row %3d, col %3d)  power %.4e\n', r, cc, sp(j));
end
fprintf('\n=== done ===\n');
end

% =======================================================================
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
