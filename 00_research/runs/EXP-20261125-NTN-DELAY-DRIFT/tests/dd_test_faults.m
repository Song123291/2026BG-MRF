% identity_group: XCHK

function rows = dd_test_faults(C, outdir)
%DD_TEST_FAULTS  The negative controls: every fault must be caught.
%   rows = dd_test_faults(C, outdir)
%
%   Three faults are injected into the propagator:
%     FAULT_NO_ENVELOPE     the envelope does not drift (the carrier
%                           phase still does). This is what the upstream
%                           production model does.
%     FAULT_SIGN_FLIP       the delay rate is negated.
%     FAULT_DOUBLE_DOPPLER  the drifting envelope carries a SECOND,
%                           same-origin Doppler phase.
%
%   Each fault must be caught by its corresponding checker, and the true
%   output must pass every checker. A checker that cannot fail is a
%   broken checker, so this stage is the evidence that the acceptance
%   gates have discriminating power.
%
%   THE FAULT RESULTS ARE WRITTEN TO A DIFFERENT FILE FROM THE REAL
%   RESULTS, and this stage is run BEFORE the real run, so that a fault
%   fixture can never overwrite a real result.

if nargin < 2 || isempty(outdir)
    outdir = '';
end
rows = cell(0, 7);

Ts  = C.waveform.ts_s;
fc  = C.geom.fc_hz;
Lcp = C.waveform.cp_samples;
taudot = C.tau_dot_common_s;
nu_tot = -fc * taudot;
f0 = 0.25 * C.prim.fs_hz;

Lfit = 16384;
Ntail = 256;
Lx = Lcp + Lfit + Ntail;
n = (0:Lx-1).';
x = exp(1j*2*pi*f0*n*Ts);

sp = struct('cluster',1,'ray',1,'delay_s',10.35*Ts,'gain',1,'doppler_hz',nu_tot, ...
            'aoa_az_deg',0,'zoa_deg',90,'pow_w',1,'phase0',0, ...
            'tau_dot_s',taudot,'tau_dot_ray_s',0,'nu_tot_hz',nu_tot);

% the true outputs
y_true = dd_propagate(x, sp, C, struct('env_drift', true,  'obs_len', Lfit));
y_stat = dd_propagate(x, sp, C, struct('env_drift', false, 'obs_len', Lfit));

% the faulty outputs
y_f1 = dd_propagate(x, sp, C, struct('env_drift', false, 'obs_len', Lfit, ...
                                     'mode', 'ABLATE_NO_ENVELOPE'));
y_f2 = dd_propagate(x, sp, C, struct('env_drift', true, 'tau_dot_sign', -1, ...
                                     'obs_len', Lfit, 'mode', 'ABLATE_SIGN_FLIP'));
y_f3 = dd_propagate(x, sp, C, struct('env_drift', true, 'extra_doppler', true, ...
                                     'obs_len', Lfit, 'mode', 'ABLATE_DOUBLE_DOPPLER'));

% ---- the true output must pass every checker ---------------------------
kinds = {'DRIFT_PRESENT', 'DRIFT_SIGN', 'NO_DOUBLE_DOPPLER'};
for k = 1:numel(kinds)
    [val, tol, verdict, desc] = dd_checkers(kinds{k}, C, y_true, y_stat, f0, taudot);
    rows = add_row(rows, sprintf('TRUE_%s', kinds{k}), ...
        sprintf('the TRUE output passes %s', kinds{k}), ...
        val, tol, verdict, 'PASS_EXPECTED', desc);
end

% ---- each fault must be caught by its checker --------------------------
% NOTE: the map is a 3-by-3 CELL ARRAY (one row per fault). A 1-by-3 cell
% would make size(map,1) == 1 and only the first fault would ever be
% tested -- the classic MATLAB cell-literal trap.
map = { ...
    'DRIFT_PRESENT',     y_f1, 'FAULT_NO_ENVELOPE'    ; ...
    'DRIFT_SIGN',        y_f2, 'FAULT_SIGN_FLIP'      ; ...
    'NO_DOUBLE_DOPPLER', y_f3, 'FAULT_DOUBLE_DOPPLER'};
for k = 1:size(map, 1)
    [val, tol, verdict, desc] = dd_checkers(map{k,1}, C, map{k,2}, y_stat, f0, taudot);
    rows = add_row(rows, map{k,3}, ...
        sprintf('the fault %s is caught by %s', map{k,3}, map{k,1}), ...
        val, tol, verdict, 'FAIL_EXPECTED', desc);
end

if ~isempty(outdir)
    if exist(outdir, 'dir') <= 0
        mkdir(outdir);
    end
    hdr = {'check_id','description','value','tolerance','verdict','expectation','detail'};
    dd_write_csv(fullfile(outdir, 'fault_checks.csv'), hdr, rows);
end
end

% =======================================================================
function rows = add_row(rows, id, desc, val, tol, verdict, expectation, detail)
rows(end+1, :) = {id, desc, val, tol, verdict, expectation, detail}; %#ok<AGROW>
end
