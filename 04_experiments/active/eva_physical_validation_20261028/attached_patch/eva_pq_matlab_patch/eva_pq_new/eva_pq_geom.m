function G = eva_pq_geom(C)
% All sensing columns are physical DD basis responses, independent of EVA realization.
% Construct once per training configuration and reuse over channel/SNR seeds.
assert(C.cp >= 1 && C.cp < C.M);
assert(numel(C.k_bins)*numel(C.l_bins) > C.P, 'EVA:NOT_UNDERDETERMINED');
assert(numel(C.obs_k_bins)*numel(C.obs_l_bins) >= C.P);
rsPilot = RandStream('mt19937ar', 'Seed', C.pilot_seed);
Xdd = complex(zeros(C.N,C.M));
kpilot = mod(C.N/2 + C.pilot_k_bins, C.N) + 1;
lpilot = C.pilot_l_bins + 1;
assert(all(lpilot >= 1 & lpilot <= C.M));
ph = randi(rsPilot, [0 3], numel(kpilot), numel(lpilot));
Xdd(kpilot,lpilot) = exp(1i*(pi/4 + pi/2*ph));
tx = eva_pq_otfs_tx(Xdd, C);
rsObs = RandStream('mt19937ar', 'Seed', C.obs_seed);
[obsk, obsl] = ndgrid(C.obs_k_bins, C.obs_l_bins);
obsk = obsk(:); obsl = obsl(:);
selection = sort(randperm(rsObs, numel(obsk), C.P));
obsk = obsk(selection); obsl = obsl(selection);
obsIndex = sub2ind([C.N,C.M], mod(C.N/2+obsk,C.N)+1, obsl+1);
% Column ordering: Doppler-major, delay-minor. q=(ik-1)*L+il.
[km, lm] = ndgrid(C.k_bins, C.l_bins);
ck = reshape(km.', [], 1); cl = reshape(lm.', [], 1);
Q = numel(ck); nsamp = numel(tx);
Phi = complex(zeros(C.P,Q));
time = (0:nsamp-1).';
for q = 1:Q
    lag = cl(q);
    delayed = [zeros(lag,1); tx(1:nsamp-lag)];
    basis = delayed .* exp(1i*2*pi*ck(q)*time/nsamp);
    Y = eva_pq_otfs_rx(basis, C);
    Phi(:,q) = Y(obsIndex);
end
% A is P x Q; thin SVD is valid for P<Q.
[U, ~, ~] = svd(Phi,'econ');
Arot = U' * Phi;
lambda = sum(abs(Arot).^2,2);
svals = svd(Phi,'econ');
assert(svals(end) > 1e-11*svals(1), 'EVA:PHI_RANK_DEFICIENT');
assert(numel(lambda) == C.P);
G = struct('A',Phi, 'U',U, 'Arot',Arot, 'lambda',lambda, ...
    'ck',ck,'cl',cl,'tx',tx,'obsIndex',obsIndex,'obsk',obsk,'obsl',obsl, ...
    'N',C.N,'M',C.M,'Q',Q,'P',C.P, ...
    'condition',svals(1)/svals(end), ...
    'svals',svals, 'n_pilot',nnz(Xdd), 'pilot_Xdd',Xdd);
% Independent graph edges only within the rectangular candidate support.
L = numel(C.l_bins); K = numel(C.k_bins);
assert(isequal(C.l_bins,0:(L-1)) && isequal(C.k_bins,C.k_bins(1):C.k_bins(end)));
G.E_delay = zeros(K*(L-1),2);
idx=0;
for ik=1:K
    for il=1:(L-1)
        idx=idx+1; q=(ik-1)*L+il;
        G.E_delay(idx,:)=[q q+1];
    end
end
G.E_doppler = zeros((K-1)*L,2);
idx=0;
for ik=1:(K-1)
    for il=1:L
        idx=idx+1; q=(ik-1)*L+il;
        G.E_doppler(idx,:)=[q q+L];
    end
end
end
