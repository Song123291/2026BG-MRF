function cases = attr_case_list(C)
%ATTR_CASE_LIST -- THE DELIVERED NTN CASES, IN THE DELIVERED ORDER.
%
% THE LIST IS THE FILES OF THE DELIVERED CASE DIRECTORY, SORTED, SO THE
% ORDER IS THE DELIVERY's OWN AND NOT A CHOICE OF THIS ROUND.
d = dir(fullfile(C.ntn_cases,'*.mat'));
names = {d.name};
cases = cell(numel(names),1);
for i = 1:numel(names)
    cases{i} = names{i}(1:end-4);
end
% THE ORDER: THE MAIN CASES FIRST, THEN THE SPEED, THEN THE DS (THE
% DELIVERY's OWN GROUPING, READ FROM THE GROUP COLUMN OF THE TABLE).
% ==== THE ATTRIBUTION ROUND's ADDITION: THE GROUP ORDER IS READ FROM THE
% GENERATOR's TABLE **WHEN IT EXISTS**. THE GENERATOR WRITES THE CANONICAL
% TABLE ONLY AFTER THE **LAST** CHUNK's MERGE (BEFORE THAT ONLY THE CHUNK
% FILES EXIST), SO THE ORDER FALLS BACK TO THE SORTED FILE NAMES.
cf = fullfile(C.ntn_root,'results','per_case_checks.csv');
if exist(cf,'file') ~= 2
    return;   % THE SORTED FILE NAMES ARE THE DELIVERY's OWN ORDER
end
[hdr, rows] = nt6_read_csv(cf);
g_col = find(strcmp(hdr,'group'),1);
c_col = find(strcmp(hdr,'case_id'),1);
if ~isempty(g_col) && ~isempty(c_col)
    order = {};
    grp = {};
    for ir = 1:size(rows,1)
        grp{ir} = rows{ir,g_col};
    end
    groups = {'MAIN','SPEED','DS'};
    for gi = 1:numel(groups)
        for ir = 1:size(rows,1)
            if strcmp(grp{ir},groups{gi})
                id = rows{ir,c_col};
                if ~any(strcmp(order,id)), order{end+1} = id; end %#ok<AGROW>
            end
        end
    end
    if numel(order)==numel(cases)
        cases = order;
    end
end
end
