function v = attr_row(r)
%ATTR_ROW -- ONE ROW OF nt6_read_csv's OUTPUT, UNWRAPPED TO PLAIN VALUES.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% r : A 1-BY-n CELL (EACH ELEMENT A 1-BY-1 CELL WRAPPING A STRING, OR A
%     PLAIN VALUE IF THE TABLE WAS BUILT IN MEMORY)
% v : A 1-BY-n CELL OF **PLAIN** VALUES (THE FORM nt6_write_table EXPECTS)
%
% SEE attr_unwrap.m FOR WHY THE TWO WRITERS DISAGREE.
v = cell(1,numel(r));
for k = 1:numel(r)
    x = r{k};
    if iscell(x) && numel(x)==1
        x = x{1};
    end
    v{k} = x;
end
end
