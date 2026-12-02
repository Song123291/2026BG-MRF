% PROBE_THREADS -- WHICH EXECUTION ENVIRONMENT REPRODUCES THE UPSTREAM's
% INPUT HASH?
%
% THE UPSTREAM's MAIN01_S00 INPUT HASH (BOTH THE PARENT AND THE CURVE
% ROUND) IS
%     f614b6e22018ebb9c6edd915a5175274eb0932645d5b7992567d00bec71c304b
% AND THE PCREL ROUND (2026-11-21) REPRODUCED IT. THIS PROBE SCANS THE
% THREAD COUNTS AND PRINTS THE ONE THAT MATCHES.
upstream = 'f614b6e22018ebb9c6edd915a5175274eb0932645d5b7992567d00bec71c304b';
this_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(this_dir),'src'),'-begin');
C = cfo_config();
nt6_paths(C);
fprintf('MATLAB DEFAULT maxNumCompThreads = %d\n', maxNumCompThreads);
hit = 0;
for t = 1:32
    maxNumCompThreads(t);
    S = nt6_scene_ntn(C,'MAIN01',0);
    sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
        nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,0));
    if strcmp(sha,upstream)
        fprintf('MATCH at maxNumCompThreads = %d\n',t);
        hit = t;
    end
end
if hit==0
    fprintf('NO MATCH for any thread count 1..32\n');
end
