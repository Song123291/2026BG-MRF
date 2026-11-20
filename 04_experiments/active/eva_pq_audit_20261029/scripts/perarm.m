function perarm()
% perarm -- per-SNR breakdown of the DEV convergence results (from the MAT).
root = fileparts(fileparts(mfilename('fullpath')));
S = load(fullfile(root,'dev','converge_results.mat'));
F = S.out;
snrs = F.dev_snr; nChan = numel(F.dev_channels);
arms = fieldnames(F.results);
for i = 1:numel(arms)
    a = arms{i};
    R = F.results.(a);
    best = ''; bv = inf; bi = 0;
    for j = 1:numel(R)
        if R{j}.mean_db < bv, bv = R{j}.mean_db; best = R{j}.cfg.tag; bi = j; end
    end
    fprintf('%-16s %-44s\n', a, best);
    r = R{bi};
    for s = 1:numel(snrs)
        idx = s:numel(snrs):numel(r.nmse);
        fprintf('    snr %2.0f dB: NMSE %8.3f dB (max %8.3f)  C1 %8.2e  C2 %8.2e  C3 %8.2e\n', ...
            snrs(s), 10*log10(mean(r.nmse(idx))), 10*log10(max(r.nmse(idx))), ...
            max(r.c1(idx)), max(r.c2(idx)), max(r.c3(idx)));
    end
    fprintf('    ALL-SNR mean (linear -> dB) = %.3f dB ; min per-sample NMSE = %.3e\n\n', ...
        r.mean_db, min(r.nmse));
end
end
