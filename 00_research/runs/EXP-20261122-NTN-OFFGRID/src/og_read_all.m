function [D, hdr] = og_read_all(C)
%OG_READ_ALL -- EVERY DELIVERED SLOT ROW OF EVERY WORLD, IN ONE MATRIX.
%
% IDENTITY: EXP-20261122-NTN-OFFGRID
%
% D IS AN M-BY-N CELL OF STRINGS (THE FIELD STRINGS THEMSELVES, NOT
% WRAPPERS), SO strcmp AND str2double WORK DIRECTLY ON ITS COLUMNS.
H = og_headers();
rows = {};
for iw = 1:numel(C.og.worlds)
    d = fullfile(C.res_dir,'slot',C.og.worlds{iw});
    fns = dir(fullfile(d,'*.csv'));
    for i = 1:numel(fns)
        [h, r] = nt6_read_csv(fullfile(d,fns(i).name));
        assert(isequal(h,H.slot),'OG:READ','the header of %s differs',fns(i).name);
        for j = 1:size(r,1), rows{end+1} = r(j,:); end %#ok<AGROW>
    end
end
assert(~isempty(rows),'OG:READ','no slot files were found');
hdr = H.slot;
D = cell(numel(rows),numel(hdr));
for i = 1:numel(rows)
    % rows IS A 1-BY-M CELL OF ROW CELLS (EACH ROW CELL HOLDS THE FIELD
    % STRINGS), SO THE **CHAINED** FORM IS THE CORRECT ONE HERE: rows{i,j}
    % WOULD RUN PAST THE END OF THE OUTER CELL.
    for j = 1:numel(hdr), D{i,j} = rows{i}{j}; end
end
end
