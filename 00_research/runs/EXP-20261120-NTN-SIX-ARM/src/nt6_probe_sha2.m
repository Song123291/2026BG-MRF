function R = nt6_probe_sha2(C, ci, snr, arm_id, delivered_sha)
%NT6_PROBE_SHA2 -- WHICH BYTE LAYOUT PRODUCES THE DELIVERED DIGEST?
%
% THE DELIVERED the_h_hat_sha256 WAS COMPUTED BY THE tsr_sha_num.m THAT WAS
% ON DISK AT THE TIME OF THE DELIVERED RUN. THE CURRENT tsr_sha_num.m
% PASSES THE BYTE ARRAY TO THE JAVA DIGEST AS A **ROW** VECTOR (ITS OWN
% COMMENT RECORDS THAT CHANGE). IF THE DELIVERED DIGEST CORRESPONDS TO THE
% **COLUMN** FORM, THEN THE HASH COLUMN AND THE CURRENT FUNCTION SIMPLY
% DISAGREE, AND NOTHING ABOUT THE ESTIMATE HAS CHANGED.
%
% THE ESTIMATE ITSELF IS COMPARED TOO: THE FULL-GRID NMSE IS THE SCORE.
R = struct();
S = nt6_scene_tdlc(C, ci, snr);
obs = struct('A',S.A,'y',S.y,'tau',S.tau);
Ct = tsr_config();
Ra = tsr_run_arm(Ct, S.G, obs, arm_id);
h = Ra.h_hat(:);
R.sha_current = tsr_sha_num(h);

% the column form: md.update(b) with b a COLUMN vector
xr = real(h); xi = imag(h);
bcol = [typecast(xr,'uint8'); typecast(xi,'uint8')];
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(bcol);
R.sha_column_form = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));

% the row form (the current function)
brow = uint8(bcol(:).');
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(brow);
R.sha_row_form = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));

R.sha_column_matches = strcmp(R.sha_column_form, delivered_sha);
R.sha_row_matches = strcmp(R.sha_row_form, delivered_sha);
R.delivered_sha = delivered_sha;
end
