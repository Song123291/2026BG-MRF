function report = verify_package(manifest_file)
% VERIFY_PACKAGE -- CHECK EVERY FILE AGAINST THE SHA256 MANIFEST.
%
% IDENTITY: BGMRF_ALGO_PACKAGE_20261113
%
%   report = verify_package()
%   report = verify_package('some_other_manifest.csv')
%
% THE MANIFEST HAS TWO COLUMNS: 'relpath' (RELATIVE TO THE PACKAGE ROOT) AND
% 'sha256' (THE LOWERCASE HEX DIGEST). THE CHECK RE-HASHES EVERY FILE AND
% REPORTS PASS / FAIL / MISSING. IT IS THE PACKAGE'S OWN INTEGRITY GATE:
% A BYTE-CHANGED FILE IS DETECTED, AND A MISSING FILE IS DETECTED.
%
% THE HASH IS COMPUTED WITH java.security.MessageDigest ('SHA-256'), THE SAME
% MECHANISM THE FROZEN PACKAGE ITSELF USES.

pkg = fileparts(mfilename('fullpath'));
if nargin < 1 || isempty(manifest_file)
    manifest_file = fullfile(pkg, 'MANIFEST_SHA256.csv');
end

% THE MANIFEST IS READ WITH PLAIN FILE I/O (NOT readtable) ON PURPOSE:
% readtable's 'TextType'/'VariableNamingRule' OPTIONS NEED RECENT MATLAB,
% AND THIS PACKAGE MUST VERIFY ON WHATEVER MATLAB THE NEXT PROJECT HAS.
% THE FORMAT IS THREE COMMA-SEPARATED FIELDS WITH NO QUOTING (NO PATH OR
% DIGEST CONTAINS A COMMA).
fid = fopen(manifest_file, 'r');
assert(fid >= 0, 'PKG:MANIFEST_OPEN', 'cannot open %s', manifest_file);
header = fgetl(fid);
assert(strncmp(header, 'relpath,sha256', 14), 'PKG:MANIFEST_FORMAT', ...
    'the manifest header is not "relpath,sha256,..."');
rel = {}; sha = {};
while true
    ln = fgetl(fid);
    if ~ischar(ln), break; end
    if isempty(strtrim(ln)), continue; end
    p = strsplit(ln, ',');
    assert(numel(p) >= 2, 'PKG:MANIFEST_FORMAT', ...
        'a manifest line has fewer than two fields: %s', ln);
    rel{end+1} = p{1}; %#ok<AGROW>
    sha{end+1} = lower(p{2}); %#ok<AGROW>
end
fclose(fid);
assert(~isempty(rel), 'PKG:MANIFEST_EMPTY', 'the manifest has no rows');

report = struct('relpath', {}, 'expected', {}, 'actual', {}, 'verdict', {});
npass = 0; nfail = 0; nmiss = 0;
fprintf('=== verify_package: %s ===\n', manifest_file);
for k = 1:numel(rel)
    fp = fullfile(pkg, rel{k});
    if exist(fp, 'file') ~= 2
        nmiss = nmiss + 1;
        report(end+1) = struct('relpath', rel{k}, 'expected', sha{k}, ...
            'actual', '', 'verdict', 'MISSING'); %#ok<AGROW>
        fprintf('[MISSING] %s\n', rel{k});
        continue;
    end
    h = sha256_file(fp);
    if strcmp(h, sha{k})
        npass = npass + 1;
        verdict = 'PASS';
    else
        nfail = nfail + 1;
        verdict = 'FAIL';
    end
    report(end+1) = struct('relpath', rel{k}, 'expected', sha{k}, ...
        'actual', h, 'verdict', verdict); %#ok<AGROW>
    fprintf('[%s] %s\n', verdict, rel{k});
end
fprintf('=== verify_package: %d pass, %d fail, %d missing (of %d) ===\n', ...
    npass, nfail, nmiss, numel(rel));
if nfail > 0 || nmiss > 0
    error('PKG:MANIFEST', ...
        'the manifest check failed: %d changed, %d missing', nfail, nmiss);
end
end

function h = sha256_file(fp)
fid = fopen(fp, 'rb');
assert(fid >= 0, 'PKG:MANIFEST_OPEN', 'cannot open %s', fp);
bytes = fread(fid, Inf, '*uint8');
fclose(fid);
mdj = java.security.MessageDigest.getInstance('SHA-256');
d = mdj.digest(typecast(bytes(:), 'int8'));
h = lower(sprintf('%02x', typecast(d, 'uint8')));
end
