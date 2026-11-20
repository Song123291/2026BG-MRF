function ep5_diag14()
% EP5_DIAG14 -- why do 412 of the registered edge labels contradict the
% coordinate-derived directions?
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
ep5_paths();
C = ep5_config();
geom = ep5_geom(C);

k = geom.node_k(:); l = geom.node_l(:);
fprintf('node_k(1:25) = %s\n', mat2str(k(1:25)));
fprintf('node_l(1:25) = %s\n', mat2str(l(1:25)));
fprintf('node_k(418:425) = %s\n', mat2str(k(418:425)));
fprintf('node_l(418:425) = %s\n', mat2str(l(418:425)));
fprintf('K_grid=%d L_grid=%d Q=%d  unique(k)=%d unique(l)=%d\n', ...
    geom.K_grid, geom.L_grid, geom.Q, numel(unique(k)), numel(unique(l)));

meta = aniso_obs_meta_v1(aniso_root(), geom.obs_meta);
G = aniso_build_edges(meta, geom.E, []);        % labels derived from coords only
d = G.Ed ~= geom.Ed;
fprintf('conflicts: %d of %d\n', sum(d), numel(G.Ed));
fprintf('my labels: doppler=%d delay=%d\n', sum(geom.Ed==2), sum(geom.Ed==1));
fprintf('derived  : doppler=%d delay=%d\n', sum(G.Ed==2), sum(G.Ed==1));
idx = find(d, 12);
for t = 1:numel(idx)
    r = idx(t);
    fprintf('  row %3d : E=(%4d,%4d)  mine=%d derived=%d   k:(%+3d->%+3d) l:(%2d->%2d)\n', ...
        r, G.E(r,1), G.E(r,2), geom.Ed(r), G.Ed(r), ...
        k(G.E(r,1)), k(G.E(r,2)), l(G.E(r,1)), l(G.E(r,2)));
end
% how many conflict rows have a DELAY-shaped pair but I labelled 2 ?
dk = abs(k(G.E(:,1)) - k(G.E(:,2)));
dl = abs(l(G.E(:,1)) - l(G.E(:,2)));
fprintf('\nconflict rows by (dk,dl) shape and my label:\n');
for a = 0:2
    for b = 0:2
        sel = d & dk==a & dl==b;
        if any(sel)
            fprintf('  dk=%d dl=%d : %4d rows, my labels {', a, b, sum(sel));
            u = unique(geom.Ed(sel));
            fprintf('%d ', u); fprintf('}\n');
        end
    end
end
% and the same for the NON-conflict rows
fprintf('\nagreeing rows by (dk,dl) shape:\n');
for a = 0:2
    for b = 0:2
        sel = ~d & dk==a & dl==b;
        if any(sel)
            fprintf('  dk=%d dl=%d : %4d rows, labels {', a, b, sum(sel));
            u = unique(geom.Ed(sel)); fprintf('%d ', u); fprintf('}\n');
        end
    end
end
end
