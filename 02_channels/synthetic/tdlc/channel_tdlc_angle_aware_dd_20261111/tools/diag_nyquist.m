function diag_nyquist()
% DIAG_NYQUIST  THE DIAGNOSTIC OF THE PERIODIC NYQUIST CELL.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% IT COMPARES, AT SEVERAL fd, THE ROUTINE OF THIS ROUND WITH THE READ-ONLY
% ROUTINE OF THE EARLIER ROUND (channel_tdlc_tapdoppler_integral_20261110),
% AND MEASURES HOW MUCH POWER THE EARLIER ONE LOSES WHEN fd EXCEEDS
% 31.5*dnu = 7382.8125 Hz.

here = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(here,'src'));
addpath('<WORKTREE>/channel_tdlc_tapdoppler_integral_20261110');
C = aad_config();
N = C.N;  dnu = C.df_hz/N;

aopts = struct('tables_dir',C.tables_dir,'seed_geometry',C.seed_geometry, ...
    'n_rays',C.n_rays,'theta_v_deg',C.theta_v_deg,'phi_v_deg',C.phi_v_deg);
A = aad_angle_distributions(aopts);
Pc = A.P_cluster(:);

fd_list = [1875, 3750, 5625, C.fd_hz];
for ii = 1:numel(fd_list)
    fd = fd_list(ii);
    [Pm, meta] = aad_doppler_integral(A, fd, dnu, N, C.n_theta_nodes);
    [Pr, metar] = tap_doppler_integral(A, fd, dnu, N, C.n_theta_nodes);
    cm = meta.closure(:);  cr = metar.closure(:);
    fprintf('\n=== fd = %.6f Hz  (fd/dnu = %.4f) ===\n', fd, fd/dnu);
    fprintf('  this round : the closure error max %.3e (rel %.3e)\n', ...
        max(abs(cm-Pc)), max(abs(cm-Pc)./Pc));
    fprintf('  the source : the closure error max %.3e (rel %.3e)\n', ...
        max(abs(cr-Pc)), max(abs(cr-Pc)./Pc));
    bad = find(abs(cr-Pc) > 1e-13);
    if isempty(bad)
        fprintf('  the source : no tap loses power\n');
    else
        for b = bad(:).'
            fprintf('  the source : tap %2d loses %.6e (rel %.3e)\n', ...
                b, Pc(b)-cr(b), (Pc(b)-cr(b))/Pc(b));
        end
    end
    L1 = sum(abs(Pm(:)-Pr(:)));
    fprintf('  the L1 difference of the two power matrices : %.6e\n', L1);
    fprintf('  the Nyquist half bands : the negative %.6e, the positive %.6e\n', ...
        sum(meta.nyq_neg_half), sum(meta.nyq_pos_half));
    fprintf('  the support (this round) : rows %d..%d ; (the source) : rows %d..%d\n', ...
        min(meta.supp_lo), max(meta.supp_hi), min(metar.supp_lo), max(metar.supp_hi));
    nz_m = find(sum(Pm,1) > 0);
    nz_r = find(sum(Pr,1) > 0);
    fprintf('  the occupied signed rows : %d (this round), %d (the source)\n', ...
        numel(nz_m), numel(nz_r));
    if numel(nz_m) ~= numel(nz_r) || ~isequal(nz_m,nz_r)
        fprintf('  THE SUPPORTS DIFFER\n');
        fprintf('    only this round : %s\n', mat2str(setdiff(nz_m,nz_r)));
        fprintf('    only the source : %s\n', mat2str(setdiff(nz_r,nz_m)));
    else
        fprintf('  the supports are identical\n');
    end
end
end
