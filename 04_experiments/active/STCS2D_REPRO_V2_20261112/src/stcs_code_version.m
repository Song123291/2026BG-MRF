function v = stcs_code_version()
%STCS_CODE_VERSION  A SHA-256 over the SOURCE FILES of this implementation.
% It is written into every result slot, so that a result can always be tied
% back to the exact code that produced it.
persistent cached
if ~isempty(cached), v = cached; return; end
d = fileparts(mfilename('fullpath'));
f = dir(fullfile(d, '*.m'));
names = sort({f.name});
parts = cell(numel(names),1);
for i = 1:numel(names)
    b = fileread(fullfile(d, names{i}));
    parts{i} = sprintf('%s:%s', names{i}, stcs_sha_text(b));
end
v = stcs_sha_text(strjoin(parts, ';'));
cached = v;
end
