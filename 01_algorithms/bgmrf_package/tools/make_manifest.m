function make_manifest()
% MAKE_MANIFEST -- (RE)BUILD MANIFEST_SHA256.csv FOR THIS PACKAGE.
%
% IDENTITY: BGMRF_ALGO_PACKAGE_20261113
%
%   make_manifest
%
% IT WALKS THE PACKAGE ROOT, HASHES EVERY FILE, AND WRITES
% MANIFEST_SHA256.csv WITH THREE COLUMNS:
%   relpath  -- THE PATH RELATIVE TO THE PACKAGE ROOT (FORWARD SLASHES)
%   sha256   -- THE LOWERCASE HEX DIGEST
%   source   -- WHERE THE FILE CAME FROM
%               ('项目迁移/<...>' FOR THE COPIED ONES, 'NEW-IN-PACKAGE' FOR THE
%               FILES THIS PACKAGE ADDS)
%
% TWO FILES ARE **EXCLUDED** FROM THE MANIFEST, ON PURPOSE:
%   MANIFEST_SHA256.csv        IT CANNOT CONTAIN ITS OWN HASH
%   results/selftest_summary.csv  IT IS REWRITTEN BY EVERY SELF-TEST RUN
%
% RUN IT FROM THE PACKAGE ROOT:
%   matlab -batch "restoredefaultpath; cd('.../BGMRF_ALGO_PACKAGE_20261113'); make_manifest;"

pkg = fileparts(fileparts(mfilename('fullpath')));
out  = fullfile(pkg, 'MANIFEST_SHA256.csv');

files = local_walk(pkg);
rows = cell(numel(files), 3);
k = 0;
for i = 1:numel(files)
    rel = local_rel(pkg, files{i});
    if strcmp(rel, 'MANIFEST_SHA256.csv'), continue; end
    if strcmp(rel, 'results/selftest_summary.csv'), continue; end
    k = k + 1;
    rows(k, :) = {rel, local_sha256(files{i}), local_source(rel)};
end
rows = rows(1:k, :);

fid = fopen(out, 'w');
assert(fid >= 0, 'PKG:MANIFEST_OPEN', 'cannot write %s', out);
fprintf(fid, 'relpath,sha256,source\n');
for i = 1:size(rows, 1)
    fprintf(fid, '%s,%s,%s\n', rows{i,1}, rows{i,2}, rows{i,3});
end
fclose(fid);
fprintf('make_manifest: %d files -> %s\n', size(rows,1), out);
end

% ---------------------------------------------------------------- helpers ---
function f = local_walk(root)
d = dir(root);
f = {};
for i = 1:numel(d)
    if d(i).name(1) == '.', continue; end
    p = fullfile(d(i).folder, d(i).name);
    if d(i).isdir
        f = [f, local_walk(p)]; %#ok<AGROW>
    else
        f{end+1} = p; %#ok<AGROW>
    end
end
end

function r = local_rel(root, p)
r = strrep(p, [root filesep], '');
r = strrep(r, '\', '/');
end

function s = local_source(rel)
% THE SOURCE COLUMN IS **ASCII ON PURPOSE**: THE MANIFEST MUST STAY READABLE
% ON A MACHINE WITH A DIFFERENT SYSTEM CODE PAGE. THE ORIGINAL ROOT IS
% NAMED BY THE ASCII PREFIX 'MIGRATION' (THE CHINESE-PATHED FOLDER
% 项目迁移 IN THE SOURCE PROJECT).
if startsWith(rel, 'current_program_r2/')
    s = ['MIGRATION/' rel];
elseif startsWith(rel, 'modified/')
    s = ['MIGRATION/experiments/CONTINUOUS_REPAIR_V3_20261110/src/' ...
         local_basename(rel)];
elseif startsWith(rel, 'results/CODE_RUNTIME_R2/')
    s = ['MIGRATION/results/CODE_RUNTIME_R2/' local_basename(rel)];
else
    s = 'NEW-IN-PACKAGE';
end
end

function b = local_basename(rel)
parts = strsplit(rel, '/');
b = parts{end};
end

function h = local_sha256(fp)
fid = fopen(fp, 'rb');
assert(fid >= 0, 'PKG:MANIFEST_OPEN', 'cannot open %s', fp);
bytes = fread(fid, Inf, '*uint8');
fclose(fid);
mdj = java.security.MessageDigest.getInstance('SHA-256');
d = mdj.digest(typecast(bytes(:), 'int8'));
h = lower(sprintf('%02x', typecast(d, 'uint8')));
end
