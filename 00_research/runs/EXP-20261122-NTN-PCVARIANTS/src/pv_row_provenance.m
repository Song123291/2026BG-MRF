function prov = pv_row_provenance(C, D, c_case, c_snr, c_arm, c_id)
%PV_ROW_PROVENANCE -- WHICH ROW CAME FROM WHERE.
%
% IDENTITY: EXP-20261122-NTN-PCVARIANTS
%
% THE DELIVERED TABLE MIXES **THREE** PROVENANCES:
%   fitted_here                            THE TWO NEW BUILDS;
%   reused_EXP-20261122-NTN-PCREL          THE paper_rel ROW;
%   reused_EXP-20261120-NTN-SIX-ARM-CURVE  THE FOUR OTHER ROWS.
% THEY ARE **NOT** MIXED IN ONE COLUMN OF THE DELIVERED TABLE (THE
% DELIVERED TABLE KEEPS THE UPSTREAM 28-COLUMN SCHEMA, SO IT CAN BE
% DIFFED AGAINST THE PARENT ROUND's FILE); THE PROVENANCE IS A TABLE OF
% ITS OWN, AND THE PER-SLOT FILES CARRY IT IN THEIR ROW ORDER.
prov = {};
for i = 1:size(D,1)
    id = D{i,c_id};
    if any(strcmp(id,C.arm_fitted))
        src = C.row_source_fitted;
    elseif any(strcmp(id,C.arm_reused_pcrel))
        src = C.row_source_pcrel;
    elseif any(strcmp(id,C.arm_reused_curve))
        src = C.row_source_curve;
    else
        error('PV:PROV','the row %d has an unknown arm id %s',i,id);
    end
    prov{end+1} = {D{i,c_case}, str2double(D{i,c_snr}), D{i,c_arm}, id, src}; %#ok<AGROW>
end
end
