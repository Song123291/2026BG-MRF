% GMD_DECOMP_V5361 - GMD helper (Gate4 theorem transcription + plateau stopping), extracted verbatim from the phase-1 static script
% extractor: tmp_v5363_extract.m (mechanical block copy, no retyping); manifest+hashes: results/tables/v5361_shared_manifest.csv
function g = gmd_decomp_v5361(Mm, tol_diag, max_sweeps)
% 与 V536 gmd_decomp_local 同一实现 (Gate4 定理转写 + 平台停止规则); 独立命名,
% 使 v5361 不依赖 v536 文件。
    [Um, Sm, Vm] = svd(Mm, 'econ');
    sv_all = diag(Sm);
    sv_pos = sv_all(sv_all > max(sv_all)*1e-14);
    r_gm = numel(sv_pos);
    assert(r_gm > 0, 'GMD_ZERO');
    U_r = Um(:, 1:r_gm);  V_r = Vm(:, 1:r_gm);
    sigma_bar = exp(mean(log(sv_pos)));
    Rtilde = diag(sv_pos);
    Theta1 = eye(r_gm);  Theta2 = eye(r_gm);
    sweeps_used = 0;  stop_rule = 'tol_diag';
    dev_hist = inf(50, 1);  dev_ptr = 0;
    if std(sv_pos)/mean(sv_pos) < 1e-12
        g = struct('G', U_r, 'R', Rtilde, 'Qm', V_r, 'F', Rtilde*V_r', ...
            'sigma_bar', sigma_bar, 'r', r_gm, 'sweeps', 0, ...
            'stopping_rule', 'sv-spread-machine-precision');
        return;
    end
    for sw = 1:max_sweeps
        dev = max(abs(diag(Rtilde) - sigma_bar))/sigma_bar;
        if dev < tol_diag
            sweeps_used = sw - 1;  break;
        end
        if dev < 1e-9
            sweeps_used = sw - 1; stop_rule = 'plateau-tol-1e-9';  break;
        end
        dev_ptr = mod(dev_ptr, numel(dev_hist)) + 1; dev_hist(dev_ptr) = dev;
        if sw > 1000 && dev < 1e-9 && dev > 0.999*min(dev_hist)
            sweeps_used = sw; stop_rule = 'plateau-stall'; break;
        end
        sweeps_used = sw;
        for pass = 1:2
            if pass == 1, pair_list = 1:2:r_gm-1; else, pair_list = 2:2:r_gm-1; end
            for ii = pair_list
                p_ = Rtilde(ii,ii);  q_ = Rtilde(ii,ii+1);  s_ = Rtilde(ii+1,ii+1);
                Dl = diag([exp(-1i*angle(q_)), exp(-1i*angle(s_))]);
                Dr = diag([exp(1i*(angle(q_)-angle(p_))), 1]);
                Bt = Dl * [p_ q_; 0 s_] * Dr;
                ph_ = real(Bt(1,1));  sh_ = real(Bt(2,2));
                g2_ = sqrt(ph_*sh_);
                [Ub2, svb2, Vb2] = svd(Bt/g2_);
                kap = svb2(1);
                [Ut2, ~, Vt2] = svd([1, kap - 1/kap; 0, 1]);
                Lrot = Ut2 * Ub2';
                Rrot = Vb2 * Vt2';
                idx2 = [ii, ii+1];
                Rtilde(idx2,:) = (Lrot*Dl) * Rtilde(idx2,:);
                Rtilde(:,idx2) = Rtilde(:,idx2) * (Dr*Rrot);
                Theta1(idx2,:) = (Lrot*Dl) * Theta1(idx2,:);
                Theta2(idx2,:) = ((Dr*Rrot)') * Theta2(idx2,:);
            end
        end
    end
    Qn = V_r * Theta2';
    g = struct('G', U_r*Theta1', 'R', Rtilde, 'Qm', Qn, 'F', Rtilde*Qn', ...
        'sigma_bar', sigma_bar, 'r', r_gm, 'sweeps', sweeps_used, ...
        'stopping_rule', stop_rule);
end
