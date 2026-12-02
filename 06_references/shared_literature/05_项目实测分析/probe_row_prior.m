%% Scratch diagnostic: quantify the within-active-delay-row structure of the
%% delay-Doppler channel, to test the project's row-level Bernoulli + edge
%% two-Gaussian mixture prior against the realised data.
%%
%% Two models are measured:
%%   'effective'  the MAIN LINE: the fractional Doppler leakage lives inside
%%                H (ntn_channel.gen_effective_dd_channel), so an active row
%%                is a continuous tail with no exact zero.
%%   'integer'    the model variant MV-1: the on-grid integer DD matrix,
%%                where the leakage is carried by the observation operator.
%% The two give completely different intra-row structures, so the row-level
%% prior has to be judged against the model that is actually in use.
models = { ...
    'effective', '<PRIOR_ROOT>/05_data/main/NTN-TDL-%s_effective_dd_seed1001.mat'; ...
    'integer',   '<PRIOR_ROOT>/05_data/baselines/model_mv1_integer_dd/NTN-TDL-%s_integer_dd_seed1001.mat'};
profiles = {'A','B','C','D'};

for m = 1:size(models,1)
    tag = models{m,1};
    fprintf('\n############ MODEL %s ############\n', tag);
    for p = 1:numel(profiles)
        f = sprintf(models{m,2}, profiles{p});
        s = load(f);
        H = s.H_true;
        [M, N] = size(H);
        P = full(abs(H).^2);
        rowMass = sum(P, 2);
        act = find(rowMass > 0);
        fprintf('\n===== NTN-TDL-%s [%s] : M=%d N=%d =====\n', profiles{p}, tag, M, N);
        fprintf('active delay rows (%d): ', numel(act));
        fprintf('%d ', act-1); fprintf('\n');
        totNz = 0; totZero = 0;
        for a = 1:numel(act)
            r = act(a);
            nz = P(r, P(r,:) > 0);
            totNz = totNz + numel(nz); totZero = totZero + (N - numel(nz));
            srt = sort(nz, 'descend');
            fprintf('  row %3d: nonzero=%4d  zero=%4d  |H|^2 max=%.4e  med=%.4e  min=%.4e  ratio(max/min)=%.2f\n', ...
                r-1, numel(nz), N-numel(nz), srt(1), srt(round(numel(srt)/2)), srt(end), srt(1)/srt(end));
        end
        fprintf('  WHOLE MATRIX: nonzero cells=%d (%.3f%%)  exactly-zero=%d (%.3f%%)\n', ...
            totNz, 100*totNz/(M*N), totZero, 100*totZero/(M*N));
        fprintf('  WITHIN ACTIVE ROWS ONLY: zero fraction = %.4f\n', totZero/(totZero+totNz));
        % Global amplitude spectrum of the nonzero cells (sorted descending)
        allNz = sort(P(P>0), 'descend');
        fprintf('  nonzero |H|^2 quantiles: max=%.4e  p90=%.4e  p50=%.4e  p10=%.4e  min=%.4e\n', ...
            allNz(1), allNz(round(0.10*numel(allNz))), allNz(round(0.50*numel(allNz))), ...
            allNz(round(0.90*numel(allNz))), allNz(end));
        % how well a 2-component fit could do: fraction of cells with |H|^2 below 1e-3*max
        thr = 1e-3 * allNz(1);
        fprintf('  fraction of ALL cells with |H|^2 < 1e-3*max = %.4f\n', sum(P(:) < thr)/(M*N));
        % energy concentration of the matrix (dense SVD is fine: 512x256)
        Hd = full(H);
        sv = svd(Hd, 'econ');
        ev = sv.^2 / sum(sv.^2);
        cum = cumsum(ev);
        fprintf('  singular values: energy in top1=%.3f top3=%.3f top9=%.3f  #sv>1e-6*max=%d\n', ...
            cum(1), cum(min(3,end)), cum(min(9,end)), sum(sv > 1e-6*sv(1)));
        % per-cell power profile of one active row (Doppler-spectrum shape)
        r = act(1);
        prof = P(r,:);
        fprintf('  row %d per-cell |H|^2 around the Doppler centre: ', r-1);
        c0 = N/2 + 1;
        fprintf('%.2e ', prof(c0-4:c0+4)); fprintf('\n');
        % the far tail of the same row
        fprintf('  row %d per-cell |H|^2 at the Doppler edges: ', r-1);
        fprintf('%.2e ', prof([1:4, N-3:N])); fprintf('\n');
        % how many physical components map to each active row
        if isfield(s, 'H_los') && isfield(s, 'H_scatter')
            fprintf('  (H_los nonzero cells=%d, H_scatter nonzero cells=%d)\n', ...
                nnz(s.H_los), nnz(s.H_scatter));
        end
    end
end
