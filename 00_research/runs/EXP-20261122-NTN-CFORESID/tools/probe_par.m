% PROBE_PAR -- IS THE CONTROL's HASH STILL THE UPSTREAM's UNDER LOAD?
%
% THE BLAS THREAD COUNT IS PINNED TO 6 (THE UPSTREAM's ENVIRONMENT) AND
% MKL_DYNAMIC=FALSE IS SET IN THE ENVIRONMENT. THIS PROBE IS RUN **IN
% PARALLEL** WITH SEVERAL OTHER MATLAB PROCESSES TO PROVE THAT THE
% OBSERVATION's BITS DO NOT MOVE UNDER CONTENTION.
upstream = 'f614b6e22018ebb9c6edd915a5175274eb0932645d5b7992567d00bec71c304b';
this_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(this_dir),'src'),'-begin');
C = cfo_config();
maxNumCompThreads(C.cfo.max_num_comp_threads);
nt6_paths(C);
S = cfo_scene(C,'MAIN01',0,C.cfo.conditions(1));
sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d',nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,0));
fprintf('PROBE_PAR pid=%d sha=%s %s\n', ...
    local_pid(), sha, local_same(sha,upstream));
assert(strcmp(sha,upstream),'CFO:PROBE','the control hash moved under load');
% ------------------------------------------------------------------------
function p = local_pid()
p = 0;
try
    p = str2double(getenv('PID'));
catch
end
end
% ------------------------------------------------------------------------
function s = local_same(a,b)
if strcmp(a,b), s = 'MATCHES the upstream'; else, s = 'DIFFERS from the upstream'; end
end
