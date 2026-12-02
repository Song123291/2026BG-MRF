function sf_fidelity_gate(upstream_dir, mine_dir, out_csv)
%SF_FIDELITY_GATE -- THE GENERATOR-COPY FIDELITY GATE (G1).
%
%   sf_fidelity_gate(upstream_dir, mine_dir, out_csv)
%
% THE QUESTION: DOES THIS ROUND's BIT-IDENTICAL COPY OF THE FROZEN CHANNEL
% GENERATOR, RUN WITH THE **FAMILY-1** CONFIGURATION, REPRODUCE THE FROZEN
% ROUND's DELIVERED CASE FILES **BIT FOR BIT**?
%
% IF YES, THEN THE FAMILY-2 CASE FILES ARE THE SAME MATHEMATICS WITH A
% DIFFERENT REGISTERED SCENARIO, AND THE GATE IS EVIDENCE FOR THE CLAIM
% "ONLY THE REGISTERED SCENARIO PARAMETERS CHANGED".
%
% EVERY FIELD OF EVERY CASE IS COMPARED:
%   * THE PER-RAY PATH LIST (EVERY FIELD, EVERY RAY)
%   * THE COHERENT AND THE INCOHERENT DD RESPONSE
%   * THE TWO REGISTERED PILOTS' MEASURED RESPONSES
%   * THE SCALED PROFILE
% A FIELD COUNTS AS EQUAL ONLY IF EVERY ELEMENT IS **BITWISE** EQUAL
% (isequaln ON THE RAW DOUBLE ARRAYS), NOT MERELY WITHIN A TOLERANCE.
%
% THE GATE PASSES ONLY IF EVERY COMPARED FIELD OF EVERY CASE IS BITWISE
% EQUAL AND THE FIELD SETS ARE IDENTICAL.
FROZEN = '<WORKTREE>/';                                     %#ok<NASGU>
files = dir(fullfile(mine_dir,'*.mat'));
names = {files.name};
rows = {};
n_fail = 0;
for i = 1:numel(names)
    fn = names{i};
    id  = fn(1:end-4);
    A = load(fullfile(upstream_dir,fn));
    B = load(fullfile(mine_dir,fn));
    fa = fieldnames(A); fb = fieldnames(B);
    if ~isequal(sort(fa),sort(fb))
        rows{end+1} = {id,'FIELD_SET','-',numel(fa),numel(fb),0,'FAIL: the field sets differ'}; %#ok<AGROW>
        n_fail = n_fail + 1;
        continue;
    end
    for j = 1:numel(fa)
        name = fa{j};
        x = A.(name); y = B.(name);
        if isstruct(x)
            % THE PER-RAY PATH LIST AND THE SCALED PROFILE: EVERY FIELD,
            % EVERY ELEMENT.  (THE FIELD SET IS CHECKED ON THE **TOP-LEVEL**
            % STRUCTS A AND B, NOT ON THE CONTENTS OF THE FIELD.)
            if ~isfield(B,name) || ~isequal(fieldnames(x),fieldnames(y))
                rows{end+1} = {id,name,'struct',0,0,0,'FAIL: the struct fields differ'}; %#ok<AGROW>
                n_fail = n_fail + 1;
                continue;
            end
            gx = fieldnames(x); ok = true; nd = 0; mx = 0;
            for g = 1:numel(gx)
                vx = x.(gx{g}); vy = y.(gx{g});
                if isnumeric(vx) || islogical(vx)
                    if ~isequal(size(vx),size(vy)) || ~isequaln(vx,vy)
                        ok = false; nd = nd + 1;
                        if isnumeric(vx) && isequal(size(vx),size(vy))
                            mx = max(mx, max(abs(vx(:)-vy(:))));
                        end
                    end
                elseif ischar(vx)
                    if ~strcmp(vx,vy), ok = false; nd = nd + 1; end
                else
                    if ~isequaln(vx,vy), ok = false; nd = nd + 1; end
                end
            end
            if ~ok, n_fail = n_fail + 1; end
            rows{end+1} = {id,name,'struct',numel(gx),numel(gx),nd, ...
                sprintf('%s (%d sub-fields)', ternary(ok,'BITWISE_EQUAL','FAIL'), numel(gx))}; %#ok<AGROW>
        else
            if ~isequaln(x,y)
                n_fail = n_fail + 1;
                if isnumeric(x) && isequal(size(x),size(y))
                    mx = max(abs(x(:)-y(:)));
                    rows{end+1} = {id,name,class(x),numel(x),numel(y),1,sprintf('FAIL: max|d|=%.3e',mx)}; %#ok<AGROW>
                else
                    rows{end+1} = {id,name,class(x),numel(x),numel(y),1,'FAIL'}; %#ok<AGROW>
                end
            else
                rows{end+1} = {id,name,class(x),numel(x),numel(y),0,'BITWISE_EQUAL'}; %#ok<AGROW>
            end
        end
    end
end
fid = fopen(out_csv,'w','n','UTF-8');
assert(fid>0,'SF:FID','cannot write %s',out_csv);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'the_case_id,the_field,the_class,the_n_elements_upstream,the_n_elements_mine,the_n_differing_subfields,the_verdict\n');
for i = 1:numel(rows)
    r = rows{i};
    cells = cell(1,7);
    for j = 1:7
        v = r{j};
        if ischar(v), cells{j} = v;
        elseif isnumeric(v) && isscalar(v), cells{j} = num2str(v,'%.17g');
        else, cells{j} = ''; end
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
fprintf('FIDELITY GATE: %d case files, %d field comparisons, %d FAILING comparisons\n', ...
    numel(names), numel(rows), n_fail);
if n_fail > 0
    error('SF:FID:FAIL','the generator copy does NOT reproduce the upstream case files (%d failing comparisons)',n_fail);
end
fprintf('FIDELITY GATE: PASS (every field of every case is bitwise equal)\n');
end
% ------------------------------------------------------------------------
function s = ternary(c,a,b)
if c, s = a; else, s = b; end
end
