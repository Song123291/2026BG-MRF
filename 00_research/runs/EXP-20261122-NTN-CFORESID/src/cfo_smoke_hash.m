function ok = cfo_smoke_hash(C, case_id, snr)
%CFO_SMOKE_HASH -- THE ASSEMBLY CHECK: THE CONTROL's OBSERVATION IS THE
% UPSTREAM's, BIT FOR BIT.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE INPUT HASH IS THE SHA-256 OF {A, y, tau, snr}. IT IS A FINGERPRINT OF
% THE WHOLE OBSERVATION ASSEMBLY: THE CHANNEL, THE GRID, THE OPERATOR, THE
% SEEDS, THE NOISE AND THE EXECUTION ENVIRONMENT. IF THE CONTROL's HASH
% EQUALS THE UPSTREAM's, THEN THE ASSEMBLY IS **BIT-IDENTICAL** TO THE ONE
% THAT PRODUCED THE UPSTREAM's DELIVERY; IF IT DOES NOT, SOMETHING IN THE
% HARNESS IS WRONG AND THE WHOLE ROUND IS VOID.
%
% IT IS A SMOKE-STAGE ASSERTION (NOT A DELIVERED GATE): IT MUST FIRE
% BEFORE THE LONG RUN, NOT AFTER IT.
ok = false;
fn_up = fullfile(C.upstream_curve,'results','case', ...
    sprintf('%s_S%02d.csv',case_id,snr));
fn_me = fullfile(C.res_dir,'case','A_IDEAL', ...
    sprintf('%s_S%02d.csv',case_id,snr));
if exist(fn_up,'file')~=2
    fprintf('  SMOKE HASH: the upstream file %s is missing\n',fn_up);
    return;
end
if exist(fn_me,'file')~=2
    fprintf('  SMOKE HASH: the control file %s is missing\n',fn_me);
    return;
end
[h1,r1] = nt6_read_csv(fn_up);
[h2,r2] = nt6_read_csv(fn_me);
c1 = find(strcmp(h1,'the_input_sha256'),1);
c2 = find(strcmp(h2,'the_input_sha256'),1);
if isempty(c1) || isempty(c2)
    fprintf('  SMOKE HASH: the input hash column is missing\n');
    return;
end
a = r1{1,c1}; b = r2{1,c2};
if iscell(a), a = a{1}; end
if iscell(b), b = b{1}; end
ok = strcmp(a,b);
fprintf('  SMOKE HASH: upstream=%s\n',a);
fprintf('  SMOKE HASH: control=%s  (%s)\n',b,local_ok(ok));
assert(ok,'CFO:SMOKE', ...
    ['the control observation is NOT the upstream one (upstream %s, control %s). ' ...
     'The assembly is broken: check the BLAS thread count (%d), the seeds and ' ...
     'the path order.'],a,b,C.cfo.max_num_comp_threads);
end
% ------------------------------------------------------------------------
function s = local_ok(b)
if b, s = 'IDENTICAL'; else, s = 'DIFFERENT'; end
end
