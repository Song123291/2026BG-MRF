function dump1()
root = fileparts(fileparts(mfilename('fullpath')));
S = load(fullfile(root,'dev','converge_results_run1.mat'));
F = S.out;
R = F.results.UAMP_PC_SBL;
for j = 1:numel(R)
    if strcmp(R{j}.cfg.tag,'beta=0.50,b=0.0100')
        fprintf('cfg %s : n=%d\n', R{j}.cfg.tag, numel(R{j}.nmse));
        fprintf('  first 10 per-sample NMSE (dB):\n   ');
        fprintf(' %8.3f', 10*log10(R{j}.nmse(1:10))); fprintf('\n');
        fprintf('  min %.3e  max %.3e  mean %.3e\n', min(R{j}.nmse), max(R{j}.nmse), mean(R{j}.nmse));
        fprintf('  any NaN: %d\n', any(~isfinite(R{j}.nmse)));
    end
end
