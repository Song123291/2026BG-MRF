function R = v1_isfft()
%V1_ISFFT  Validation 1: the ISFFT/SFFT pair, the energy relation and the
% noise-variance propagation.
%
%   (a) EK.sf(EK.isf(D)) == D for every mode (max abs error).
%   (b) ||ISFFT(D)||_F^2 == c^2*N*M*||D||_F^2  (the exact energy relation).
%   (c) the TF-domain white noise keeps its per-element variance under the
%       observation model, and its DD-domain equivalent has the exact
%       variance sigma2/(c^2*N*M)  (verified by Monte Carlo).
R = struct();
modes = {'eq7_literal','unitary'};
R.rows = struct('mode',{},'roundtrip_maxerr',{},'energy_ratio_pred',{}, ...
                'energy_ratio_meas',{},'noise_var_dd_pred',{},'noise_var_dd_meas',{});
rng(20261112, 'twister');
for m = 1:numel(modes)
    mode = modes{m};
    N = 11; M = 13;
    EK = stcs_isfft(N, M, mode);
    D = complex(randn(N,M) + 1i*randn(N,M));
    H = EK.isf(D);
    D2 = EK.sf(H);
    e = max(abs(D2(:)-D(:)));
    pred = EK.coef^2 * N * M;
    meas = sum(abs(H(:)).^2) / sum(abs(D(:)).^2);
    sig2 = 0.37;
    nMC = 20000;
    acc = 0;
    for k = 1:nMC
        V = sqrt(sig2/2)*(randn(N,M) + 1i*randn(N,M));
        Dv = EK.sf(V);
        acc = acc + mean(abs(Dv(:)).^2);
    end
    meas_n = acc/nMC;
    pred_n = sig2/(EK.coef^2*N*M);
    R.rows(end+1) = struct('mode',mode,'roundtrip_maxerr',e, ...
        'energy_ratio_pred',pred,'energy_ratio_meas',meas, ...
        'noise_var_dd_pred',pred_n,'noise_var_dd_meas',meas_n); %#ok<SAGROW>
end
fprintf('=== V1 ISFFT round trip / energy / noise ===\n');
fprintf('%-14s %13s %13s %13s %13s %13s\n','mode','roundtrip','E_meas','E_pred', ...
        'noise_meas','noise_pred');
for k = 1:numel(R.rows)
    r = R.rows(k);
    fprintf('%-14s %13.3e %13.10f %13.10f %13.6f %13.6f\n', r.mode, ...
        r.roundtrip_maxerr, r.energy_ratio_meas, r.energy_ratio_pred, ...
        r.noise_var_dd_meas, r.noise_var_dd_pred);
end
R.pass = all([R.rows.roundtrip_maxerr] < 1e-10) && ...
         all(abs([R.rows.energy_ratio_meas] - [R.rows.energy_ratio_pred]) < 1e-9) && ...
         all(abs([R.rows.noise_var_dd_meas] - [R.rows.noise_var_dd_pred]) < 5e-3);
fprintf('V1 %s\n', pass_str(R.pass));
end
