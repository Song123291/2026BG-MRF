function ep5_sha_check()
% EP5_SHA_CHECK -- cross-verify the MATLAB SHA-256 helper against an
% independent implementation (the shell's sha256sum / certutil).
%
% Prints  <file> <sha256> for each file given on the command line
% (or for the frozen sources by default).
%
% 2026-10-29
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
args = evalin('base', 'ep5_sha_check_args');
if isempty(args)
    info = ep5_paths();
    args = info.resolved(:);
end
for i = 1:numel(args)
    fprintf('%s  %s\n', ep5_sha256_file(args{i}), args{i});
end
end
