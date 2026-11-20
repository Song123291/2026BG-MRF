function out = mcl_adapter(Y, A, sigma2, cfg)
% MCL_ADAPTER -- UNIFORM PACKAGE ADAPTER FOR THE CLOSED-LOOP MRF ARM.
obs = struct('A', A, 'y', mean(Y,2), 'tau', sigma2 / size(Y,2));
t0 = tic;
r = mcl_arm(obs, cfg);
out = struct('h_hat', r.h_hat, 'iters', r.iters, ...
    'stop_reason', r.the_stop_reason, 'cost', toc(t0), ...
    'algorithm_version', r.the_identity, 'raw', r);
end
