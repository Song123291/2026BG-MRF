function R = nt6_probe_sha(C, ci, snr, arm_id)
%NT6_PROBE_SHA -- WHY DOES THE ESTIMATE's BYTE HASH DIFFER WHILE THE SCORE
%IS BIT-IDENTICAL?
%
% THE CANDIDATES:
%   (a) THE ESTIMATE CONTAINS SIGNED ZEROS (+0 vs -0): THE BYTES DIFFER,
%       THE SCORE DOES NOT (|h-0|^2 IS THE SAME FOR BOTH SIGNS);
%   (b) THE DELIVERED HASH IS NOT OF THE ESTIMATE VECTOR (IT MAY BE OF
%       THE FULL-GRID SCATTER);
%   (c) THE ESTIMATE REALLY DIFFERS (IN WHICH CASE THE SCORE MUST DIFFER).
%
% ALL THREE ARE TESTED HERE.
R = struct();
S = nt6_scene_tdlc(C, ci, snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
Ct = tsr_config();
Ra = tsr_run_arm(Ct, S.G, obs, arm_id);
h = Ra.h_hat(:);
R.sha_raw = tsr_sha_num(h);
rb = typecast(real(h),'uint64');
R.n_signed_zero = sum((real(h)==0) & (mod(rb,2)==1));
h2 = h; h2(h2==0) = 0;
R.sha_zero_normalised = tsr_sha_num(h2);
HH = zeros(S.G.N,S.G.M);
HH(S.G.hidx) = h;
R.sha_full_grid = tsr_sha_num(HH);
R.sha_full_grid_row = tsr_sha_num(HH');
R.n_entries = numel(h);
R.n_nonzero = nnz(h);
R.nmse = nt6_score(S.G, h, S.H);
end
