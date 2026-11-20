function R = nt6_probe_nondet(C, ci, snr, arm_id, n_rep)
%NT6_PROBE_NONDET -- IS THE ARM's ESTIMATE REPRODUCIBLE ACROSS CALLS?
%
% THE D1 GATE COMPARES THIS ROUND's ESTIMATES WITH THE DELIVERED ONES. IF
% AN ARM's OUTPUT IS NOT BIT-REPRODUCIBLE, THE D1 CRITERION MUST BE
% STATED ON THE SCORE, NOT ON A BYTE HASH. THIS PROBE MEASURES THE SPREAD
% OF THE SAME ARM, IN THE SAME SESSION, ON THE SAME CASE.
%
% THE HYPOTHESIS UNDER TEST: THE ENGINES USE NO RANDOM NUMBER GENERATOR
% (THEIR SOURCES CONTAIN NO rand/randn/RandStream), SO THE SPREAD, IF ANY,
% COMES FROM THE FLOATING-POINT PATH (BLAS THREADING / THE ITERATIVE GMD
% DECOMPOSITION), NOT FROM A STREAM.
R = struct();
R.arm_id = arm_id;
S = nt6_scene_tdlc(C, ci, snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
Ct = tsr_config();
R.nmse = zeros(n_rep,1);
R.sha = cell(n_rep,1);
R.wall = zeros(n_rep,1);
for i = 1:n_rep
    t0 = tic;
    Ra = tsr_run_arm(Ct, S.G, obs, arm_id);
    R.wall(i) = toc(t0);
    R.nmse(i) = nt6_score(S.G, Ra.h_hat, S.H);
    R.sha{i} = tsr_sha_num(Ra.h_hat);
end
R.sha_identical = numel(unique(R.sha))==1;
R.nmse_spread = max(R.nmse)-min(R.nmse);
R.nmse_db_spread = 10*log10(max(R.nmse))-10*log10(min(R.nmse));
R.nmse_first = R.nmse(1);
end
