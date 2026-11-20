function csvsum()
% csvsum -- summarise the DEV convergence table per arm and per SNR.
root = fileparts(fileparts(mfilename('fullpath')));
p = fullfile(root,'dev','converge_samples.csv');
fid = fopen(p,'r');
hdr = fgetl(fid);
C = textscan(fid, '%s %s %f %f %f %f %f %f %f %f', 'Delimiter', ',');
fclose(fid);
arm = C{1}; cfg = C{2}; snr = C{4}; nm = C{5};
want = {'GMD_GAMP_SBL','UAMP_PC_SBL','UAMP_HB_VBI','UAMP_NIG_SBL','BG_ANISO_MRF'};
for i = 1:numel(want)
    a = want{i};
    sel = strcmp(arm,a);
    cfgs = unique(cfg(sel));
    if isempty(cfgs), continue; end
    best = ''; bv = inf;
    for j = 1:numel(cfgs)
        s2 = sel & strcmp(cfg,cfgs{j});
        v = mean(nm(s2)); if v < bv, bv = v; best = cfgs{j}; end
    end
    s2 = sel & strcmp(cfg,best);
    fprintf('%-16s best cfg: %-42s\n', a, best);
    for s = unique(snr(s2))'
        m = s2 & snr==s;
        fprintf('    snr %2.0f dB: mean NMSE %8.3f dB   (max %8.3f)\n', s, mean(nm(m)), max(nm(m)));
    end
end
end
