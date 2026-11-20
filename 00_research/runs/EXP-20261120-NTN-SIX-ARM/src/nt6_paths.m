function nt6_paths(C)
%NT6_PATHS -- THE EXPLICIT PATH ORDER (NO genpath() ANYWHERE).
%
% THE ORDER IS FIXED AND VERIFIED BY nt6_checks: THIS ROUND's OWN src
% COMES FIRST, THEN THE READ-ONLY ROOTS IN THE ORDER OF nt6_config.
%
% NOTHING IS REMOVED FROM THE PATH: THE MATLAB DEFAULT PATH IS KEPT SO
% THAT THE TOOLBOXES AND THE BUILT-INS STAY AVAILABLE.
used = {};
for i = 1:numel(C.path_add)
    p = C.path_add{i};
    if exist(p,'dir')~=7
        error('NT6:PATH','the source root %s does not exist',p);
    end
    if any(strcmp(used,p)), continue; end
    addpath(p,'-begin');
    used{end+1} = p; %#ok<AGROW>
end
fprintf('  PATHS: %d read-only source roots added (this round''s src first)\n',numel(used));
end
