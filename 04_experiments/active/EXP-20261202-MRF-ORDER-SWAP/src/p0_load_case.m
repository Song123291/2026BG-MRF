function R = p0_load_case(C, ci, sn)
%P0_LOAD_CASE -- THE FROZEN OBSERVATION OF ONE (CHANNEL, SNR), READ ONCE.
%
% IDENTITY: EXP-20261202-MRF-ORDER-SWAP
%
% THE THREE READ-ONLY FILES ARE THE **SAME BYTES** THE DELIVERED MRF
% ROUND CONSUMED (MRF_CLOSED_LOOP_REPAIR_20261111 -> v3_load_case).  THE
% OBSERVATION IS **PERSISTED ONCE** INTO data/ AND EVERY VARIANT READS
% **THAT FILE**: "THE SAME OBSERVATION" IS THEREFORE TRUE BY CONSTRUCTION,
% NOT BY A POST-HOC COMPARISON.
%
% THE RETURNED SHA IS THE OBSERVATION's OWN CONTENT HASH, COMPUTED FROM
% THE PERSISTED FILE, SO IT CAN BE RECOMPUTED INDEPENDENTLY BY THE CHECKER.
R = struct();
mf = fullfile(C.perf_run,'matrices',sprintf('A_P%d.mat',C.P));
of = fullfile(C.eqsnr_obs,sprintf('m1_c%03d_P%d_E%02d.mat',ci,C.P,sn));
tf = fullfile(C.confirm_truth,sprintf('TEST_c%03d.mat',ci));
for f = {mf,of,tf}
    assert(exist(f{1},'file')==2,'P0:MISSING','the frozen input is missing: %s',f{1});
end
S = load(mf,'A');
O = load(of,'Q');
T = load(tf);
obs = struct('A',S.A,'y',O.Q.y,'tau',O.Q.tau);
truth = struct('H',T.H,'h',T.h);
assert(isequal(size(obs.y),[C.P 1]),'P0:SHAPE','the observation has the wrong shape');
assert(all(isfinite(obs.A(:))) && all(isfinite(obs.y(:))) && obs.tau>0, ...
    'P0:FINITE','the frozen observation is not finite');

% ---- the persisted copy (ATOMIC: TEMP NAME, THEN THE MOVE) ------------
if ~exist(C.data,'dir'), mkdir(C.data); end
R.file = fullfile(C.data,sprintf('obs_c%03d_P%d_E%02d.mat',ci,C.P,sn));
tmpf = fullfile(C.data,sprintf('tmp_obs_c%03d_P%d_E%02d.mat',ci,C.P,sn));
save(tmpf,'obs','truth','ci','sn','-v7');
movefile(tmpf,R.file,'f');
% THE READ-BACK COMPARISON USES **isequaln** (NaN IS EQUAL TO NaN HERE).
B = load(R.file);
assert(isequaln(B.obs,obs) && isequaln(B.truth,truth), ...
    'P0:READBACK','the persisted observation differs from the frozen one');
R.obs = obs; R.truth = truth;
R.sha = p0_sha_obs(obs);
R.src_files = struct('matrix',mf,'obs',of,'truth',tf);
end

% =========================================================================
function h = p0_sha_obs(obs)
%P0_SHA_OBS -- THE CONTENT HASH OF THE OBSERVATION.
%
% IT HASHES A **TEXTUAL** RENDERING OF THE NUMBERS (FULL PRECISION), SO IT
% IS INDEPENDENT OF THE .mat CONTAINER AND CAN BE RECOMPUTED BY ANY
% LANGUAGE.  THE RENDERING IS THE SAME ONE THE FROZEN ROUND's OWN SHA
% HELPER USES (tud_sha_num.m).
s = sprintf('%.17g,',obs.y(:).');
s = [s sprintf('%.17g,',obs.tau)];
b = uint8(unicode2native(s,'UTF-8'));
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(b);
h = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
