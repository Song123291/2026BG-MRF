function bad = cfo_assembly_failures(C)
%CFO_ASSEMBLY_FAILURES -- THE ASSEMBLY GATES THAT FAILED (IF ANY).
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE VERDICT FILE (checks.txt) HOLDS TWO KINDS OF GATES:
%   * THE ASSEMBLY GATES: IF ANY OF THEM FAILS, THE ROUND IS VOID
%     (the observation, the noise, the bookkeeping or the freeze is broken).
%   * THE RESULT GATES (G10, G11, G12): THEIR FAILURE IS A **FINDING**
%     (a hypothesis is falsified under some residual) AND MUST BE REPORTED.
%
% THIS FUNCTION RE-READS THE DELIVERED checks.txt AND RETURNS THE FAILED
% ASSEMBLY GATES (AN EMPTY CELL IF NONE).
bad = {};
RESULT_GATES = {'G10', 'G11', 'G12'};
fn = fullfile(C.root,'checks.txt');
if exist(fn,'file')~=2
    bad = {'checks.txt is missing'};
    return;
end
txt = fileread(fn);
lines = strsplit(txt,sprintf('\n'));
for i = 1:numel(lines)
    ln = lines{i};
    if isempty(strtrim(ln)), continue; end
    if startsWith(strtrim(ln),'#'), continue; end
    parts = strsplit(ln,'|');
    if numel(parts)<4, continue; end
    key = strtrim(parts{1});
    verdict = strtrim(parts{end});
    if strcmp(verdict,'PASS'), continue; end
    is_result = false;
    for j = 1:numel(RESULT_GATES)
        if startsWith(key,RESULT_GATES{j}), is_result = true; end
    end
    if ~is_result
        bad{end+1} = sprintf('%s (%s)',key,verdict); %#ok<AGROW>
    end
end
end
