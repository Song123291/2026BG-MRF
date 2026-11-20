function ep5_diag_geom()
% EP5_DIAG_GEOM -- the numbers that fix the frozen geometry.
%
%   (a) production A structure (current_program_r2/case_builder_v1): is the
%       frozen sensing matrix a selection matrix?  size, nnz, diagonal?
%   (b) the dim-1 (DOPPLER) energy profile of the physical DD response,
%       indexed by the CIRCULAR distance from the pilot cell -> Kv.
%   (c) the dim-2 (DELAY) energy profile -> Lmax.
%   (d) the fraction of the physical DD energy that a candidate grid
%       (k in [-Kv,Kv], lag in [0,Lmax]) captures.
%   (e) the measured received SNR of a unit pilot (energy / (P*sigma2)).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
C = ep5_config();
N = C.N; M = C.M;

% ---------------------------------------------------------------- (a) ------
pkg = '<WORKTREE>\项目迁移\current_program_r2';
if exist(pkg, 'dir') == 7
    addpath(fullfile(pkg, 'config'), fullfile(pkg, 'common'));
    try
        CB = case_builder_v1(993001, 20, struct('c_index', 1, 's_index', 1));
        fprintf('\n=== (a) production case_builder_v1 ===\n');
        fprintf('  size(A) = %dx%d   size(Y) = %dx%d   L = %d\n', ...
            size(CB.A,1), size(CB.A,2), size(CB.Y,1), size(CB.Y,2), CB.L);
        fprintf('  nnz(A) = %d   nnz(diag(A)) = %d   isequal(A,eye(Q)) = %d\n', ...
            nnz(CB.A), nnz(diag(CB.A)), isequal(CB.A, eye(size(CB.A))));
        fprintf('  |diag(A)| (should be 1 for a unit-modulus selection): min %.6f max %.6f\n', ...
            min(abs(diag(CB.A))), max(abs(diag(CB.A))));
        fprintf('  sigma2 = %.6e  tau_eff = %.6e\n', CB.sigma2, CB.tau_eff);
        fprintf('  truth: |h|^2 = %.6e  nnz(h) = %d / %d\n', ...
            CB.truth.h2, nnz(CB.truth.h), numel(CB.truth.h));
        Ad = diag(diag(CB.A));
        fprintf('  max |offdiag(A)| = %.3e\n', max(abs(CB.A(:) - Ad(:))));
    catch err
        fprintf('  production case_builder_v1 failed: %s\n', err.message);
    end
else
    fprintf('\n=== (a) production package not found at %s ===\n', pkg);
end

% ---------------------------------------------------------------- (b..e) ---
a_p = 64; m_p = 100;             % pilot cell (dim-1 = Doppler, dim-2 = delay)
X = complex(zeros(N, M)); X(a_p, m_p) = 1;
L = ep5_link(C, X, C.dev_chan_seeds(1));
Y = L.Ydd;
pA = sum(abs(Y).^2, 2);          % energy per Doppler bin
pM = sum(abs(Y).^2, 1);          % energy per delay tap
tot = sum(pA(:));
fprintf('\n=== (b) dim-1 (DOPPLER) profile, circular distance from a_p=%d ===\n', a_p);
ia = (1:N)';
kc = mod(ia - a_p + N/2, N) - N/2;   % circular signed distance
fprintf('  peak bin: a=%d (k=%+d)   total ||Y||^2 = %.8e\n', ...
    find(pA == max(pA), 1), kc(find(pA == max(pA), 1)), tot);
fprintf('  k :  energy        cumulative\n');
cum = 0;
for K = 0:12
    sel = abs(kc) <= K;
    cum = sum(pA(sel));
    fprintf('  |k|<=%2d : %.6e   cum %.6f%%\n', K, cum, 100*cum/tot);
end
for K = [14 16 20 24 32 48 64]
    sel = abs(kc) <= K;
    fprintf('  |k|<=%2d : %.6e   cum %.6f%%\n', K, sum(pA(sel)), 100*sum(pA(sel))/tot);
end
fprintf('  tail outside |k|<=16 : %.6f%%   outside |k|<=24 : %.6f%%\n', ...
    100*sum(pA(abs(kc) > 16))/tot, 100*sum(pA(abs(kc) > 24))/tot);

fprintf('\n=== (c) dim-2 (DELAY) profile from m_p=%d ===\n', m_p);
nz = find(pM > 1e-9*max(pM));
fprintf('  support m = %d..%d  (lag %d..%d), %d columns\n', ...
    nz(1), nz(end), nz(1)-m_p, nz(end)-m_p, numel(nz));
cum = 0;
for d = 0:26
    if m_p + d <= M
        cum = cum + pM(m_p + d);
        fprintf('   lag %2d : %.6e   cum %.6f%%\n', d, pM(m_p+d), 100*cum/tot);
    end
end

fprintf('\n=== (d) candidate-grid capture for (Kv, Lmax) ===\n');
for Kv = [4 6 8 10 12]
    for Lmax = [16 20 24]
        sel = (abs(kc) <= Kv);
        % energy of the response restricted to the candidate rectangle
        idxk = find(abs(kc) <= Kv);
        % keep only the Doppler-selected rows, delay window m_p..m_p+Lmax
        m2 = false(N, M);
        m2(idxk, m_p + (0:Lmax)) = true;
        frac = sum(sum(abs(Y(m2)).^2))/tot;
        fprintf('   Kv=%2d (Kgrid=%2d)  Lmax=%2d : captured %.4f%%  (Q=%d)\n', ...
            Kv, 2*Kv+1, Lmax, 100*frac, (2*Kv+1)*(Lmax+1));
    end
end

fprintf('\n=== (e) measured received SNR of the unit pilot ===\n');
for snr = [0 10 20 30]
    s2 = C.sigma2_of(snr);
    fprintf('   SNR_ref %2d dB : sigma2=%.3e  ||Y||^2=%.6e  measured SNR = %.3f dB (all %d cells)\n', ...
        snr, s2, tot, 10*log10(tot/(N*M*s2)), N*M);
end
end
