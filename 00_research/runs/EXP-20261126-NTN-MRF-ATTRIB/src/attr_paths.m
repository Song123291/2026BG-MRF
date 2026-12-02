% identity_group: ORCH

function attr_paths(C)
%ATTR_PATHS -- THE EXPLICIT PATH ORDER (NO genpath() ANYWHERE).
%
% THE ORDER IS **THE LIST's ORDER**: THIS ROUND's OWN src COMES FIRST,
% THEN THE READ-ONLY ROOTS. MATLAB's addpath(...,'-begin') INSERTS AT THE
% FRONT, SO THE LIST IS WALKED **FROM THE END**: THE FIRST LIST ENTRY
% ENDS UP FIRST ON THE PATH. (THE PROJECT MEMORY RECORDS THE TRAP:
% "add(path,'-begin') IS INSERTED AT THE FRONT" -- ADDING THE LIST IN
% ORDER WOULD REVERSE IT.)
%
% NOTHING IS REMOVED FROM THE PATH: THE MATLAB DEFAULT PATH IS KEPT SO
% THAT THE TOOLBOXES AND THE BUILT-INS STAY AVAILABLE.
used = {};
for i = numel(C.path_add):-1:1
    p = C.path_add{i};
    if exist(p,'dir')~=7
        error('ATTR:PATH','the source root %s does not exist',p);
    end
    if any(strcmp(used,p)), continue; end
    addpath(p,'-begin');
    used{end+1} = p; %#ok<AGROW>
end
fprintf('  PATHS: %d source roots added (this round''s src first)\n',numel(used));
end
