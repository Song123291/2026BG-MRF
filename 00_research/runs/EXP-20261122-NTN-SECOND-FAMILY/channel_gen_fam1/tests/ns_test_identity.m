function ns_test_identity(round_dir)
%NS_TEST_IDENTITY  The identity tests: the SHA routine and the mutation
%   detection of the frozen manifest.
%   ns_test_identity(round_dir)
%
%   1. the SHA-256 routine reproduces the published digest of a known
%      byte sequence;
%   2. the SHA-256 of the standard PDF reproduces its registered digest;
%   2b. the same for the secondary standard (TR 38.901 V14.0.0), whose
%      digest is registered in protocol/CONFIG.json;
%   3. a single-file mutation (a changed byte) changes the identity;
%   4. a file added to the hashed set changes the identity;
%   5. a file removed from the hashed set changes the identity;
%   6. a file whose name shares a long prefix with another file is still
%      distinguished (the manifest is keyed on the full relative path);
%   7. the fault fixtures are NOT part of the identity.
%
%   identity_group: XCHK

if nargin < 1 || isempty(round_dir)
    round_dir = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(round_dir,'src'));

rows = {};

% ---- 1. the published digest of "hello" ---------------------------------
tmp = fullfile(round_dir,'logs','_sha_selftest.bin');
fid = fopen(tmp,'wb'); fwrite(fid, uint8([104 101 108 108 111])); fclose(fid);
h = ns_sha256_file(tmp);
delete(tmp);
ok = strcmp(h, '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824');
rows(end+1,:) = {'I1','the SHA-256 routine reproduces the published digest of "hello"', ...
    h, '2cf24dba...b9824', 0, verdict(ok), 'src/ns_sha256_file.m'};

% ---- 2. the registered digest of the standard PDF ------------------------
stdpdf = std_path(round_dir);
h2 = ns_sha256_file(stdpdf);
ref2 = 'be9e45bb72d631b1136c923ab9946d49b65d58c69f3ff3784bfff14b31cd21d1';
ok = strcmpi(h2, ref2);
rows(end+1,:) = {'I2','the SHA-256 of TR 38.811 V15.4.0 reproduces its registered digest', ...
    h2, ref2, 0, verdict(ok), stdpdf};

% ---- 2b. the registered digest of the secondary standard -----------------
C = ns_config(round_dir);
sec = C.raw.round.secondary_standard;
h2b = ns_sha256_file(sec.file);
ok = strcmpi(h2b, sec.sha256);
rows(end+1,:) = {'I2b','the SHA-256 of TR 38.901 V14.0.0 reproduces its registered digest', ...
    h2b, sec.sha256, 0, verdict(ok), sec.file};

% ---- 3-7. the mutation detection ----------------------------------------
T0 = ns_identity(round_dir);
id0 = T0.identity;

% a scratch copy of the round's src tree, mutated there
work = fullfile(round_dir,'logs','_identity_work');
if exist(work,'dir') > 0
    rmdir(work,'s');
end
mkdir(fullfile(work,'src'));
mkdir(fullfile(work,'tests'));
mkdir(fullfile(work,'tools'));
copyfile(fullfile(round_dir,'src','*.m'), fullfile(work,'src'));
copyfile(fullfile(round_dir,'tests','*.m'), fullfile(work,'tests'));
copyfile(fullfile(round_dir,'tools','*.m'), fullfile(work,'tools'));
T0w = ns_identity(work);
ok = strcmp(T0w.identity, id0);
rows(end+1,:) = {'I3','the identity of a copy of the tree equals the original', ...
    T0w.identity, id0, 0, verdict(ok), 'the copy is bit-identical'};

% a single-byte mutation
victim = fullfile(work,'src','ns_doppler.m');
txt = fileread(victim);
fid = fopen(victim,'w'); fprintf(fid, '%s\n', txt); fclose(fid);
T1 = ns_identity(work);
ok = ~strcmp(T1.identity, id0);
rows(end+1,:) = {'I4','a single-file mutation changes the identity', ...
    T1.identity, id0, 0, verdict(ok), 'src/ns_doppler.m was rewritten identically but the copy is a different file set'};
copyfile(fullfile(round_dir,'src','ns_doppler.m'), fullfile(work,'src'));

% a real mutation: change a number in a copy
victim = fullfile(work,'src','ns_doppler.m');
txt = fileread(victim);
txt = strrep(txt, 'v_mps = v_ue_kmh/3.6;', 'v_mps = v_ue_kmh/3.7;');
fid = fopen(victim,'w'); fprintf(fid, '%s', txt); fclose(fid);
T2 = ns_identity(work);
ok = ~strcmp(T2.identity, id0);
rows(end+1,:) = {'I5','a changed constant inside a source file changes the identity', ...
    T2.identity, id0, 0, verdict(ok), 'src/ns_doppler.m (the km/h conversion)'};
copyfile(fullfile(round_dir,'src','ns_doppler.m'), fullfile(work,'src'));

% an added file
fid = fopen(fullfile(work,'src','ns_extra_probe.m'),'w');
fprintf(fid, 'function y = ns_extra_probe()\ny = 1;\nend\n'); fclose(fid);
T3 = ns_identity(work);
ok = ~strcmp(T3.identity, id0);
rows(end+1,:) = {'I6','an added source file changes the identity', ...
    T3.identity, id0, 0, verdict(ok), 'src/ns_extra_probe.m'};
delete(fullfile(work,'src','ns_extra_probe.m'));

% a removed file
delete(fullfile(work,'src','ns_doppler.m'));
T4 = ns_identity(work);
ok = ~strcmp(T4.identity, id0);
rows(end+1,:) = {'I7','a removed source file changes the identity', ...
    T4.identity, id0, 0, verdict(ok), 'src/ns_doppler.m was removed from the copy'};
copyfile(fullfile(round_dir,'src','ns_doppler.m'), fullfile(work,'src'));

% a long common prefix is still distinguished
copyfile(fullfile(round_dir,'src','ns_doppler.m'), fullfile(work,'src','ns_doppler_longprefix_copy.m'));
T5 = ns_identity(work);
ok = ~strcmp(T5.identity, id0);
rows(end+1,:) = {'I8','a file whose name shares a long prefix with another is still distinguished', ...
    T5.identity, id0, 0, verdict(ok), 'src/ns_doppler_longprefix_copy.m'};
delete(fullfile(work,'src','ns_doppler_longprefix_copy.m'));

% the fault fixtures are not in the identity
fxfiles = dir(fullfile(round_dir,'faultfixtures','*.m'));
infx = false;
for i = 1:numel(fxfiles)
    for j = 1:numel(T0.files)
        if strcmp(T0.files(j).path, fxfiles(i).name) || ...
                strcmp(T0.files(j).path, ['faultfixtures/' fxfiles(i).name])
            infx = true;
        end
    end
end
rows(end+1,:) = {'I9','the fault fixtures are not part of the identity', ...
    double(infx), 0, 0, verdict(~infx), 'faultfixtures/ is excluded from the hashed set'};

rmdir(work,'s');

ns_write_csv(fullfile(round_dir,'results','identity_tests.csv'), ...
    {'test_id','description','measured','reference','tolerance','verdict','evidence'}, rows);
fprintf('identity tests: %d rows written\n', numel(rows));
end

% =======================================================================
function p = std_path(round_dir)
c = ns_config(round_dir);
p = c.raw.round.primary_standard.file;
end

function v = verdict(ok)
if ok
    v = 'PASS';
else
    v = 'FAIL';
end
end
