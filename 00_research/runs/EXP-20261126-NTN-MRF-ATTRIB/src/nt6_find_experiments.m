function p = nt6_find_experiments(project_root)
%NT6_FIND_EXPERIMENTS -- LOCATE THE EXPERIMENTS DIRECTORY BY ITS CONTENT.
%
% THE PROJECT ROOT CONTAINS A DIRECTORY WITH A NON-ASCII NAME (THE
% MIGRATION DIRECTORY). NO NON-ASCII LITERAL MAY APPEAR IN A .m SOURCE
% (THE MACHINE'S LOCALE CANNOT ENCODE IT WITHOUT A UTF-8 BOM), SO THE
% DIRECTORY IS FOUND AT RUN TIME: THE CANDIDATE IS THE 'experiments'
% DIRECTORY THAT CONTAINS THE ROUNDS THIS ROUND DEPENDS ON.
%
% THE SEARCH IS DONE ONE LEVEL AT A TIME. A MID-PATTERN WILDCARD
% (fullfile(root,'*','experiments')) MUST NOT BE USED: MATLAB RESOLVES IT
% TO THE **CONTENTS** OF EVERY MATCHED DIRECTORY, NOT TO THE DIRECTORIES
% THEMSELVES.
%
% IF MORE THAN ONE CANDIDATE EXISTS, THE ERROR IS EXPLICIT (NO SILENT
% PICKING, NO FALLBACK).
subs = dir(project_root);
good = {};
for i = 1:numel(subs)
    if ~subs(i).isdir, continue; end
    nm = subs(i).name;
    if strcmp(nm,'.') || strcmp(nm,'..'), continue; end
    p = fullfile(project_root,nm,'experiments');
    if exist(p,'dir')~=7, continue; end
    if exist(fullfile(p,'TDLC_SIX_ARM_REPAIRED_RERUN_20261111'),'dir')==7 && ...
       exist(fullfile(p,'NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112'),'dir')==7
        good{end+1} = p; %#ok<AGROW>
    end
end
if numel(good)==1
    p = good{1};
    return;
end
if isempty(good)
    error('NT6:PATH','no experiments directory with the expected rounds under %s',project_root);
end
error('NT6:PATH','%d candidate experiments directories under %s (the project root has a duplicate migration directory)', ...
    numel(good),project_root);
end
