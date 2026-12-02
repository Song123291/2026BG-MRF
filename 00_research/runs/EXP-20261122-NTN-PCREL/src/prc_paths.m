function prc_paths(C)
%PRC_PATHS -- THE EXPLICIT PATH ORDER (NO genpath() ANYWHERE).
%
% IDENTITY: EXP-20261122-NTN-PCREL
%
% THE ORDER IS **THIS ROUND's OWN src FIRST**, THEN THE READ-ONLY ROOTS.
% (addpath(p,'-begin') INSERTS AT THE FRONT, SO THE ROOTS ARE ADDED IN
% **REVERSE** ORDER ON PURPOSE: THE RESULT IS [src, v3_root/src,
% frozen_common].)
%
% NOTHING IS REMOVED FROM THE PATH: THE MATLAB DEFAULT PATH IS KEPT SO
% THAT THE TOOLBOXES AND THE BUILT-INS STAY AVAILABLE.
%
% THE TSR ROUND's src IS DELIBERATELY **NOT** ON THE PATH: THIS ROUND
% CARRIES ITS OWN BIT-IDENTICAL COPY OF tsr_pc_arm_repair.m AND
% tsr_pc_mstep_repair.m, AND THE TSR DRIVER SET MUST NOT ENTER THE SCOPE.
used = {};
for i = numel(C.path_add):-1:1
    p = C.path_add{i};
    if exist(p,'dir')~=7
        error('PRC:PATH','the source root %s does not exist',p);
    end
    if any(strcmp(used,p)), continue; end
    addpath(p,'-begin');
    used{end+1} = p; %#ok<AGROW>
end
% THE RESOLUTION OF THE FOUR SENTINEL FUNCTIONS IS **CHECKED**, NOT ASSUMED
sentinels = {'tsr_pc_arm_repair',C.src_dir; ...
             'tsr_pc_mstep_repair',C.src_dir; ...
             'v3_pc_model',fullfile(C.v3_root,'src'); ...
             'v3_pc_grad_res',fullfile(C.v3_root,'src'); ...
             'v3_pc_mstep',fullfile(C.v3_root,'src'); ...
             'uamp_likelihood_paper_local',C.frozen_common};
for i = 1:size(sentinels,1)
    w = which(sentinels{i,1});
    assert(~isempty(w),'PRC:PATH','the function %s is not on the path',sentinels{i,1});
    [wdir,~] = fileparts(w);
    assert(strcmpi(wdir,sentinels{i,2}),'PRC:PATH', ...
        'the function %s resolves to %s, expected %s',sentinels{i,1},wdir,sentinels{i,2});
end
fprintf('  PATHS: %d source roots added, %d sentinel resolutions checked\n', ...
    numel(used),size(sentinels,1));
for i = 1:numel(used)
    fprintf('    %d: %s\n',i,used{i});
end
end
