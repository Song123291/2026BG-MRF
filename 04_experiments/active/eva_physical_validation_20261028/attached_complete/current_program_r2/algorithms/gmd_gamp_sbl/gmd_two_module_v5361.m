% GMD_TWO_MODULE_V5361 - shared production solver = mechanical extract of the phase-2 ACCEPTED block (numeric body verbatim; contract via shared validate_inputs.m by path; floor_pos is the verbatim local leaf copy). Any edit requires a full rerun of the phase-2 message tests.
% extractor: tmp_v5363_extract.m (mechanical block copy, no retyping); manifest+hashes: results/tables/v5361_shared_manifest.csv
function out = gmd_two_module_v5361(Y_run, G_l, F_l, alpha_fixed, alpha1_fixed, prm)
% 生产求解器 (V5.3.6.1 修正转写 + 契约)。本阶段"生产"数学基准。
    how = validate_inputs(Y_run, G_l, F_l, alpha_fixed, alpha1_fixed, prm);
    h_dim = how.Q;
    clamps = 0; nonpos = 0; nf = 0;
    alpha = how.alpha0;
    if prm.fixed_noise, alpha1 = alpha1_fixed; else, alpha1 = prm.alpha1_0; end
    b_hat   = zeros(how.r, 1); tau_b = ones(how.r, 1);
    s_hat_B = zeros(how.P, 1);
    p_hat_A = zeros(how.r, 1); tau_p_A = ones(how.r, 1);
    bext_A  = zeros(how.r, 1); zext_A = ones(how.r, 1);
    mu_h    = zeros(h_dim, 1); phi_h = ones(h_dim, 1);
    post_mean_v = zeros(how.P, 1); tau_p_B = ones(how.P, 1);
    mu_v = post_mean_v; v_var = tau_p_B;   %#ok<NASGU> defensive init (Tmax>=1 always overwrites)
    r_hat_B = zeros(how.r, 1); tau_r_B = ones(how.r, 1);
    bext_B = r_hat_B; zext_B = tau_r_B; %#ok<NASGU>
    G2m = abs(G_l).^2; G2Hm = G2m.';
    F2m = abs(F_l).^2; F2Hm = F2m.';
    dh = nan(prm.Tmax, 1); outer_iters = prm.Tmax; stop_reason = 'maxiter';
    final_delta = NaN;
    for t = 1:prm.Tmax
        mu_h_old = mu_h;
        for tB = 1:prm.TB
            [tau_p_B, c1] = floor_pos(G2m * tau_b);  clamps = clamps + c1;
            p_hat_B = G_l*b_hat - tau_p_B .* s_hat_B;
            [den1, c1] = floor_pos(tau_p_B.*alpha1 + 1); clamps = clamps + c1;
            post_mean_v = (tau_p_B.*alpha1.*Y_run + p_hat_B) ./ den1;
            s_hat_B = (post_mean_v - p_hat_B) ./ tau_p_B;
            tau_s_B = alpha1 ./ den1;
            [gr, c1] = floor_pos(G2Hm * tau_s_B); clamps = clamps + c1;
            tau_r_B = 1 ./ gr;
            r_hat_B = b_hat + tau_r_B .* (G_l' * s_hat_B);
            [zA, c1] = floor_pos(zext_A); clamps = clamps + c1;
            [den2, c1] = floor_pos(tau_r_B + zA); clamps = clamps + c1;
            b_hat = (r_hat_B.*zA + bext_A.*tau_r_B) ./ den2;
            [tau_b, c1] = floor_pos((zA.*tau_r_B) ./ den2); clamps = clamps + c1;
        end
        bext_B = r_hat_B;  zext_B = tau_r_B;
        mu_v = post_mean_v;
        v_var = tau_p_B ./ (1 + alpha1.*tau_p_B);
        [zB, c1] = floor_pos(zext_B); clamps = clamps + c1;
        for tA = 1:prm.TA
            [den3, c1] = floor_pos(zB + tau_p_A); clamps = clamps + c1;
            s_hat_A = (bext_B - p_hat_A) ./ den3;
            tau_s_A = 1 ./ den3;
            [fr, c1] = floor_pos(F2Hm * tau_s_A); clamps = clamps + c1;
            tau_r_A = 1 ./ fr;
            r_hat_A = mu_h + tau_r_A .* (F_l' * s_hat_A);
            [den4, c1] = floor_pos(alpha.*tau_r_A + 1); clamps = clamps + c1;
            mu_new  = r_hat_A ./ den4;
            phi_h   = tau_r_A ./ den4;
            mu_h = (1 - prm.damping)*mu_new + prm.damping*mu_h;
            nonpos = nonpos + nnz(phi_h <= 0);
            [phi_hc, c1] = floor_pos(phi_h); clamps = clamps + c1;
            [tau_p_A, c1] = floor_pos(F2m * phi_hc); clamps = clamps + c1;
            p_hat_A = F_l*mu_h - tau_p_A .* s_hat_A;
        end
        bext_A = p_hat_A;  zext_A = tau_p_A;      % step16 已裁决 zext=tau_p_A
        if ~prm.fixed_prior
            ehsq = abs(mu_h).^2 + phi_h;
            [den5, c1] = floor_pos(ehsq + 2*prm.b); clamps = clamps + c1;
            alpha = (2*prm.a - 1) ./ den5;
        end
        if ~prm.fixed_noise
            alpha1 = (size(G_l,1) + 2*prm.c - 2) / ...
                     (sum(abs(Y_run - mu_v).^2 + v_var) + 2*prm.d);
        end
        if ~isfinite(alpha1) || any(~isfinite(mu_h)) || any(~isfinite(alpha))
            nf = nf + 1; outer_iters = t; stop_reason = 'nonfinite';
            dh(t) = NaN; final_delta = NaN; break;
        end
        delta_mu = sum(abs(mu_h - mu_h_old).^2);
        dh(t) = delta_mu;
        if delta_mu <= prm.tol
            outer_iters = t; final_delta = delta_mu; stop_reason = 'tol'; break;
        end
    end
    out = struct('mu_h', mu_h, 'phi_h', phi_h, 'alpha', alpha, 'alpha1', alpha1, ...
        'outer_iters', outer_iters, 'final_delta', final_delta, 'dh', dh(1:outer_iters), ...
        'stop_reason', stop_reason, 'nf', nf, 'nonpos', nonpos, 'clamps', clamps);
end

function [x, c] = floor_pos(v)
    x = v; c = nnz(v(:) < 1e-14);
    x(x < 1e-14) = 1e-14;
end
