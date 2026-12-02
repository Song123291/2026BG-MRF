function out = attr_unwrap(D)
%ATTR_UNWRAP -- nt6_read_csv's OUTPUT -> nt6_write_table's INPUT.
%
% IDENTITY: EXP-20261126-NTN-MRF-ATTRIB
%
% **THE SHAPE CONTRACT** (THE PROJECT's TRAP, TWO WRITERS WITH TWO
% CONVENTIONS):
%   nt6_read_csv RETURNS AN m-BY-n CELL **WHOSE ELEMENTS ARE 1-BY-1 CELLS**
%   WRAPPING THE FIELD STRINGS. ITS DOC SAYS SO: "rows{i}{j} RETURNS THE
%   STRING; THE COMMA FORM rows(i,j) RETURNS THE 1-BY-1 CELL".
%   nt6_write_table EXPECTS EACH ROW TO BE A 1-BY-n CELL OF **PLAIN**
%   VALUES (a char or a number), BECAUSE ITS local_str TREATS A 1-BY-1 CELL
%   AS "NOT A CHAR AND NOT A NUMERIC" AND RETURNS ''.
%
% ⇒ **WRITING A READ-BACK TABLE WITHOUT UNWRAPPING WRITES EMPTY FIELDS.**
% THIS FUNCTION IS THE ONLY BRIDGE.
%
% D : THE m-BY-n CELL FROM nt6_read_csv (ANY m >= 1)
% OUT : A 1-BY-m CELL OF PLAIN-VALUE ROWS (FOR nt6_write_table)
if isempty(D)
    out = {};
    return;
end
out = cell(1,size(D,1));
for i = 1:size(D,1)
    out{i} = attr_row(D(i,:));
end
end
