function ok = cfo_case_valid(fn, cid, snr, S, C)
%CFO_CASE_VALID -- MAY THIS SLOT's FILE BE REUSED?
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE PARENT's RULE (nt6_case_valid.m), WITH THE BUDGET TAKEN FROM THE
% CONFIG INSTEAD OF BEING HARD-CODED. THE FILE IS A CHECKPOINT, NOT A
% RESULT: IT MAY BE REUSED ONLY IF ITS KEYS MATCH THE SLOT's KEYS (THE
% CASE, THE SNR, THE INPUT HASH, THE BUDGET). A FILE WHOSE KEYS DO NOT
% MATCH IS **RE-COMPUTED**; IT IS NEVER DELETED AND NEVER SILENTLY REUSED.
%
% THE INPUT HASH IS THE ONE OF THE SLOT **AS IT IS NOW**, SO A CHANGE IN
% THE OBSERVATION (A DIFFERENT RESIDUAL) INVALIDATES THE CHECKPOINT.
ok = false;
try
    [hdr, rows] = nt6_read_csv(fn);
catch
    ok = false; return;
end
if isempty(rows), ok = false; return; end
c_col = find(strcmp(hdr,'the_case_id'),1);
s_col = find(strcmp(hdr,'the_snr_dB'),1);
h_col = find(strcmp(hdr,'the_input_sha256'),1);
b_col = find(strcmp(hdr,'the_budget'),1);
if isempty(c_col) || isempty(s_col) || isempty(h_col) || isempty(b_col)
    ok = false; return;
end
for i = 1:size(rows,1)
    if ~strcmp(rows{i,c_col},cid), ok = false; return; end
    if str2double(rows{i,s_col})~=snr, ok = false; return; end
    if str2double(rows{i,b_col})~=C.T_budget, ok = false; return; end
end
input_sha = nt6_sha_num(sprintf('%s|%s|%.17g|%d', ...
    nt6_sha_num(S.A),nt6_sha_num(S.y),S.tau,snr));
if ~strcmp(rows{1,h_col},input_sha), ok = false; return; end
ok = true;
end
